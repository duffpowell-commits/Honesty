#!/usr/bin/env python3
"""The publish gate, one broken fact at a time, and the shape of the job around it. Last line: GATE TESTS PASS or FAIL."""
import copy, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
fails = []


def check(ok, what):
    if not ok:
        fails.append(what)
        print("FAIL  " + what)


# The job's shape: what GitHub itself enforces before gate.py runs.
flow = open(os.environ.get("GATE_WORKFLOW", os.path.join(here, "..", ".github", "workflows", "slop-wars-campaign.yml"))).read()
jobs = dict(re.findall(r"(?ms)^  ([a-z]+):\n(.*?)(?=^  [a-z]+:\n|\Z)", flow.split("\njobs:\n")[1]))
job = jobs.get("publish", "")
when = re.search(r"(?m)^    if: (.*)$", job)
when = when.group(1) if when else ""
check("github.event_name == 'push'" in when and "github.ref_type == 'tag'" in when and "startsWith(github.ref, 'refs/tags/slop-wars-play-')" in when
      and "||" not in when and "always" not in when, "publish can start for something other than a pushed play tag: if: " + when)
check(re.search(r"(?m)^    environment: play$", job), "publish doesn't wait for the owner in the play environment")
check(re.search(r"(?m)^    concurrency:\n      group: slop-wars-publish\n      cancel-in-progress: false$", job), "two publishes can run at once")
check(re.search(r"(?m)^    needs: \[checks, screens, android\]$", job), "publish doesn't need checks, screens and android")
steps = re.findall(r"(?m)^      - (?:name|uses|run): (.*)$", job)
gate_at = job.find("python3 release/gate.py")
check(gate_at > 0 and gate_at < min([job.find(w) for w in ("gh release", "gh api -X") if w in job] or [0]), "something touches the release before the gate")
writers = [n for n, body in jobs.items() if re.search(r"contents: write|actions: write|write-all", body)]
check(writers == ["publish"] and not re.search(r"(?m)^  [a-z-]+: write", flow.split("\njobs:\n")[0]), "jobs that can write: %s" % writers)
check(re.search(r"(?m)^  push:\n    tags: \[\"slop-wars-play-\*\"\]$", flow) and "branches" not in flow.split("\njobs:\n")[0], "the workflow starts on branch pushes")

# The rules.
try:
    sys.path.insert(0, here)
    import gate
except ImportError:
    gate = None
    check(False, "there is no gate")
