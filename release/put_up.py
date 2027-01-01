#!/usr/bin/env python3
"""Puts one build on the public download page (the "play" release), where the game looks for updates.

  release/put_up.py <build number> <apk> <commit> <file with the page's words>

The page is the APKs and version.json, which is what phones read. What has happened to it is kept in the page's own text,
in a comment nobody sees, because GitHub changes that text all at once or not at all, which files can't do:
  started  the highest build that ever began to go up. Written before any file is touched; nothing lower gets in after it.
  ready    a build whose APK arrived whole and that phones haven't been told about yet
  up       the build version.json names       before  the one it named before that
A build that is ready, up or before is never written to again, whatever breaks off and however often a run is started
again. Only the APKs of up and before stay. Anything unexpected stops here with the page as it is.
Tried by release/put_up_tests.py against a pretend GitHub.
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile, time

TAG, PRE, TITLE = "play", "total-foxup", "Total Foxup: test build"
STATE = re.compile(r"\n*<!-- builds: (\{.*\}) -->\s*$")


class Trouble(Exception):
    """GitHub didn't do it, or may not have."""


class Stop(Exception):
    """It mustn't go on."""


class GitHub:
    """The page itself, through gh."""
    def __init__(self):
        self.repo = os.environ["GITHUB_REPOSITORY"]

    def gh(self, *args):
        r = subprocess.run(["gh", *args], capture_output=True, text=True)
        if r.returncode:
            raise Trouble((r.stderr or r.stdout).strip() or "gh failed")
        return r.stdout

    def page(self):
        """{"id", "text", "files": {name: checksum, or None while it isn't whole}}, or None with no page yet."""
        try:
            r = json.loads(self.gh("api", "repos/%s/releases/tags/%s" % (self.repo, TAG)))
        except Trouble as e:
            if "HTTP 404" in str(e):
                return None
            raise
        return {"id": r["id"], "text": r.get("body") or "",
                "files": {a["name"]: (a.get("digest") or "").partition("sha256:")[2] or None if a.get("state") == "uploaded" else None for a in r["assets"]}}

    def create(self, text):
        self.gh("release", "create", TAG, "--repo", self.repo, "--prerelease", "--target", os.environ["GITHUB_SHA"], "--title", TITLE, "--notes", text)

    def write(self, page, text):
        self.gh("api", "-X", "PATCH", "repos/%s/releases/%s" % (self.repo, page["id"]), "-f", "body=" + text, "--silent")

    def send(self, name, path):
        with tempfile.TemporaryDirectory() as d:       # the name on the page is the file's own name
            to = os.path.join(d, name)
            os.link(path, to) if os.stat(path).st_dev == os.stat(d).st_dev else shutil.copy(path, to)
            self.gh("release", "upload", TAG, to, "--repo", self.repo, "--clobber")

    def delete(self, name):
        self.gh("release", "delete-asset", TAG, name, "--repo", self.repo, "--yes")


