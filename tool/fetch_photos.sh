#!/usr/bin/env bash
# Mosque photos for the prayer card, from Wikimedia Commons, both CC BY-SA 4.0 (credited in the app and docs/DATA_SOURCES.md).
#   nabawi.jpg: "Al Masjid an Nabawi.jpg" by Aymanzaid2
#   aqsa.jpg:   "Jerusalem-2013-Temple Mount-Al-Aqsa Mosque (NE exposure).jpg" by Godot13
# Usage: tool/fetch_photos.sh <output dir>
set -euo pipefail
out=$1; mkdir -p "$out"
get() {
  curl -fsSL --retry 5 --retry-all-errors -A 'QURANLY-build/1.0 (https://github.com/nicetocallyou-design/quranly)' \
    -o "$out/$1" "https://commons.wikimedia.org/wiki/Special:FilePath/$2?width=1280"
  file "$out/$1" | grep -q 'JPEG image' || { echo "$1 is not a JPEG" >&2; exit 1; }
}
get nabawi.jpg 'Al_Masjid_an_Nabawi.jpg'
get aqsa.jpg 'Jerusalem-2013-Temple_Mount-Al-Aqsa_Mosque_%28NE_exposure%29.jpg'
