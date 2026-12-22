#!/usr/bin/env bash
# The finished APK opens sideways whatever the phone's auto-rotate setting is (Duff, Dec 22: "This should be
# widescreen", "It doesnt rotate"). Reads the main screen's orientation out of the APK itself, because the desktop
# checks open a window at any shape and never meet a phone's rotate lock.
#   tools/check_apk_orientation.sh <apk> [aapt or aapt2]
# 0 landscape, 6 sensorLandscape, 8 reverseLandscape and 11 userLandscape all ignore the lock. Only 6 and 11 can
# also turn to the other landscape side. 13 (fullUser, what builds up to 26c2d71 had) stays upright when locked.
set -euo pipefail
apk="$1" tool="${2:-$(command -v aapt2 || command -v aapt)}"
if [[ "$(basename "$tool")" == aapt2 ]]; then tree=$("$tool" dump xmltree --file AndroidManifest.xml "$apk"); else tree=$("$tool" dump xmltree "$apk" AndroidManifest.xml); fi
raw=$(grep -oE 'screenOrientation\(0x0101001e\)=(\(type 0x10\)0x[0-9a-f]+|[0-9]+)' <<< "$tree" | sed -E 's/.*(=|\))//' || true)
[ -n "$raw" ] || { echo "APK ORIENTATION FAIL: no screenOrientation in $apk"; exit 1; }
while read -r one; do
	n=$((one))
	case "$n" in
		6|11) echo "APK ORIENTATION PASS: $n, sideways with auto-rotate on or off" ;;
		*) echo "APK ORIENTATION FAIL: $n doesn't open sideways and turn both landscape ways"; exit 1 ;;
	esac
done <<< "$raw"