def summed(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for piece in iter(lambda: f.read(1 << 20), b""):
            h.update(piece)
    return h.hexdigest()


def told(build):
    """version.json for a build, always the same bytes."""
    return json.dumps({k: build[k] for k in ("code", "apk", "sha256", "commit")}) + "\n"


def state_of(page):
    """What has happened to the page. It has to make sense, or nobody writes to it."""
    m = STATE.search(page["text"])
    try:
        s = json.loads(m.group(1))
        ok = type(s["started"]) is int and s["started"] > 0 and set(s) <= {"started", "ready", "up", "before"}
        for k in ("ready", "up", "before"):
            b = s.get(k)
            ok = ok and (b is None or type(b["code"]) is int and b["code"] > 0 and b["apk"] == "%s-%d.apk" % (PRE, b["code"]) and re.fullmatch("[0-9a-f]{64}", b["sha256"])
                         and re.fullmatch("[0-9a-f]{40}", b["commit"]) and b["code"] <= s["started"])
        # And next to each other: what is ready is the build that began last, and each was told after the one before.
        ready, up, before = (s.get(k) and s[k]["code"] for k in ("ready", "up", "before"))
        ok = ok and (not ready or ready == s["started"] and ready > (up or 0)) and (not before or bool(up) and before < up)
    except (AttributeError, KeyError, TypeError, ValueError):
        ok = False
    if not ok:
        raise Stop("the page's own record of its builds is missing or makes no sense. Nothing was changed: somebody has to look at it")
    return s


def put_up(site, code, apk, commit, words, wait=5.0):
    page = site.page()
    if page is None:
        site.create("Uploading.\n\n<!-- builds: %s -->" % json.dumps({"started": code}))
        page = site.page()
        if page is None:
            raise Trouble("the page was made and isn't there")
    s = state_of(page)
    whole = lambda name, sum_: page["files"].get(name) == sum_

    def record(text=None):
        text = STATE.sub("", page["text"]) if text is None else text.rstrip("\n")
        site.write(page, "%s\n\n<!-- builds: %s -->" % (text, json.dumps({k: v for k, v in s.items() if v})))
        page["text"] = text + "\n\n<!-- builds: %s -->" % json.dumps({k: v for k, v in s.items() if v})

    def send(name, path, sum_):
        nonlocal page
        site.send(name, path)
        for again in range(3):        # GitHub may take a moment to say what it got
            files = (site.page() or {"files": {}})["files"]
            page["files"] = files
            if whole(name, sum_):
                return
            time.sleep(wait)
        raise Trouble("%s didn't arrive whole" % name)

    def tell(build):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "told")
            with open(path, "w") as f:
                f.write(told(build))
            send("version.json", path, summed(path))

    def is_told(build):
        return whole("version.json", hashlib.sha256(told(build).encode()).hexdigest())

    if page["files"].get("version.json") and not any(b and is_told(b) for b in (s.get("ready"), s.get("up"))):
        raise Stop("phones are told about a build the page's record doesn't know. Nothing was changed: somebody has to look at it")

    # A run that broke off after phones were told, and before it could write that down.
    caught_up = bool(s.get("ready")) and is_told(s["ready"])
    if caught_up:
        s["before"], s["up"], s["ready"] = s.get("up"), s["ready"], None
    if code < s["started"]:
        raise Stop("build %d is older than build %d, which already began to go up. Nothing was changed" % (code, s["started"]))
    if code > s["started"]:
        s["started"], s["ready"] = code, None
        caught_up = True
    if caught_up:
        record()

    up = s.get("up")
    if up and up["code"] == code:
        if not whole(up["apk"], up["sha256"]):
            raise Stop("build %d is what phones are told about, and its APK isn't whole. Nothing was changed: a new build puts it right" % code)
        if not is_told(up):
            tell(up)
    else:
        ready = s.get("ready")
        if not (ready and whole(ready["apk"], ready["sha256"])):
            name, sum_ = "%s-%d.apk" % (PRE, code), summed(apk)
            send(name, apk, sum_)
            s["ready"] = {"code": code, "apk": name, "sha256": sum_, "commit": commit}
            record()
        tell(s["ready"])              # from here on phones are told about this build
        s["before"], s["up"], s["ready"] = up, s["ready"], None
    record(words)
    keep = {b["apk"] for b in (s["up"], s.get("before")) if b}
    for name in sorted(page["files"]):
        if re.fullmatch(re.escape(PRE) + r"-\d+\.apk", name) and name not in keep:
            site.delete(name)
    return s


if __name__ == "__main__":
    try:
        done = put_up(GitHub(), int(sys.argv[1]), sys.argv[2], sys.argv[3], open(sys.argv[4]).read())
    except (Trouble, Stop) as e:
        sys.exit("::error::%s" % e)
    print("UP " + told(done["up"]), end="")
