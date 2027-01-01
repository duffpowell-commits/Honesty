#!/usr/bin/env bash
# Puts one build on the public download page (the "play" release), where the game looks for updates.
#   release/put_up.sh <build number> <folder holding total-foxup-<build>.apk, version.json and page.md>
#
# Each build is two files that never change once they are both up: its APK, then total-foxup-<build>.json, which says the APK
# arrived whole. version.json, the one the phones read, is only ever a copy of the newest of those. So whatever breaks off,
# and however often a run is started again, the files themselves say which builds are finished, and none of those is ever
# written to. Tried by release/put_up_tests.py against a pretend GitHub.
set -euo pipefail
code="$1" out="$2" tag=play title="Total Foxup: test build" pre=total-foxup
here=$(mktemp -d); trap 'rm -rf "$here"' EXIT
stop() { echo "::error::$1"; exit 1; }
# The page's files, a line each: name, state, checksum. 4 with no page yet; any other trouble is 1.
page() {
  if ! gh api "repos/$GITHUB_REPOSITORY/releases/tags/$tag" --jq '.assets[] | "\(.name) \(.state) \(.digest // "sha256:?")"' > "$here/page" 2> "$here/err"; then
    grep -q "HTTP 404" "$here/err" && return 4
    cat "$here/err" >&2; return 1
  fi
}
has() { grep -q "^$1 " "$here/page"; }
whole() { grep -qx "$1 uploaded sha256:$2" "$here/page"; }
sum() { sha256sum "$1" | cut -d' ' -f1; }
numbers() { sed -nE "s/^$pre-([0-9]+)\.($1) .*/\1/p" "$here/page" | sort -nu; }
# Sends a file and makes sure GitHub has all of it.
send() {
  gh release upload "$tag" "$1" --clobber
  for again in 1 2 3; do          # it may take a moment to say what it got
    page || stop "can't read the page after sending ${1##*/}"
    whole "${1##*/}" "$(sum "$1")" && return 0
    sleep "${WAIT:-5}"
  done
  stop "${1##*/} didn't arrive whole"
}

there=0; page || there=$?
[ "$there" = 0 ] || [ "$there" = 4 ] || stop "can't read the page, so nothing was changed"
if [ "$there" = 4 ]; then
  gh release create "$tag" --prerelease --target "$GITHUB_SHA" --title "$title" --notes "Uploading."
  page || stop "can't read the new page"
fi
newest=$(numbers 'apk|json' | tail -1)         # finished or not: a number that was ever started is never gone back behind
[ "$code" -ge "${newest:-0}" ] || stop "build $code is older than build $newest on the page, so nothing was changed"
if [ -z "$newest" ] && has version.json; then stop "the page names a build and holds none: somebody has to look at it"; fi

finished=no
if has "$pre-$code.json"; then
  gh release download "$tag" -p "$pre-$code.json" -O "$here/done.json" || stop "can't read build $code's own file, so nothing was changed"
  # One that broke off halfway says nothing, and phones were never told: version.json only comes after a whole one.
  jq -e --arg a "$pre-$code.apk" --argjson c "$code" '.code == $c and .apk == $a and (.sha256 | length == 64)' "$here/done.json" > /dev/null 2>&1 && finished=yes
fi
if [ "$finished" = yes ]; then    # not one byte of this build is sent again
  whole "$pre-$code.apk" "$(jq -r .sha256 "$here/done.json")" || stop "build $code is on the page but its APK isn't whole, so nothing was changed. A new build gets past it"
else
  send "$out/$pre-$code.apk"
  cp "$out/version.json" "$here/$pre-$code.json"
  send "$here/$pre-$code.json"
  cp "$out/version.json" "$here/done.json"
fi
mkdir "$here/last" && cp "$here/done.json" "$here/last/version.json"
if whole version.json "$(sum "$here/last/version.json")"; then
  echo "build $code is already what phones are told about"
else
  send "$here/last/version.json"  # from here on phones are told about this build
fi
gh release edit "$tag" --prerelease --title "$title" --notes-file "$out/page.md"
# Only now do older builds go. The finished one before this stays, for a phone that was just told about it.
before=$(numbers json | grep -vx "$code" | tail -1 || true)
while read -r name _; do
  case "$name" in "$pre-$code".*|"$pre-${before:-none}".*) ;; "$pre"-*.apk|"$pre"-*.json) gh release delete-asset "$tag" "$name" --yes ;; esac
done < <(cat "$here/page")
cat "$here/done.json"
