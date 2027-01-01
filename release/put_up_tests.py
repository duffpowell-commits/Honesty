#!/usr/bin/env python3
"""put_up.sh against a pretend GitHub: a page that starts empty, builds in a row, runs started again, and uploads that break
off at every step, twice in a row too. After every single try, what the page advertises has to be there, whole, and no
byte of a finished build may have changed. Last line: PUT UP PASS or FAIL."""
import concurrent.futures, hashlib, itertools, json, os, re, shutil, subprocess, sys, tempfile
here, TAG, PRE = os.path.dirname(os.path.abspath(__file__)), "play", "total-foxup"
fails = []
GH = """#!/usr/bin/env python3
# What put_up.sh asks of gh. BREAK=<word> makes that one fail; 'gone:<name>' takes the old file away and sends nothing;
# 'half:<name>' leaves a file half sent.
import hashlib, os, shutil, sys
S, a, broken = os.environ['STORE'], sys.argv[1:], os.environ.get('BREAK', '')
what = a[0] if a[0] == 'api' else a[1]
open(os.environ['ASKED'], 'a').write(what + ' ' + ' '.join(a[2:]) + '\\n')
if broken == what: sys.exit('gh: HTTP 502')
if what == 'api':
    if not os.path.isdir(S): sys.exit('gh: Not Found (HTTP 404)')
    for n in sorted(os.listdir(S)): print(n, 'uploaded', 'sha256:' + hashlib.sha256(open(S + '/' + n, 'rb').read()).hexdigest())
elif what == 'create': os.makedirs(S)
elif what == 'download': shutil.copy(S + '/' + a[a.index('-p') + 1], a[a.index('-O') + 1])
elif what == 'upload':
    name = os.path.basename(a[3])
    if os.path.exists(S + '/' + name): os.remove(S + '/' + name)       # what --clobber does first
    if broken == 'gone:' + name: sys.exit('gh: HTTP 502')
    shutil.copy(a[3], S)
    if broken == 'half:' + name: open(S + '/' + name, 'wb').write(b'half')
elif what == 'delete-asset': os.remove(S + '/' + a[3])
"""


def check(ok, what):
    if not ok:
        fails.append(what)
        print("FAIL  " + what)


sha = lambda b: hashlib.sha256(b).hexdigest()


class Page:
    def __init__(self):
        self.dir = tempfile.mkdtemp()
        self.store, self.asked, self.finished = self.dir + "/store", self.dir + "/asked", {}
        os.makedirs(self.dir + "/bin")
        open(self.dir + "/bin/gh", "w").write(GH)
        os.chmod(self.dir + "/bin/gh", 0o755)

    def put(self, code, broken="", body=None):
        out = tempfile.mkdtemp(dir=self.dir)
        apk = body or ("app %d" % code).encode()
        open("%s/%s-%d.apk" % (out, PRE, code), "wb").write(apk)
        json.dump({"code": code, "apk": "%s-%d.apk" % (PRE, code), "sha256": sha(apk)}, open(out + "/version.json", "w"))
        open(out + "/page.md", "w").write("words")
        open(self.asked, "w").close()
        env = dict(os.environ, PATH=self.dir + "/bin:" + os.environ["PATH"], STORE=self.store, ASKED=self.asked, BREAK=broken, WAIT="0", GITHUB_SHA="a" * 40, GITHUB_REPOSITORY="o/r")
        r = subprocess.run(["bash", here + "/put_up.sh", str(code), out], env=env, capture_output=True, text=True)
        self.said = r.stdout + r.stderr
        self.watch("build %d, broken: %s" % (code, broken or "nothing"))
        return r.returncode == 0

    def files(self):
        return {n: open(self.store + "/" + n, "rb").read() for n in sorted(os.listdir(self.store))} if os.path.isdir(self.store) else {}

    def watch(self, when):
        """After every try: a finished build is as it was, or gone whole; and version.json names one that is there."""
        f = self.files()
        for n, b in f.items():
            m = re.fullmatch(PRE + r"-(\d+)\.json", n)
            if m and b != b"half":
                a = f.get("%s-%s.apk" % (PRE, m[1]))
                was = self.finished.setdefault(m[1], a)
                check(a == was and a is not None, "%s: finished build %s changed or lost its APK" % (when, m[1]))
        self.live(when)

    def live(self, when="now"):
        f = self.files()
        if f.get("version.json", b"half") == b"half":
            return None
        v = json.loads(f["version.json"])
        check(sha(f.get(v["apk"], b"")) == v["sha256"], "%s: the page advertises build %d and its file isn't whole" % (when, v["code"]))
        return v["code"]

    def builds(self):
        return sorted({int(m[1]) for m in (re.fullmatch(PRE + r"-(\d+)\.\w+", n) for n in self.files()) if m})

    def wrote(self):
        return [l for l in open(self.asked).read().split("\n") if l.split(" ")[0] in ("upload", "delete-asset", "create")]


