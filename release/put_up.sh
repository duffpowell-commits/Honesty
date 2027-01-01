#!/usr/bin/env bash
# Puts one build on the public download page (the "play" release), where the game looks for updates.
#   release/put_up.sh <build number> <folder holding total-foxup-<build>.apk, version.json and page.md>
# What the page already advertises is never touched: a build that is up stays as it is, so starting its run again changes
# nothing, or stops if the page isn't whole. Tried by release/put_up_tests.py against a pretend GitHub.
set -euo pipefail
code="$1" out="$2" tag=play title="Total Foxup: test build" pre=total-foxup file="total-foxup-$1.apk"
here=$(mktemp -d); trap 'rm -rf "$here"' EXIT
sum() { sha256sum "$1" | cut -d' ' -f1; }
stop() { echo "::error::$1"; exit 1; }
# The page's files, a line each: name, state, checksum. Empty with no page yet. Any other trouble stops here.
page() {
  if ! gh api "repos/$GITHUB_REPOSITORY/releases/tags/$tag" --jq '.assets[] | "\(.name) \(.state) \(.digest // "sha256:?")"' > "$here/page" 2> "$here/err"; then
    grep -q "HTTP 404" "$here/err" || { cat "$here/err" >&2; return 1; }
    return 4
  fi
}
whole() { grep -qx "$1 uploaded sha256:$2" "$here/page"; }

live=0
page && there=0 || there=$?
[ "$there" = 0 ] || [ "$there" = 4 ] || stop "can't read the page, so nothing was changed"
if [ "$there" = 0 ] && grep -q "^version.json uploaded " "$here/page"; then
  gh release download "$tag" -p version.json -O "$here/live.json" || stop "can't read the page's version.json, so nothing was changed"
  live=$(jq -e .code "$here/live.json") || stop "the page's version.json has no build number, so nothing was changed"
  if [ "$code" = "$live" ]; then
    whole "$(jq -r .apk "$here/live.json")" "$(jq -r .sha256 "$here/live.json")" || stop "build $code is on the page but its APK isn't whole. Nothing was changed: a new build puts it right"
    echo "build $code is already up and whole: nothing to do"; exit 0
  fi
elif [ "$there" = 0 ]; then       # no version.json: an upload that broke off, so go by the files
  live=$(sed -nE "s/^$pre-([0-9]+)\.apk .*/\1/p" "$here/page" | sort -n | tail -1); live=${live:-0}
fi
[ "$code" -ge "$live" ] || stop "build $code is older than build $live on the page"

[ "$there" = 0 ] || gh release create "$tag" --prerelease --target "$GITHUB_SHA" --title "$title" --notes "Uploading."
before=$(cut -d' ' -f1 "$here/page" 2>/dev/null || true)
gh release upload "$tag" "$out/$file" --clobber       # nothing points at this name yet
for again in 1 2 3; do          # GitHub may take a moment to say what it got
  page || stop "can't read the page after the upload"
  whole "$file" "$(sum "$out/$file")" && break
  sleep "${WAIT:-5}"
done
whole "$file" "$(sum "$out/$file")" || stop "$file didn't arrive whole, so version.json still names build $live"
gh release upload "$tag" "$out/version.json" --clobber   # last: from here on phones are told about this build
gh release edit "$tag" --prerelease --title "$title" --notes-file "$out/page.md"
# Older APKs go. The one before this stays, for a phone that was just told about it.
for old in $before; do
  case "$old" in "$file"|"$pre-$live.apk") ;; "$pre"-*.apk) gh release delete-asset "$tag" "$old" --yes ;; esac
done
cat "$out/version.json"
