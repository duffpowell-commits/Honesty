#!/usr/bin/env python3
"""The publish gate, one broken fact at a time, and the shape of the job around it. Last line: GATE TESTS PASS or FAIL."""
import os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
fails = []


def check(ok, what):
    if not ok:
        fails.append(what)
        print("FAIL  " + what)


# The job's shape: what GitHub itself enforces before gate.py runs.
flow = open(os.environ.get("GATE_WORKFLOW", os.path.join(here, "..", ".github", "workflows", "slop-wars-campaign.yml"))).read()
top, body = flow.split("\njobs:\n")
jobs = dict(re.findall(r"(?ms)^  ([a-z]+):\n(.*?)(?=^  [a-z]+:\n|\Z)", body))
job = jobs.get("publish", "")
when = re.search(r"(?m)^    if: (.*)$", job)
check(when and when.group(1) == "github.ref == 'refs/heads/main' && github.event_name != 'pull_request'", "publish can start for something other than main: if: %s" % (when and when.group(1)))
check(re.search(r"(?m)^    concurrency:\n      group: slop-wars-publish\n      cancel-in-progress: false$", job), "two publishes can run at once")
check(re.search(r"(?m)^    needs: \[checks, screens, android\]$", job), "publish doesn't need checks, screens and android")
gate_at = job.find("python3 release/gate.py")
check(0 < gate_at < job.find("release/put_up.sh") and "gh release" not in job[:gate_at], "something touches the release before the gate")
writers = [n for n, b in jobs.items() if re.search(r"contents: write|actions: write|write-all", b)]
check(writers == ["publish"] and not re.search(r"(?m)^  [a-z-]+: write", top), "jobs that can write: %s" % writers)
check(re.search(r"(?m)^  push:\n    branches: \[main\]$", top) and "tags:" not in top and "pull_request_target" not in flow, "the workflow starts on something other than main and pull requests")
check("cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}" in top, "a new merge stops main's build halfway onto the page")
check("--export-release Android" in flow and "--export-debug" not in flow, "the app on the page is a debug build")

# The words a player reads: the game's name is Total Foxup.
read = lambda *path: open(os.path.join(here, "..", *path)).read()
for where, text in (("the update screen", read("project", "updater.gd")), ("the page", read("release", "page.md")), ("the page's title", read("release", "put_up.sh"))):
    check(not re.search(r"slop wars", text, re.I), "%s still says the old name" % where)
    check("Total Foxup" in text, "%s doesn't say Total Foxup" % where)

# The rules.
sys.path.insert(0, here)
import gate
SHA, OLD = "a" * 40, "b" * 40
good = {"event": "push", "ref": "refs/heads/main", "sha": SHA, "main_is": "identical", "code": 60, "live_code": 59, "live_sha": OLD}
check(gate.refusals(good) == [], "a build that has everything was refused: %s" % gate.refusals(good))
allowed = {"a build of main started by hand": {"event": "workflow_dispatch"}, "a first page": {"live_code": 0, "live_sha": None},
           "a build overtaken by a merge": {"main_is": "ahead"}, "the same build after a broken upload": {"live_code": 60, "live_sha": SHA}}
for what, change in allowed.items():
    check(gate.refusals({**good, **change}) == [], "%s was refused: %s" % (what, gate.refusals({**good, **change})))
broken = {"a pull request": {"event": "pull_request", "ref": "refs/pull/50/merge"}, "a pull request that says it is main": {"event": "pull_request"},
          "another branch by hand": {"event": "workflow_dispatch", "ref": "refs/heads/try"}, "a tag": {"ref": "refs/tags/main"}, "a branch named after main": {"ref": "refs/heads/main-2"},
          "a commit that isn't on main": {"main_is": "diverged"}, "a commit main hasn't got yet": {"main_is": "behind"}, "no word on main": {"main_is": None},
          "an older build": {"live_code": 61}, "another commit with the same number": {"live_code": 60}, "an unreadable page": {"live_code": None, "live_sha": None}}
for what, change in broken.items():
    check(gate.refusals({**good, **change}) != [], "%s was let through" % what)


def gone():
    raise OSError("no answer")


up = {"assets": [{"name": "total-foxup-59.apk"}, {"name": "version.json"}]}
check(gate.live({}, gone) == (0, None) and gate.live({"assets": []}, gone) == (0, None), "a first page isn't build 0")
check(gate.live(up, lambda: {"code": 59, "commit": OLD}) == (59, OLD), "the build on the page is misread")
for what, answer in {"a page that doesn't answer": gone, "a page without a number": lambda: {"commit": OLD}, "a page that isn't one": lambda: []}.items():
    check(gate.live(up, answer) == (None, None), "%s counts as readable" % what)

# What the gate asks GitHub.
kept, real = dict(os.environ), (gate.get, gate.page)
os.environ.update(GITHUB_REF="refs/heads/main", GITHUB_SHA=SHA, GITHUB_EVENT_NAME="push", GITHUB_RUN_NUMBER="60")
answers = {"releases/tags/play": up, "compare/%s...main" % SHA: {"status": "ahead"}}
gate.get, gate.page = (lambda path, missing=None: answers[path]), (lambda: {"code": 59, "commit": OLD})
check(gate.refusals(gate.facts()) == [], "a good build was refused from GitHub's own answers")
gate.get, gate.page = real
os.environ.clear(); os.environ.update(kept)
print("%d broken facts tried" % len(broken))
print("GATE TESTS PASS" if not fails else "GATE TESTS FAIL (%d)" % len(fails))
sys.exit(1 if fails else 0)
