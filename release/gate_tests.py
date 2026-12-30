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

# The words a player reads: the game's name is Total Foxup.
read = lambda *path: open(os.path.join(here, "..", *path)).read()
for where, text in (("the update screen", read("project", "updater.gd")), ("the page", read("release", "page.md")), ("the publish job", job)):
    check(not re.search(r"slop wars", text, re.I), "%s still says the old name" % where)
    check("Total Foxup" in text, "%s doesn't say Total Foxup" % where)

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
    def review(text, at, **more):
        """A pull request review, as GitHub's API gives one: no word on edits, but the commit it was left on."""
        return {**{"submitted_at": at, "state": "COMMENTED", "commit_id": SHA, "body": text + " — Vig/Codex", "user": {"login": gate.OWNER}, "author_association": "OWNER"}, **more}
    duff = {"type": "User", "reviewer": {"login": gate.OWNER}}
    yes = {"state": "approved", "user": {"login": gate.OWNER}, "environments": [{"name": "play"}]}
    passed = "FRESH-EYES REVIEW: PASS `%s`" % SHA
    # Codex, review 6500604459: a refusal that only mentions a pass went through as one. The first six also take back an earlier pass.
    unclear = [t % SHA for t in ("PARTIAL — previous FRESH-EYES REVIEW: PASS is withdrawn `%s`", "FRESH-EYES REVIEW: NO PASS — PARTIAL `%s`",
               "FRESH-EYES REVIEW: NOT A PASS `%s`", "FRESH-EYES REVIEW: PASS withdrawn `%s`", "FRESH-EYES REVIEW: PASS `%s`\nCorrection: FAIL", "FRESH-EYES REVIEW: **FAIL**, was PASS `%s`",
               "Earlier: FRESH-EYES REVIEW: PASS `%s`", "FRESH-EYES REVIEW: could PASS once CI is green `%s`", "FRESH-EYES REVIEW: PASS? `%s`", "FRESH-EYES REVIEW: PASSABLE `%s`",
               "FRESH-EYES REVIEW: PASS pending CI `%s`")]
    # Vig, comment 8224110822: the same refusals in small letters, or in another form of the word, went through.
    lower = [t % SHA for t in ("FRESH-EYES REVIEW: PASS \u2014 fail on item 2 `%s`", "FRESH-EYES REVIEW: PASS \u2014 partial, item 2 still open `%s`",
             "FRESH-EYES REVIEW: PASS `%s`\nCorrection: this fails on item 2", "FRESH-EYES REVIEW: PASS `%s`\nItem 2 Failed", "FRESH-EYES REVIEW: PASS `%s` only partially",
             "FRESH-EYES REVIEW: PASS `%s`\nI withdraw this", "FRESH-EYES REVIEW: PASS `%s`\nChanges\nrequested", "fresh-eyes review: fail `%s`", "Fresh-Eyes Review: Partial `%s`")]
    good = {"event": "push", "ref_type": "tag", "ref": "refs/tags/slop-wars-play-1", "created": True, "forced": False, "deleted": False, "sha": SHA,
            "tag_commit": SHA, "pr_head": SHA, "labels": ["codex-reviewed"], "code": 60, "live_code": 0,
            "comments": [note("**FRESH-EYES REVIEW: CHANGES REQUESTED — exact head `%s`.**" % OLD, "2026-12-22T16:00:00Z"),
                         note("**FRESH-EYES RE-REVIEW: PASS — scoped.** Exact head `%s`." % SHA, "2026-12-22T17:00:00Z")],
            "reviews": [], "main_head": "c" * 40, "main_in": True, "main_same": False,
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
        "a build without the current main in it": {"main_in": False}, "no word on main": {"main_in": None, "main_same": None},
        "a review of another commit": {"comments": [], "reviews": [review("FRESH-EYES REVIEW: PASS `%s`" % OLD, "1", commit_id=OLD)]},
        "a review that names this commit but was left on another": {"comments": [], "reviews": [review(passed, "1", commit_id=OLD)]},
        "a review left here that names another commit": {"comments": [], "reviews": [review("FRESH-EYES REVIEW: PASS `%s`" % OLD, "1")]},
        "a dismissed review": {"comments": [], "reviews": [review(passed, "1", state="DISMISSED")]}, "a review not sent yet": {"comments": [], "reviews": [review(passed, "1", state="PENDING", submitted_at=None)]},
        "a review that asks for changes": {"comments": [], "reviews": [review(passed, "1", state="CHANGES_REQUESTED")]},
        "a stranger's review": {"comments": [], "reviews": [review(passed, "1", user={"login": "someone"}, author_association="NONE")]},
        "the builder's own review": {"comments": [], "reviews": [review(passed + "\n_Generated by [Claude Code](https://claude.ai/code)_", "1")]},
        "an unsigned review": {"comments": [], "reviews": [{**review(passed, "1"), "body": passed}]},
        "a passed comment, then a partial review": {"reviews": [review("FRESH-EYES REVIEW: PARTIAL `%s`" % SHA, "2026-12-22T18:00:00Z")]},
        "a pass, then a review that fails it in other words": {"reviews": [review("**FAIL** — independent cross-review at `%s`" % SHA, "2026-12-22T18:00:00Z")]},
        "a passed review, then a refusing comment": {"comments": [note("FRESH-EYES REVIEW: CHANGES REQUESTED `%s`" % SHA, "2026-12-22T18:00:00Z")], "reviews": [review(passed, "2026-12-22T17:00:00Z")]},
        **{"a review that isn't plainly a pass: " + text[:60]: {"comments": [], "reviews": [review(text, "1")]} for text in unclear},
        **{"a comment that isn't plainly a pass: " + text[:60]: {"comments": [note(text, "1")]} for text in unclear},
        **{"a pass, then a review that takes it back: " + text[:60]: {"reviews": [review(text, "2026-12-22T18:00:00Z")]} for text in unclear[:6]},
        **{"a pass, then a comment that takes it back: " + text[:60]: {"comments": good["comments"] + [note(text, "2026-12-22T18:00:00Z")]} for text in unclear[:6]},
        **{"a review with a small-letter refusal: " + text.replace(SHA, "SHA"): {"comments": [], "reviews": [review(text, "1")]} for text in lower},
        **{"a comment with a small-letter refusal: " + text.replace(SHA, "SHA"): {"comments": [note(text, "1")]} for text in lower},
        **{"a pass, then a review with a small-letter refusal: " + text.replace(SHA, "SHA"): {"reviews": [review(text, "2026-12-22T18:00:00Z")]} for text in lower},
        **{"a pass, then a comment with a small-letter refusal: " + text.replace(SHA, "SHA"): {"comments": good["comments"] + [note(text, "2026-12-22T18:00:00Z")]} for text in lower},
        "a pass that talks about a failed case": {"comments": [note(passed + ". The failed case is fixed.", "1")]},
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
        "an unsigned pass": {"comments": [{**note(passed, "1"), "body": passed}]},
        "a wait timer only": {"environment_rules": [{"type": "wait_timer"}]}, "an older build": {"live_code": 61}, "the same build": {"live_code": 60}, "an unreadable page": {"live_code": None}}
    stranger = {"comments": good["comments"] + [note("FRESH-EYES REVIEW: CHANGES REQUESTED `%s`" % SHA, "2026-12-22T18:00:00Z", user={"login": "someone"}, author_association="NONE")]}
    check(gate.refusals({**good, **stranger}) == [], "a stranger's comment can hold up a passed build")
    allowed = {
        "a pass that is a review": {"comments": [], "reviews": [review(passed, "1")]},
        "a pass in bold, with a scope": {"comments": [], "reviews": [review("**FRESH-EYES RE-REVIEW: PASS** — scoped source re-review at `%s`. The earlier finding is fixed." % SHA, "1")]},
        "a pass that comes after one was taken back": {"reviews": [review(unclear[0], "2026-12-22T16:30:00Z")]},
        "an approving review": {"comments": [], "reviews": [review(passed, "1", state="APPROVED")]},
        "a pass that comes after a failing review": {"reviews": [review("**FAIL** `%s`" % SHA, "2026-12-22T16:30:00Z")]},
        "a stranger's refusing review": {"reviews": [review("FRESH-EYES REVIEW: FAIL `%s`" % SHA, "2026-12-22T18:00:00Z", user={"login": "someone"}, author_association="NONE")]},
        "a build whose merge into main added nothing": {"main_in": False, "main_same": True}}
    for what, change in allowed.items():
        check(gate.refusals({**good, **change}) == [], "%s was refused: %s" % (what, gate.refusals({**good, **change})))
    # What the gate asks GitHub: main, and both kinds of verdict. Never PR #27.
    asked = []
    def pretend(path, missing=None):
        asked.append(path)
        if path == "pulls/32": return {"head": {"sha": SHA}, "labels": [{"name": "codex-reviewed"}]}
        if path.startswith("pulls/32/reviews"): return [review(passed, "1")] if path.endswith("page=1") else []
        if path.startswith("issues/32/comments"): return []
        if path == "branches/main": return {"commit": {"sha": "c" * 40, "commit": {"tree": {"sha": "t1"}}}}
        if path.startswith("compare/"): return {"status": "ahead"}
        if path.startswith("commits/"): return {"sha": SHA, "commit": {"tree": {"sha": "t2"}}}
        if path.startswith("environments/"): return {"protection_rules": good["environment_rules"], "can_admins_bypass": False}
        if path.endswith("/approvals"): return [yes]
        if path == "releases/tags/play": return missing
        raise KeyError(path)
    import json, tempfile
    with tempfile.NamedTemporaryFile("w", suffix=".json") as event:
        json.dump({"created": True, "forced": False, "deleted": False}, event); event.flush()
        kept, real = dict(os.environ), gate.get
        os.environ.update(GITHUB_EVENT_PATH=event.name, GITHUB_REF="refs/tags/slop-wars-play-1", GITHUB_SHA=SHA, GITHUB_EVENT_NAME="push", GITHUB_REF_TYPE="tag", GITHUB_RUN_ID="1", GITHUB_RUN_NUMBER="60")
        gate.get = pretend
        try:
            no = gate.refusals(gate.facts())
        except Exception as e:
            no = ["%s: %s" % (type(e).__name__, e)]
        gate.get = real
        os.environ.clear(); os.environ.update(kept)
    check(no == [], "a build passed by a review was refused from GitHub's own answers: %s" % no)
    check(not [a for a in asked if "/27" in a], "the gate still asks about PR #27")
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
