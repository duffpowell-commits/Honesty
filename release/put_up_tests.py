#!/usr/bin/env python3
"""put_up.py against a pretend GitHub that breaks off at every step: before doing it, after doing it, halfway through a file,
or with the old file gone and the new one not sent. After every change to the page, as a phone could see it:
  - what version.json names is there, whole
  - so is the build it named before that, for a phone that was just told about it, and neither ever changes
  - the build it names never goes back
and a run for a build lower than one that ever began to go up is refused and changes nothing. Last line: PUT UP PASS or FAIL."""
import hashlib, itertools, json, os, random, sys, tempfile
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import put_up as P

fails = []
COMMIT = "a" * 40
room = tempfile.TemporaryDirectory()
sha = lambda b: hashlib.sha256(b).hexdigest()


def check(ok, what):
    if not ok:
        fails.append(what)
        if len(fails) < 15:
            print("FAIL  " + what)


class Pretend:
    """The page, in memory. `trouble` is (which call to break, how)."""
    def __init__(self):
        self.text, self.files, self.half = None, {}, set()
        self.seen, self.bytes, self.changes, self.top, self.story = [], {}, 0, 0, []
        self.trouble, self.calls = None, 0

    def copy(self):
        new = Pretend()
        new.__dict__.update(self.__dict__, files=dict(self.files), half=set(self.half), seen=list(self.seen), bytes=dict(self.bytes), story=list(self.story))
        return new

    def step(self, do, gone=None, half=None):
        self.calls += 1
        how = self.trouble[1] if self.trouble and self.trouble[0] == self.calls else None
        if how == "before":
            raise P.Trouble("broke before")
        if how == "gone" and gone or how == "half" and half:
            (gone if how == "gone" else half)()
            self.changed()
            raise P.Trouble("broke: " + how)
        out = do()
        if how:
            raise P.Trouble("broke after")
        return out

    def changed(self):
        """Looks at the page the way a phone would, after every single change."""
        self.changes += 1
        f = self.files
        if "version.json" in f and "version.json" not in self.half:
            v = json.loads(f["version.json"])
            if not self.seen or self.seen[-1] != v["code"]:
                check(not self.seen or v["code"] > self.seen[-1], "%s: phones were told %s and then %s" % (self.story, self.seen, v["code"]))
                self.seen.append(v["code"])
                self.bytes[v["code"]] = v["sha256"]
        for code in self.seen[-2:]:
            name = "%s-%d.apk" % (P.PRE, code)
            check(name not in self.half and sha(f.get(name, b"")) == self.bytes[code], "%s: phones were told %s, and build %d isn't there as it was" % (self.story, self.seen, code))

    def page(self):
        return self.step(lambda: None if self.text is None else {"id": 1, "text": self.text, "files": {n: None if n in self.half else sha(b) for n, b in self.files.items()}})

    def create(self, text):
        self.step(lambda: (setattr(self, "text", text), self.changed()))

    def write(self, page, text):
        self.step(lambda: (setattr(self, "text", text), self.changed()))

    def send(self, name, path):
        def gone():
            self.files.pop(name, None), self.half.discard(name)

        def half():
            self.files[name] = b"half"
            self.half.add(name)

        def whole():
            self.files[name] = open(path, "rb").read()
            self.half.discard(name)
            self.changed()
        self.step(whole, gone, half)

    def delete(self, name):
        self.step(lambda: (self.files.pop(name), self.half.discard(name), self.changed()))

    def go(self, code, trouble=None, bytes_="one"):
        """One run. True if it says the build is up."""
        self.story.append((code, trouble))
        self.trouble, self.calls = trouble, 0
        was = (self.text, dict(self.files), set(self.half), self.changes)
        path = "%s/%d-%s" % (room.name, code, bytes_)
        if not os.path.exists(path):
            open(path, "w").write("app %d %s" % (code, bytes_))
        began = self.top
        try:
            P.put_up(self, code, path, COMMIT, "The words for build %d." % code, wait=0)
            ok = True
        except P.Stop:
            ok = False
            check(code < began or trouble, "%s: build %d was refused" % (self.story, code))
        except P.Trouble:
            ok = False
        if code < began:
            check(not ok and (self.text, self.files, self.half) == was[:3] and self.changes == was[3], "%s: build %d got in after build %d began" % (self.story, code, began))
        elif self.changes > was[3]:
            self.top = max(self.top, code)
        if ok:
            check(self.seen[-1] == code, "%s: it says build %d is up, phones are told %s" % (self.story, code, self.seen))
        if trouble is None and code >= began:
            check(ok, "%s: build %d couldn't go up with nothing in the way" % (self.story, code))
            left = {n for n in self.files if n.endswith(".apk")}
            check(left == {"%s-%d.apk" % (P.PRE, c) for c in self.seen[-2:]}, "%s: phones were told %s, the page holds %s" % (self.story, self.seen, sorted(left)))
            check(self.text.startswith("The words for build %d." % code), "%s: the page's words are another build's" % self.story)
        return ok


