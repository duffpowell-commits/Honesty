#!/usr/bin/env python3
"""put_up.sh against a pretend GitHub: a page that starts empty, builds in a row, runs started again, and uploads that break
off at every step. After each, whatever the page advertises has to be there, whole. Last line: PUT UP PASS or FAIL."""
import hashlib, json, os, shutil, stat, subprocess, sys, tempfile
here, TAG, PRE = os.path.dirname(os.path.abspath(__file__)), "play", "total-foxup"
fails = []
GH = """#!/usr/bin/env python3
# The five things put_up.sh asks of gh. BREAK=<word> makes that one fail; 'half:<name>' leaves a file half uploaded.
import hashlib, os, shutil, sys
S, a, broken = os.environ['STORE'], sys.argv[1:], os.environ.get('BREAK', '')
what = a[0] if a[0] == 'api' else a[1]
open(os.environ['ASKED'], 'a').write(what + ' ' + ' '.join(a[2:]) + '\\n')
if broken == what: sys.exit('gh: HTTP 502')
if what == 'api':
    if not os.path.isdir(S): sys.exit('gh: Not Found (HTTP 404)')
    for n in sorted(os.listdir(S)): print(n, 'uploaded', 'sha256:' + hashlib.sha256(open(S + '/' + n, 'rb').read()).hexdigest())
elif what == 'create': os.makedirs(S)
elif what == 'download': shutil.copy(S + '/version.json', a[a.index('-O') + 1])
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


class Page:
    def __init__(self):
        self.dir = tempfile.mkdtemp()
        self.store, self.asked = self.dir + "/store", self.dir + "/asked"
        os.makedirs(self.dir + "/bin")
        open(self.dir + "/bin/gh", "w").write(GH)
        os.chmod(self.dir + "/bin/gh", 0o755)

    def put(self, code, broken="", body=None):
        out = tempfile.mkdtemp(dir=self.dir)
        apk = body or ("app %d" % code).encode()
        open("%s/%s-%d.apk" % (out, PRE, code), "wb").write(apk)
        json.dump({"code": code, "apk": "%s-%d.apk" % (PRE, code), "sha256": hashlib.sha256(apk).hexdigest()}, open(out + "/version.json", "w"))
        open(out + "/page.md", "w").write("words")
        open(self.asked, "w").close()
        env = dict(os.environ, PATH=self.dir + "/bin:" + os.environ["PATH"], STORE=self.store, ASKED=self.asked, BREAK=broken, WAIT="0", GITHUB_SHA="a" * 40, GITHUB_REPOSITORY="o/r")
        r = subprocess.run(["bash", here + "/put_up.sh", str(code), out], env=env, capture_output=True, text=True)
        self.said = r.stdout + r.stderr
        return r.returncode == 0

    def files(self):
        return {n: open(self.store + "/" + n, "rb").read() for n in sorted(os.listdir(self.store))} if os.path.isdir(self.store) else {}

    def live(self):
        """The build the page advertises, or None; says so when the file it names isn't there and whole."""
        f = self.files()
        if "version.json" not in f:
            return None
        v = json.loads(f["version.json"])
        check(hashlib.sha256(f.get(v["apk"], b"")).hexdigest() == v["sha256"], "the page advertises build %d and its file isn't whole" % v["code"])
        return v["code"]

    def wrote(self):
        return [l for l in open(self.asked).read().split("\n") if l.split(" ")[0] in ("upload", "delete-asset", "create", "edit")]


apk = lambda *codes: ["%s-%d.apk" % (PRE, c) for c in codes]
p = Page()
check(p.put(5) and p.live() == 5, "the first build didn't go up: " + getattr(p, "said", ""))
check(p.put(7) and p.live() == 7 and set(p.files()) == {*apk(5, 7), "version.json"}, "the second build, or the one before it, isn't up: %s" % list(p.files()))
check(p.put(8) and p.live() == 8 and set(p.files()) == {*apk(7, 8), "version.json"}, "the oldest didn't go: %s" % list(p.files()))

# The same run started again: nothing on the page is touched, even if it built different bytes this time.
was = p.files()
check(p.put(8) and p.files() == was and not p.wrote(), "the same build again wrote to the page: %s" % p.wrote())
check(p.put(8, body=b"other bytes") and p.files() == was and not p.wrote(), "the same build with other bytes wrote to the page: %s" % p.wrote())
check(not p.put(6) and p.files() == was and not p.wrote(), "an older build got in")
# Trouble before anything is written: it stops, and the page is as it was.
for broken in ("api", "download"):
    check(not p.put(9, broken) and p.files() == was and not p.wrote(), "with a broken %s it wrote to the page: %s" % (broken, p.wrote()))
# The new APK doesn't make it: the page still advertises the old build, whole. Then the same run again puts it up.
for broken in ("upload", "gone:%s-9.apk" % PRE, "half:%s-9.apk" % PRE):
    check(not p.put(9, broken) and p.live() == 8, "after %s the page advertises %s" % (broken, p.live()))
check(p.put(9) and p.live() == 9, "started again after a broken upload, build 9 didn't go up: " + p.said)
# version.json doesn't make it: the page advertises nothing for a while. An older run can't slip in, the same one can.
check(not p.put(10, "gone:version.json") and p.live() is None, "version.json was up after all")
check(not p.put(9) and p.live() is None, "an older build slipped in while version.json was missing")
check(p.put(10) and p.live() == 10, "started again without version.json, build 10 didn't go up: " + p.said)
# It is up, and the tidying broke off: again changes nothing, and the next build tidies.
check(p.put(11) and not p.put(12, "delete-asset") and p.live() == 12, "a broken tidy took build 12 down")
was = p.files()
check(p.put(12) and p.files() == was, "build 12 again after a broken tidy changed the page")
check(p.put(13) and p.live() == 13 and set(p.files()) == {*apk(12, 13), "version.json"}, "the next build didn't tidy up: %s" % list(p.files()))
# The page lost the file it advertises: the same run says so and leaves it, the next build puts it right.
os.remove(p.store + "/%s-13.apk" % PRE)
was = p.files()
check(not p.put(13) and p.files() == was and not p.wrote(), "a page that isn't whole was written to by the same build")
check(p.put(14) and p.live() == 14, "the next build didn't put the page right: " + p.said)
# A first page that breaks off.
q = Page()
check(not q.put(3, "upload") and q.live() is None and q.put(3) and q.live() == 3, "a first page that broke off can't be started again: " + q.said)
for x in (p, q):
    shutil.rmtree(x.dir)
print("PUT UP PASS" if not fails else "PUT UP FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
