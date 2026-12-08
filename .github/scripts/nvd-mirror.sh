#!/usr/bin/env bash
# Mirror the NVD 2.0 feeds vulnix asks for into a local directory.
# nvd.nist.gov throttles cloud ranges to a crawl in the middle of a transfer,
# so every file is fetched with resume and a speed floor until it is whole.
set -euo pipefail

dir=${1:-nvd}
base=https://nvd.nist.gov/feeds/json/cve/2.0
year=$(date -u +%Y)
mkdir -p "$dir"

fetch() {
  local name=$1 part="$dir/$1.part" final="$dir/$1" rc=1 attempt status
  local cond=()
  # Resume partial downloads without applying the cached file's timestamp.
  if [ -f "$final" ] && [ ! -s "$part" ]; then cond=(-z "$final"); fi
  for attempt in $(seq 1 30); do
    rc=0
    status=$(curl -fsS -o "$part" -C - -w '%{http_code}' --speed-limit 50000 --speed-time 30 --max-time 900 \
      "${cond[@]}" "$base/$name") || rc=$?
    case $rc in
      0) break ;;
      22)
        # Only a range error can mean the partial file is already complete.
        if [ "$status" = 416 ] && [ -s "$part" ]; then rc=0; break; fi
        rm -f "$part"
        return 22
        ;;
      *) echo "$name: attempt $attempt stopped with curl exit $rc, resuming"; sleep 5 ;;
    esac
  done
  if [ "$rc" -ne 0 ]; then
    echo "$name: giving up after 30 attempts"
    return 1
  fi
  if [ "$status" = 304 ] && [ -f "$final" ]; then
    rm -f "$part"
    echo "$name: unchanged"
    return 0
  fi
  case "$name" in
    *.gz) gzip -t "$part" ;;
    *.zip) unzip -tq "$part" ;;
    *) return 1 ;;
  esac || { rm -f "$part"; return 1; }
  mv "$part" "$final"
  echo "$name: fetched $(stat -c %s "$final") bytes"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  for name in $(seq $((year - 5)) "$year") modified; do
    fetch "nvdcve-2.0-$name.json.gz" || fetch "nvdcve-2.0-$name.json.zip"
  done
fi