p = Page()
check(p.put(5) and p.live() == 5, "the first build didn't go up: " + p.said)
check(p.put(7) and p.live() == 7 and p.builds() == [5, 7], "the second build, or the one before it, isn't up: %s" % p.builds())
check(p.put(8) and p.live() == 8 and p.builds() == [7, 8], "the oldest didn't go: %s" % p.builds())
# The same run started again, even if it built different bytes this time; and an older one.
was = p.files()
check(p.put(8) and p.files() == was and not p.wrote(), "the same build again wrote to the page: %s" % p.wrote())
check(p.put(8, body=b"other bytes") and p.files() == was and not p.wrote(), "the same build with other bytes wrote to the page: %s" % p.wrote())
for old in (6, 7):
    check(not p.put(old, body=b"other bytes") and p.files() == was and not p.wrote(), "older build %d got in" % old)
check(not p.put(9, "api") and p.files() == was and not p.wrote(), "without an answer from GitHub it wrote to the page")
p.put(8, "delete-asset")
check(p.files() == was, "the page moved on its own")

# Every pair of troubles in a row, on a page that holds 8 and 9 while 10 goes up, with an older run and a different build
# of the same number trying to get in between. At the end 10 goes up, and 9 is still there as it was.
troubles = ["api", "download", "upload", "edit", "delete-asset"] + ["%s:%s" % (how, n) for how in ("gone", "half") for n in ("%s-10.apk" % PRE, "%s-10.json" % PRE, "version.json")]


def pair(one, two):
    q = Page()
    q.put(8), q.put(9)
    nine = {n: b for n, b in q.files().items() if "-9." in n}
    q.put(10, one)
    q.put(9, body=b"other bytes")
    q.put(10, two, body=b"ten, built again")
    q.put(9, body=b"other bytes")
    check(q.live() in (9, 10, None), "%s, then %s: the page advertises %s" % (one, two, q.live()))
    what = "%s, then %s" % (one, two)
    check(q.put(10, body=b"ten, a third time"), "%s: 10 can't go up: %s" % (what, q.said))
    check(q.live() == 10 and {n: b for n, b in q.files().items() if "-9." in n} == nine, "%s: 10 is up as %s and 9 isn't what it was" % (what, q.live()))
    check(q.builds() == [9, 10], "%s: the page holds %s" % (what, q.builds()))
    check(q.put(11) and q.live() == 11 and 11 in q.builds(), "%s: 11 can't go up: %s" % (what, q.said))
    shutil.rmtree(q.dir)


with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
    list(pool.map(lambda t: pair(*t), itertools.product(troubles, troubles)))

# A version.json that makes no sense: the files decide, not it.
for junk in (b"", b"half", b"<html>", b"[]", b'{"code": 99}', b'{"code": "8", "apk": "../x", "sha256": "1"}'):
    q = Page()
    q.put(8), q.put(9)
    for again in (9, 10):
        open(q.store + "/version.json", "wb").write(junk)
        q.live = lambda when="now", q=q: None
        ok = q.put(again)
        del q.live
        check(ok and q.live() == again, "with version.json as %s, build %d didn't put it right: %s" % (junk, again, q.said))
    shutil.rmtree(q.dir)
# The page lost an APK it advertises: the same run leaves it alone and says so, the next build puts it right.
q = Page()
q.put(8)
os.remove(q.store + "/%s-8.apk" % PRE)
was, q.finished = q.files(), {}
q.watch = lambda when: None
check(not q.put(8) and q.files() == was and not q.wrote(), "a page that isn't whole was written to by the same build")
check(q.put(9) and q.live() == 9, "the next build didn't put the page right: " + q.said)
# version.json alone on a page is nobody's work: stop.
q = Page()
os.makedirs(q.store)
open(q.store + "/version.json", "w").write("{}")
q.watch = lambda when: None
check(not q.put(3) and not q.wrote(), "a page with a version.json and no builds was written to")
# A first page that breaks off at any step can be started again.
for one in troubles:
    q = Page()
    q.put(10, one)
    check(q.put(10) and q.live() == 10, "a first page broken by %s can't be started again: %s" % (one, q.said))
    shutil.rmtree(q.dir)
print("%d pairs of troubles tried" % (len(troubles) ** 2))
print("PUT UP PASS" if not fails else "PUT UP FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
