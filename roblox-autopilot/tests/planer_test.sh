#!/bin/sh
# Nimmt die Planer-Funktionen direkt aus dem Client (keine Kopie, die veralten kann) und testet sie.
set -e
cd "$(dirname "$0")"
tmp=$(mktemp)
sed -n '/^local function herm(/,/^local function plane(/p' ../AutopilotClient.lua | sed '$d' > "$tmp"
cat planer_test.luau >> "$tmp"
${LUAU:-luau} "$tmp"
rm -f "$tmp"
