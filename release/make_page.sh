#!/usr/bin/env bash
# The public download page's three files, for one APK: total-foxup-<code>.apk, version.json (what the game reads,
# project/updater.gd) and page.md (the words, from release/page.md).
#   release/make_page.sh <apk> <build number> <commit> <out folder>
set -euo pipefail
apk="$1" code="$2" sha="$3" out="$4" here="$(cd "$(dirname "$0")" && pwd)"
[[ "$code" =~ ^[1-9][0-9]*$ && "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "PAGE FAIL: bad build number or commit" >&2; exit 1; }
if [ -f "$apk.sha256" ]; then [ "$(cut -d' ' -f1 "$apk.sha256")" = "$(sha256sum "$apk" | cut -d' ' -f1)" ] || { echo "PAGE FAIL: the APK isn't the one that was checked" >&2; exit 1; }; fi
mkdir -p "$out"
name="total-foxup-$code.apk"
cp "$apk" "$out/$name"
printf '{"code": %d, "apk": "%s", "sha256": "%s", "commit": "%s"}\n' "$code" "$name" "$(sha256sum "$apk" | cut -d' ' -f1)" "$sha" > "$out/version.json"
sed -e "s/{apk}/$name/g" -e "s/{code}/$code/g" -e "s/{sha}/${sha:0:7}/g" "$here/page.md" > "$out/page.md"
echo "PAGE $name $(stat -c %s "$out/$name") bytes"
