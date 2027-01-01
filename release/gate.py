#!/usr/bin/env python3
"""May this run put its build on the public download page? Every answer has to be yes, or nothing is touched.

  python3 release/gate.py            in the publish job, inside its queue
  python3 release/gate_tests.py      the rules, tried one at a time

Duff, Jan 1, 2027: every game's phone app updates itself, so every build of main goes up. (Until then each build
waited for a tag and his approval of that one build; PR #32's gate is in this file's history.) The reviews and the
play test happen before a pull request is merged, so what is left to check here is that this really is main's build:
  1. the run is for the main branch: a push, or somebody starting the workflow by hand on it. Never a pull request.
  2. the commit it built is on main. (Not "is main's newest": a later merge that only touches notes starts no build.)
  3. the build is newer than the one on the page, or is that same build being put up again after a broken upload.
Checks, screens and android passing on the same commit is the job's `needs`; one publish at a time is its `concurrency`.
"""
import json, os, sys, urllib.error, urllib.request

MAIN = "refs/heads/main"


def refusals(f):
    """Everything that stands in the way, given the facts. Empty means go."""
    no = []
    if f["event"] not in ("push", "workflow_dispatch") or f["ref"] != MAIN:
        no.append("not a build of main: %s %s" % (f["event"], f["ref"]))
    if f["main_is"] not in ("ahead", "identical"):      # main, next to this commit
        no.append("%s isn't on main (%s)" % (f["sha"], f["main_is"]))
    if not isinstance(f["live_code"], int):
        no.append("can't tell which build is on the page now")
    elif f["code"] < f["live_code"] or f["code"] == f["live_code"] and f["sha"] != f["live_sha"]:
        no.append("build %d isn't newer than build %d on the page" % (f["code"], f["live_code"]))
    return no


def live(release, read):
    """(build number, commit) on the page: (0, None) with no page or nothing up yet, (None, None) if it can't be read."""
    names = [a["name"] for a in release.get("assets", [])]
    if "version.json" not in names:
        return 0, None
    try:
        page = read()
        return int(page["code"]), page["commit"]
    except (ValueError, KeyError, TypeError, OSError):
        return None, None


def get(path, missing=None):
    req = urllib.request.Request("https://api.github.com/repos/%s/%s" % (os.environ["GITHUB_REPOSITORY"], path),
                                 headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=30))
    except urllib.error.HTTPError as e:
        if e.code == 404 and missing is not None:
            return missing
        raise


def page():
    return json.load(urllib.request.urlopen("https://github.com/%s/releases/download/play/version.json" % os.environ["GITHUB_REPOSITORY"], timeout=30))


def facts():
    code, sha = live(get("releases/tags/play", {}), page)
    return {"event": os.environ["GITHUB_EVENT_NAME"], "ref": os.environ["GITHUB_REF"], "sha": os.environ["GITHUB_SHA"],
            "main_is": get("compare/%s...main" % os.environ["GITHUB_SHA"]).get("status"), "code": int(os.environ["GITHUB_RUN_NUMBER"]),
            "live_code": code, "live_sha": sha}


if __name__ == "__main__":
    no = refusals(facts())
    for line in no:
        print("::error::" + line)
    print("PUBLISH GATE " + ("CLOSED" if no else "OPEN"))
    sys.exit(1 if no else 0)
