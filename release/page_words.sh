#!/usr/bin/env bash
# The download page's words for one build, from release/page.md.
#   release/page_words.sh <build number> <commit>
set -euo pipefail
sed -e "s/{apk}/total-foxup-$1.apk/g" -e "s/{code}/$1/g" -e "s/{sha}/${2:0:7}/g" "$(dirname "$0")/page.md"
