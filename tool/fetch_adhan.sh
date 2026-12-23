#!/usr/bin/env bash
# Masjid al-Haram adhan recordings, Internet Archive item "MakkahAzan" (uploader marked it Public Domain).
# Usage: tool/fetch_adhan.sh <output dir>. Audio is copied out of the video without re-encoding.
set -euo pipefail
out=$1; tmp=$(mktemp -d); mkdir -p "$out"
base=https://archive.org/download/MakkahAzan
command -v ffmpeg >/dev/null || { sudo apt-get update -qq && sudo apt-get install -qq -y ffmpeg >/dev/null; }
curl -fsSL --retry 4 -o "$tmp/day.mp4" "$base/12thNov09IshaAzanBySheikhAliAhmedMullah_512kb.mp4"
curl -fsSL --retry 4 -o "$tmp/fajr.mp4" "$base/13thNov09FajrAzan_512kb.mp4"
ffmpeg -loglevel error -y -i "$tmp/day.mp4" -vn -c:a aac -b:a 128k "$out/adhan_full.m4a"
ffmpeg -loglevel error -y -i "$tmp/fajr.mp4" -vn -c:a aac -b:a 128k "$out/adhan_fajr.m4a"
rm -rf "$tmp"
