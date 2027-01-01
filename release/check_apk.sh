#!/usr/bin/env bash
# What a self-updating APK has to carry, read out of the finished file: its build number (the game's own and Android's, the same), the two permissions the
# updater needs and no others, that it is a release build, the provider that lets Android's installer read the download, and the licenses.
#   release/check_apk.sh <apk> <build number> [aapt or aapt2]
set -euo pipefail
apk="$1" code="$2" tool="${3:-$(command -v aapt2 || command -v aapt)}"
bad() { echo "APK CHECK FAIL: $1"; exit 1; }
[ "$(unzip -p "$apk" assets/build_code.txt 2>/dev/null | tr -d '[:space:]')" = "$code" ] || bad "it doesn't carry build number $code"
inside=$("$tool" dump badging "$apk" 2>/dev/null | grep -oE "versionCode='[0-9]+'" | head -1 | tr -dc 0-9)
[ "$inside" = "$code" ] || bad "Android would call it build ${inside:-nothing}, the game calls itself $code"
[ -n "$(unzip -p "$apk" assets/licenses.txt 2>/dev/null | head -c 100)" ] || bad "no licenses in it"
asks=$("$tool" dump permissions "$apk" 2>/dev/null | grep -oE "uses-permission: name='[^']+'" | cut -d"'" -f2 | sort | tr '\n' ' ')
[ "$asks" = "android.permission.INTERNET android.permission.REQUEST_INSTALL_PACKAGES " ] || bad "it asks for: ${asks:-nothing}"
if [[ "$(basename "$tool")" == aapt2 ]]; then tree=$("$tool" dump xmltree --file AndroidManifest.xml "$apk" 2>/dev/null); else tree=$("$tool" dump xmltree "$apk" AndroidManifest.xml 2>/dev/null); fi
[ -n "$tree" ] || bad "its manifest can't be read"
! grep -qi 'debuggable.*=true\|debuggable.*0xffffffff' <<< "$tree" || bad "it is debuggable"
grep -q 'androidx.core.content.FileProvider' <<< "$tree" || bad "the installer couldn't read the download"
echo "APK CHECK PASS: build $code"
