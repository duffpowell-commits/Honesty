#!/usr/bin/env bash
# Writes project/build_stamp.txt from the commit being exported, so the build shows it in play
# (Menu > Settings: "Build <commit> <date>"). Run from project/ just before an export.
# Refuses on a working tree with changes: a stamp must name a commit that holds exactly this source.
set -eu
cd "$(dirname "$0")/.."
if [ -n "$(git status --porcelain --untracked-files=no -- .)" ]; then
	echo "STAMP FAIL: uncommitted changes under project/; commit first" >&2
	exit 1
fi
sha=$(git rev-parse HEAD)
printf '%s %s\n' "${sha:0:12}" "$(git show -s --format=%cd --date=format:%Y-%m-%d HEAD)" > build_stamp.txt
# CI passes its build number: only a build that has one looks for updates (updater.gd).
rm -f build_code.txt
if [ -n "${BUILD_CODE:-}" ]; then printf '%s\n' "$BUILD_CODE" > build_code.txt; fi
echo "STAMP $(cat build_stamp.txt) (full $sha)"
