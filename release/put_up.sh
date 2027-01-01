#!/usr/bin/env bash
# Puts one build on the public download page (the "play" release), from the folder make_page.sh wrote.
#   release/put_up.sh <build number> <folder>
set -euo pipefail
code="$1" out="$2" title="Total Foxup: test build" file="total-foxup-$1.apk" live=0
if gh release view play > /dev/null 2>&1; then
  up=$(gh release view play --json assets --jq '.assets[].name')
  if grep -qx version.json <<< "$up"; then
    gh release download play -p version.json -O before.json --clobber
    live=$(jq -e .code before.json)
  fi
else
  up=""
  gh release create play --prerelease --target "$GITHUB_SHA" --title "$title" --notes "Uploading."
fi
gh release upload play "$out/$file" --clobber
# Last, so a phone never hears of a build before its APK is there.
gh release upload play "$out/version.json" --clobber
gh release edit play --prerelease --title "$title" --notes-file "$out/page.md"
# Older APKs go. The one before this stays, for a phone that was just told about it.
for old in $up; do
  case "$old" in "$file"|"total-foxup-$live.apk") ;; total-foxup-*.apk) gh release delete-asset play "$old" --yes ;; esac
done
cat "$out/version.json"
