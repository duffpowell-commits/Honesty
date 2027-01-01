#!/usr/bin/env python3
"""May this run put its build on the public download page? Every answer has to be yes, or nothing is touched.

  python3 release/gate.py            in the publish job, inside its queue
  python3 release/gate_tests.py      the rules, tried one at a time

Duff, Jan 1, 2027, asked whether every finished build should go public by itself once its checks pass: "Yes, by itself".
(Until then each build waited for a tag and his approval of that one build; PR #32's gate is in this file's history.) The reviews and the
play test happen before a pull request is merged, so what is left to check here is that this really is main's build:
  1. the run is for the main branch: a push, or somebody starting the workflow by hand on it. Never a pull request.
  2. the commit it built is on main. (Not "is main's newest": a later merge that only touches notes starts no build.)
  3. no newer build was ever started on the page. That goes by the numbered files there, finished or not, and never by
     version.json, which is missing for as long as a broken upload leaves it missing. The same build may run again:
     release/put_up.sh sends only what didn't arrive, and nothing of a build that is finished.
Checks, screens and android passing on the same commit is the job's `needs`; one publish at a time is its `concurrency`.
"""
import json, os, re, sys, urllib.error, urllib.request

MAIN = "refs/heads/main"


def refusals(f):
    """Everything that stands in the way, given the facts. Empty means go."""
    no = []
    if f["event"] not in ("push", "workflow_dispatch") or f["ref"] != MAIN:
        no.append("not a build of main: %s %s" % (f["event"], f["ref"]))
    if f["main_is"] not in ("ahead", "identical"):      # main, next to this commit
        no.append("%s isn't on main (%s)" % (f["sha"], f["main_is"]))
    if not isinstance(f["newest"], int):
        no.append("can't tell which builds are on the page")
    elif f["code"] < f["newest"]:
        no.append("build %d is older than build %d on the page" % (f["code"], f["newest"]))
    return no


def newest(release):
    """The highest build number any file on the page has: 0 with no page or an empty one, None if it holds files and no build."""
    names = [a["name"] for a in release.get("assets", [])]
    codes = [int(m.group(1)) for m in (re.match(r"^total-foxup-(\d+)\.(?:apk|json)$", n) for n in names) if m]
    return max(codes) if codes else (None if names else 0)


def get(path, missing=None):
    req = urllib.request.Request("https://api.github.com/repos/%s/%s" % (os.environ["GITHUB_REPOSITORY"], path),
                                 headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=30))
    except urllib.error.HTTPError as e:
        if e.code == 404 and missing is not None:
            return missing
        raise


def facts():
    return {"event": os.environ["GITHUB_EVENT_NAME"], "ref": os.environ["GITHUB_REF"], "sha": os.environ["GITHUB_SHA"],
            "main_is": get("compare/%s...main" % os.environ["GITHUB_SHA"]).get("status"), "code": int(os.environ["GITHUB_RUN_NUMBER"]),
            "newest": newest(get("releases/tags/play", {}))}


if __name__ == "__main__":
    no = refusals(facts())
    for line in no:
        print("::error::" + line)
    print("PUBLISH GATE " + ("CLOSED" if no else "OPEN"))
    sys.exit(1 if no else 0)
