#!/bin/sh
# Highway-Planer aus dem Client auf einer nachgebauten geraden Autobahn testen (ohne Roblox).
set -e
cd "$(dirname "$0")"
tmp=$(mktemp)
cat highway_stubs.luau > "$tmp"
sed -n '/^local planer = /,/^-- =* REGELUNG/p' ../AutopilotClient.lua | sed '$d' >> "$tmp"
cat highway_test.luau >> "$tmp"
${LUAU:-luau} "$tmp"
rm -f "$tmp"