HOW = ("before", "after", "gone", "half")
start = Pretend()
check(start.go(8) and start.go(9) and start.seen == [8, 9], "two builds in a row didn't go up")
probe = start.copy()
probe.go(10)
LONGEST = probe.calls + 3         # a run that has to catch up first makes a call or two more
troubles = [None] + [(k, h) for k in range(1, LONGEST) for h in HOW]

# The cases Codex found, by name: #48 and #80.
# A build that broke off is skipped: 9, the last one phones heard of, outlives 11.
for what in ("half", "gone"):
    for k in range(1, LONGEST):
        q = start.copy()
        q.go(10, (k, what))
        q.go(11)
        check(q.seen[-1] == 11 and "%s-9.apk" % P.PRE in q.files or 10 in q.seen, "9 is gone after 10 broke (%s at %d) and 11 went up" % (what, k))
# 10 sent by half, then lost altogether by its second try: 9 is refused, by the publisher itself.
for k, j in itertools.product(range(1, LONGEST), repeat=2):
    q = start.copy()
    q.go(10, (k, "half"))
    q.go(10, (j, "gone"), "two")
    if q.top == 10:
        was = q.changes
        check(not q.go(9, None, "two") and q.changes == was, "9 got in after 10 began (half at %d, gone at %d)" % (k, j))

# A build that arrived whole and wasn't told yet isn't sent a second time, even if the run built other bytes.
for k in range(1, LONGEST):
    q = start.copy()
    q.go(10, (k, "before"))
    if P.STATE.search(q.text) and '"ready"' in q.text:
        was = q.files["%s-10.apk" % P.PRE]
        check(q.go(10, None, "two") and q.files["%s-10.apk" % P.PRE] == was, "a build that was ready was sent again (broke at %d)" % k)

# Every pair of broken runs of 9, 10 and 11, then each of them with nothing in the way.
n = 0
for (a, t), (b, u) in itertools.product(itertools.product((9, 10, 11), troubles), repeat=2):
    one = start.copy()
    one.go(a, t, "two")
    one.go(b, u, "three")
    for c in (9, 10, 11, 12):
        last = one.copy()
        last.go(c, None, "four")
        last.go(13)
        n += 1
# Long unlucky streaks, and first pages that break off.
luck = random.Random(80)
for _ in range(6000):
    q, top = (start.copy() if luck.random() < .7 else Pretend()), 10
    for _ in range(luck.randrange(2, 9)):
        top += luck.random() < .35
        q.go(max(1, top - luck.choice((0, 0, 0, 1, 2))), luck.choice(troubles) if luck.random() < .8 else None, luck.choice("abc"))
    q.go(top + 1)
    n += 1

# A page whose record is gone or makes no sense is left alone, whichever build asks.
real = json.loads(P.STATE.search(start.text).group(1))
eight, nine, ten = real["before"], real["up"], {"code": 10, "apk": "%s-10.apk" % P.PRE, "sha256": "0" * 64, "commit": COMMIT}
line = lambda **s: "Words.\n\n<!-- builds: %s -->" % json.dumps({k: v for k, v in s.items() if v is not None})
nonsense = {
    "nothing": "", "words only": "words only", "an empty record": line(), "a list": "<!-- builds: [] -->", "a cut record": start.text[:-9],
    "a number in words": line(started="9", up=nine), "no start": line(up=nine, before=eight), "a start of 0": line(started=0),
    "up after the last start": line(started=8, up=nine), "another build's file": line(started=9, up={**nine, "apk": eight["apk"]}),
    "no checksum": line(started=9, up={**nine, "sha256": "x"}), "a build 0": line(started=9, up=nine, before={**eight, "code": 0, "apk": "%s-0.apk" % P.PRE}),
    # Codex, PR #48: each part fine, and not together. This one took phones from 9 back to 8.
    "an old build ready": line(started=10, up=nine, before=eight, ready=eight), "ready below the start": line(started=11, up=nine, before=eight, ready=ten),
    "ready is what is up": line(started=9, up=nine, before=eight, ready=nine), "ready below what is up": line(started=9, up=nine, ready=eight),
    "before without up": line(started=9, before=eight), "before is what is up": line(started=9, up=nine, before=nine),
    "before after up": line(started=9, up=eight, before=nine),
    # Fine by itself, and not next to the page: phones are told about 9.
    "a record behind the page": line(started=9, up=eight), "a record that knows no build": line(started=9), "a record ahead of the page": line(started=10, up=ten, before=nine)}
