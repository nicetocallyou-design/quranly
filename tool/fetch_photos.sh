#!/usr/bin/env bash
# Mosque photos for the prayer card, from Wikimedia Commons.
# Authors and licences are credited in the app and in docs/DATA_SOURCES.md.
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
get makassar.jpg 'Masjid_Al-Markaz_Al-Islami_Makassar.jpg'
get jakarta.jpg 'Masjid_Istiqlal_Jakarta.jpg'
get surabaya.jpg 'Masjid_Nasional_Al-Akbar_Surabaya-26.jpg'
get medan.jpg 'Masjid_Raya_Al_Mashun_Medan.jpg'
get aceh.jpg 'Meuseujid_Raya_Baiturrahman%2C_Aceh.jpg'