if gate:
    SHA, OLD = "a" * 40, "b" * 40
    def note(text, at, **more):
        return {**{"created_at": at, "updated_at": at, "body": text + " — Vig/Codex", "user": {"login": gate.OWNER}, "author_association": "OWNER"}, **more}
    duff = {"type": "User", "reviewer": {"login": gate.OWNER}}
    yes = {"state": "approved", "user": {"login": gate.OWNER}, "environments": [{"name": "play"}]}
    passed = "FRESH-EYES REVIEW: PASS `%s`" % SHA
    good = {"event": "push", "ref_type": "tag", "ref": "refs/tags/slop-wars-play-1", "created": True, "forced": False, "deleted": False, "sha": SHA,
            "tag_commit": SHA, "pr_head": SHA, "labels": ["codex-reviewed"], "code": 60, "live_code": 0,
            "comments": [note("**FRESH-EYES REVIEW: CHANGES REQUESTED — exact head `%s`.**" % OLD, "2026-12-22T16:00:00Z"),
                         note("**FRESH-EYES RE-REVIEW: PASS — scoped.** Exact head `%s`." % SHA, "2026-12-22T17:00:00Z")],
            "base_head": "c" * 40, "base_labels": ["codex-reviewed"], "base_comments": [note("FRESH-EYES REVIEW: PASS `%s`" % ("c" * 40), "1")], "base_in": True,
            "environment_rules": [{"type": "required_reviewers", "reviewers": [duff]}], "admins_can_bypass": False, "approvals": [yes]}
    check(gate.refusals(good) == [], "a build that has everything was refused: %s" % gate.refusals(good))
    broken = {
        "a manual run": {"event": "workflow_dispatch"}, "a pull request": {"event": "pull_request", "ref": "refs/pull/32/merge", "ref_type": "branch"},
        "a branch push": {"ref": "refs/heads/main", "ref_type": "branch"}, "another tag": {"ref": "refs/tags/v1"},
        "a tag with words after it": {"ref": "refs/tags/slop-wars-play-1-try"}, "a moved tag": {"forced": True, "created": False}, "a deleted tag": {"deleted": True},
        "a tag moved since": {"tag_commit": OLD}, "a commit that isn't the PR's head": {"pr_head": OLD}, "no label": {"labels": []},
        "both labels": {"labels": ["codex-reviewed", "needs-codex-review"]}, "a pass for another commit": {"comments": [note("FRESH-EYES REVIEW: PASS `%s`" % OLD, "1")]},
        "a pass for a short name": {"comments": [note("FRESH-EYES REVIEW: PASS `%s`" % SHA[:7], "1")]}, "no verdict": {"comments": [note("looks good %s" % SHA, "1")]},
        "a pass taken back": {"comments": good["comments"] + [note("FRESH-EYES REVIEW: CHANGES REQUESTED `%s`" % SHA, "2026-12-22T18:00:00Z")]},
        "a partial pass": {"comments": [note("FRESH-EYES REVIEW: PARTIAL `%s`" % SHA, "1")]},
        "a game that hasn't passed": {"base_comments": []}, "a game waiting for review": {"base_labels": ["needs-codex-review"]}, "a build without the passed game in it": {"base_in": False},
        "no owner approval set up": {"environment_rules": []}, "an approval rule with nobody in it": {"environment_rules": [{"type": "required_reviewers", "reviewers": []}]},
        "somebody else as approver": {"environment_rules": [{"type": "required_reviewers", "reviewers": [{"type": "User", "reviewer": {"login": "someone"}}]}]},
        "a second approver beside him": {"environment_rules": [{"type": "required_reviewers", "reviewers": [duff, {"type": "User", "reviewer": {"login": "someone"}}]}]},
        "a team as approver": {"environment_rules": [{"type": "required_reviewers", "reviewers": [{"type": "Team", "reviewer": {"slug": gate.OWNER}}]}]},
        "admins able to skip it": {"admins_can_bypass": True}, "no word on admins": {"admins_can_bypass": None},
        "no approval of this run": {"approvals": []}, "his no": {"approvals": [{**yes, "state": "rejected"}]}, "a no after a yes": {"approvals": [yes, {**yes, "state": "rejected"}]},
        "somebody else's yes": {"approvals": [{**yes, "user": {"login": "someone"}}]}, "a yes for another environment": {"approvals": [{**yes, "environments": [{"name": "github-pages"}]}]},
        "a stranger's pass": {"comments": [note(passed, "1", user={"login": "someone"}, author_association="NONE")]},
        "a stranger with his name in the text": {"comments": [note(passed + " " + gate.OWNER, "1", user={"login": "duffpowell-commit"}, author_association="CONTRIBUTOR")]},
        "a pass edited afterwards": {"comments": [note(passed, "1", updated_at="2")]}, "the builder's own pass": {"comments": [note(passed + "\n_Generated by [Claude Code](https://claude.ai/code)_", "1")]},
        "an unsigned pass": {"comments": [{**note(passed, "1"), "body": passed}]}, "a stranger's pass on the game": {"base_comments": [note("FRESH-EYES REVIEW: PASS `%s`" % ("c" * 40), "1", user={"login": "someone"}, author_association="NONE")]},
        "a wait timer only": {"environment_rules": [{"type": "wait_timer"}]}, "an older build": {"live_code": 61}, "the same build": {"live_code": 60}, "an unreadable page": {"live_code": None}}
    stranger = {"comments": good["comments"] + [note("FRESH-EYES REVIEW: CHANGES REQUESTED `%s`" % SHA, "2026-12-22T18:00:00Z", user={"login": "someone"}, author_association="NONE")]}
    check(gate.refusals({**good, **stranger}) == [], "a stranger's comment can hold up a passed build")
    for what, change in broken.items():
        f = copy.deepcopy(good)
        f.update(change)
        check(gate.refusals(f) != [], "%s was let through" % what)
    asset = lambda *names: {"assets": [{"name": n} for n in names]}
    check(gate.live_code({}) == 0 and gate.live_code(asset()) == 0, "a first page isn't build 0")
    check(gate.live_code(asset("slop-wars-9.apk", "slop-wars-12.apk", "version.json")) == 12, "the newest build on the page is misread")
    check(gate.live_code(asset("version.json")) is None, "a page without an APK counts as readable")
print("%d broken facts tried" % len(broken)) if gate else None
print("GATE TESTS PASS" if not fails else "GATE TESTS FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