for what, text in nonsense.items():
    for code in (8, 9, 10, 11, 12):
        q = start.copy()
        q.text = text
        was = (dict(q.files), q.changes)
        try:
            P.put_up(q, code, "%s/10-one" % room.name, COMMIT, "", wait=0)
            check(False, "%s: build %d went up on a page with this record" % (what, code))
        except P.Stop:
            pass
        check((q.files, q.changes, q.text) == was + (text,), "%s: build %d changed a page with this record" % (what, code))

# The page lost the APK phones are told about: the same build leaves it, the next one puts it right.
q = start.copy()
del q.files["%s-9.apk" % P.PRE]
q.changed = lambda: None
try:
    P.put_up(q, 9, "%s/9-one" % room.name, COMMIT, "", wait=0)
    check(False, "a build whose APK is gone says it is up")
except P.Stop:
    pass
P.put_up(q, 10, "%s/10-one" % room.name, COMMIT, "", wait=0)
check(json.loads(q.files["version.json"])["code"] == 10 and "%s-10.apk" % P.PRE in q.files, "the next build didn't put the page right")

# What the real one asks of gh, with a gh that writes down its words.
with tempfile.TemporaryDirectory() as d:
    open(d + "/gh", "w").write("""#!/usr/bin/env python3
import json, os, sys
a = sys.argv[1:]
open(os.environ['ASKED'], 'a').write(json.dumps(a) + '\\n')
if 'upload' in a: assert os.path.basename(a[3]) == 'x-1.apk' and open(a[3]).read() == 'app'
if a[0] == 'api' and '-X' not in a:
    if os.environ.get('NONE'): sys.exit('gh: Not Found (HTTP 404)')
    if os.environ.get('DOWN'): sys.exit('gh: HTTP 502')
    print(json.dumps({'id': 7, 'body': None, 'assets': [{'name': 'a', 'state': 'uploaded', 'digest': 'sha256:12'}, {'name': 'b', 'state': 'starter', 'digest': None}]}))
""")
    os.chmod(d + "/gh", 0o755)
    open(d + "/f", "w").write("app")
    kept = dict(os.environ)
    os.environ.update(PATH=d + ":" + os.environ["PATH"], ASKED=d + "/asked", GITHUB_REPOSITORY="o/r", GITHUB_SHA=COMMIT)
    g = P.GitHub()
    page = g.page()
    check(page == {"id": 7, "text": "", "files": {"a": "12", "b": None}}, "the real page is misread: %s" % page)
    g.create("t"), g.write(page, "new\nwords"), g.send("x-1.apk", d + "/f"), g.delete("x-1.apk")
    asked = [json.loads(l) for l in open(d + "/asked")]
    check(asked[1][:3] == ["release", "create", P.TAG] and "--prerelease" in asked[1], "create asks: %s" % asked[1])
    check(asked[2] == ["api", "-X", "PATCH", "repos/o/r/releases/7", "-f", "body=new\nwords", "--silent"], "write asks: %s" % asked[2])
    check(asked[3][:3] == ["release", "upload", P.TAG] and "--clobber" in asked[3], "send asks: %s" % asked[3])
    check(asked[4][:4] == ["release", "delete-asset", P.TAG, "x-1.apk"] and "--yes" in asked[4], "delete asks: %s" % asked[4])
    os.environ["NONE"] = "1"
    check(g.page() is None, "no page yet counts as a page")
    del os.environ["NONE"]
    os.environ["DOWN"] = "1"
    try:
        g.page()
        check(False, "GitHub being down counts as no page yet")
    except P.Trouble:
        pass
    os.environ.clear(), os.environ.update(kept)
print("%d broken histories tried" % n)
print("PUT UP PASS" if not fails else "PUT UP FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
