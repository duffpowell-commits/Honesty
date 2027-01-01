#!/usr/bin/env python3
"""page_builds.py: which two builds the live update check takes, and when it may say there are none. Last line: PAGE BUILDS PASS or FAIL."""
import hashlib, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import put_up as P, page_builds

fails = []


def check(ok, what):
    if not ok:
        fails.append(what)
        print("FAIL  " + what)


build = lambda n: {"code": n, "apk": "%s-%d.apk" % (P.PRE, n), "sha256": hashlib.sha256(b"%d" % n).hexdigest(), "commit": "a" * 40}


class Site:
    """Gives these pages one after the other, then the last one again. An exception is raised."""
    def __init__(self, *pages):
        self.pages = list(pages)

    def page(self):
        p = self.pages.pop(0) if len(self.pages) > 1 else self.pages[0]
        if isinstance(p, Exception):
            raise p
        return p


def page(record, *extra, told=None, without=()):
    files = {b["apk"]: b["sha256"] for b in [*record.values(), *extra] if isinstance(b, dict)}
    if "up" in record:
        files["version.json"] = hashlib.sha256(P.told(told or record["up"]).encode()).hexdigest()
    return {"id": 1, "text": "Words.\n\n<!-- builds: %s -->" % json.dumps(record), "files": {n: s for n, s in files.items() if n not in without}}


def asks(what, want, *pages):
    try:
        got = page_builds.two(Site(*pages), tries=2)
    except (P.Trouble, P.Stop):
        got = "error"
    check(got == want, "%s: wanted %s, got %s" % (what, want, got))


good = page({"started": 229, "up": build(229), "before": build(228)})
asks("two builds", (228, 229), good)
asks("no page yet", None, None)
asks("one build so far", None, page({"started": 228, "up": build(228)}))
asks("a first build on its way", None, page({"started": 228}))
# Codex, PR #81: a lookup that fails is not "no page yet", and a newer APK that phones don't know of isn't the one before.
for said in ("gh: HTTP 502", "gh: HTTP 401", "gh: API rate limit exceeded (HTTP 403)", "connection reset"):
    asks("GitHub says " + said, "error", P.Trouble(said))
asks("230 uploaded, phones told about 229", (228, 229), page({"started": 230, "up": build(229), "before": build(228)}, build(230)))
asks("230 ready, phones told about 229", (228, 229), page({"started": 230, "ready": build(230), "up": build(229), "before": build(228)}))
# A page caught halfway comes right at the next look. One that stays that way is an error, not a skip.
half = page({"started": 229, "up": build(229), "before": build(228)}, told=build(230))
asks("caught halfway", (228, 229), half, good)
asks("version.json about another build", "error", half)
asks("no version.json", "error", page({"started": 229, "up": build(229), "before": build(228)}, without=("version.json",)))
asks("the one before is gone", "error", page({"started": 229, "up": build(229), "before": build(228)}, without=(build(228)["apk"],)))
# The same from the first build to the second, where a hasty look sees only one build: it isn't settled, so no skip.
turning = page({"started": 229, "up": build(228), "ready": build(229)}, told=build(229))
asks("the second build halfway", (228, 229), turning, good)
asks("stuck halfway to the second build", "error", turning)
asks("one build, and its APK is gone", "error", page({"started": 228, "up": build(228)}, without=(build(228)["apk"],)))
asks("one build, and no version.json", "error", page({"started": 228, "up": build(228)}, without=("version.json",)))
told_early = page({"started": 228, "ready": build(228)})
told_early["files"]["version.json"] = hashlib.sha256(P.told(build(228)).encode()).hexdigest()
asks("the first build halfway", None, told_early, page({"started": 228, "up": build(228)}))
asks("stuck halfway to the first build", "error", told_early)
asks("no record", "error", {"id": 1, "text": "Words.", "files": {"version.json": "1"}})
asks("a record the wrong way round", "error", page({"started": 229, "up": build(228), "before": build(229)}))
print("PAGE BUILDS PASS" if not fails else "PAGE BUILDS FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
