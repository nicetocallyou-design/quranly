#!/usr/bin/env bash
# Verifies every reciter/bitrate the app offers, at the first and last verse of the Quran.
set -uo pipefail
fail=0
for spec in ar.alafasy:128:64 ar.abdulbasitmurattal:192:64 ar.husary:128:64 ar.abdurrahmaansudais:192:64 ar.minshawi:128:128; do
  IFS=: read -r id hi lo <<<"$spec"
  for br in $hi $lo; do for n in 1 262 6236; do
    u="https://cdn.islamic.network/quran/audio/$br/$id/$n.mp3"
    r=$(curl -sS -o /dev/null -w '%{http_code} %{content_type} %{size_download}' --retry 2 "$u")
    echo "$r $u"
    [[ $r == 200\ audio/* ]] || fail=1
  done; done
done
exit $fail
