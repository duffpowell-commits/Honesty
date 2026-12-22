#!/usr/bin/env python3
"""May this run put a build on the public download page? Every answer has to be yes, or nothing is touched.

  python3 release/gate.py            in the publish job, after the owner's approval and inside its queue
  python3 release/gate_tests.py      the rules, tried one at a time

The rules (Codex, PR #32, Dec 22; the owner's words: nothing goes up without his yes):
  1. a tag named slop-wars-play-<number>, newly pushed. Not a branch, a merge, a pull request or a manual run.
  2. the tag is on the exact commit PR #32's reviewer passed: it is that PR's head, the label is codex-reviewed, and
     the newest FRESH-EYES verdict that names this commit in full is a PASS.
     The same goes for PR #27's head, the game underneath, and this commit contains it.
  3. the owner approved this run: the "play" environment asks for a reviewer. Without that rule it refuses.
  4. the build is newer than the one on the page.
Checks, screens and android passing on the same commit is the job's `needs`; one publish at a time is its `concurrency`.
"""
import json, os, re, sys, urllib.error, urllib.request

PR = 32
BASE = 27           # the game itself: this PR only adds the updater and the page, and its verdict says so
ENVIRONMENT = "play"
TAG = re.compile(r"^refs/tags/slop-wars-play-[1-9][0-9]*$")
VERDICT = re.compile(r"FRESH-EYES[^\n]{0,60}?(PASS|CHANGES REQUESTED|PARTIAL|FAIL)", re.I)


def verdict_for(sha, comments):
    """The newest FRESH-EYES verdict whose first lines name `sha` in full, or None."""
    said = None
    for c in sorted(comments, key=lambda c: c["created_at"]):
        body = c.get("body") or ""
        m = VERDICT.search(body[:400])
        if m and sha in body[:400]:
            said = m.group(1).upper()
    return said


def refusals(f):
    """Everything that stands in the way, given the facts. Empty means go."""
    no = []
    if f["event"] != "push" or f["ref_type"] != "tag" or not TAG.match(f["ref"] or ""):
        no.append("not a pushed slop-wars-play-<number> tag: %s %s" % (f["event"], f["ref"]))
    if not f["created"] or f["forced"] or f["deleted"]:
        no.append("the tag was moved or deleted, not newly made")
    if f["sha"] != f["tag_commit"]:
        no.append("this run built %s, the tag is on %s" % (f["sha"], f["tag_commit"]))
    if f["sha"] != f["pr_head"]:
        no.append("%s isn't the head of PR #%d (%s)" % (f["sha"], PR, f["pr_head"]))
    if "codex-reviewed" not in f["labels"] or "needs-codex-review" in f["labels"]:
        no.append("PR #%d isn't labelled codex-reviewed: %s" % (PR, f["labels"]))
    if verdict_for(f["sha"], f["comments"]) != "PASS":
        no.append("no FRESH-EYES PASS on PR #%d names %s" % (PR, f["sha"]))
    if not f["base_in"]:
        no.append("the head of PR #%d (%s) isn't in this build" % (BASE, f["base_head"]))
    if "codex-reviewed" not in f["base_labels"] or "needs-codex-review" in f["base_labels"] or verdict_for(f["base_head"], f["base_comments"]) != "PASS":
        no.append("PR #%d's head %s hasn't passed review" % (BASE, f["base_head"]))
    if not any(r.get("type") == "required_reviewers" and r.get("reviewers") for r in f["environment_rules"]):
        no.append('the "%s" environment doesn\'t ask the owner to approve' % ENVIRONMENT)
    if not isinstance(f["live_code"], int):
        no.append("can't tell which build is on the page now")
    elif f["code"] <= f["live_code"]:
        no.append("build %d isn't newer than build %d on the page" % (f["code"], f["live_code"]))
    return no


def get(path, missing=None):
    req = urllib.request.Request("https://api.github.com/repos/%s/%s" % (os.environ["GITHUB_REPOSITORY"], path),
                                 headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=30))
    except urllib.error.HTTPError as e:
        if e.code == 404 and missing is not None:
            return missing
        raise


def live_code(release):
    """The build number on the page: 0 with no page yet, None if there is a page that can't be read."""
    if release == {}:
        return 0
    codes = [int(m.group(1)) for a in release.get("assets", []) for m in [re.match(r"^slop-wars-(\d+)\.apk$", a["name"])] if m]
    return max(codes) if codes else (0 if not release.get("assets") else None)


def comments_on(pr):
    out, page = [], 1
    while True:
        more = get("issues/%d/comments?per_page=100&page=%d" % (pr, page))
        out += more
        if len(more) < 100:
            return out
        page += 1


def facts():
    event = json.load(open(os.environ["GITHUB_EVENT_PATH"]))
    ref, sha = os.environ["GITHUB_REF"], os.environ["GITHUB_SHA"]
    pr, base = get("pulls/%d" % PR), get("pulls/%d" % BASE)
    names = lambda p: [l["name"] for l in p["labels"]]
    tag = get("commits/" + ref.replace("refs/tags/", "tags/"), {}) if ref.startswith("refs/tags/") else {}
    return {"event": os.environ["GITHUB_EVENT_NAME"], "ref_type": os.environ["GITHUB_REF_TYPE"], "ref": ref, "sha": sha,
            "created": event.get("created", False), "forced": event.get("forced", False), "deleted": event.get("deleted", False),
            "tag_commit": tag.get("sha"), "pr_head": pr["head"]["sha"], "labels": names(pr), "comments": comments_on(PR),
            "base_head": base["head"]["sha"], "base_labels": names(base), "base_comments": comments_on(BASE),
            "base_in": get("compare/%s...%s" % (base["head"]["sha"], sha)).get("status") in ("ahead", "identical"),
            "environment_rules": get("environments/" + ENVIRONMENT, {}).get("protection_rules", []),
            "code": int(os.environ["GITHUB_RUN_NUMBER"]), "live_code": live_code(get("releases/tags/play", {}))}


if __name__ == "__main__":
    no = refusals(facts())
    for line in no:
        print("::error::" + line)
    print("PUBLISH GATE " + ("CLOSED" if no else "OPEN"))
    sys.exit(1 if no else 0)
