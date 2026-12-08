#!/usr/bin/env bash
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source "$(dirname "${BASH_SOURCE[0]}")/nvd-mirror.sh" "$work"

# Mock only the network; use real archive validation and file promotion.
http=200
curl() {
  local output
  while (( $# )); do
    if [[ $1 == -o ]]; then output=$2; shift; fi
    shift
  done
  if [[ $http == 200 ]]; then printf '{}\n' | gzip > "$output"; fi
  printf '%s' "$http"
  [[ $http == 200 || $http == 304 ]] || return 22
}

fetch test.json.gz
gzip -t "$dir/test.json.gz"
cp "$dir/test.json.gz" "$work/expected"
http=304
fetch test.json.gz
cmp "$work/expected" "$dir/test.json.gz"

for http in 404 500 416; do
  printf 'truncated' > "$dir/test.json.gz.part"
  if fetch test.json.gz 2>/dev/null; then
    echo "Incorrectly accepted an incomplete download with HTTP $http" >&2
    exit 1
  fi
  [[ ! -e $dir/test.json.gz.part ]]
  cmp "$work/expected" "$dir/test.json.gz"
done

http=416
cp "$work/expected" "$dir/test.json.gz.part"
fetch test.json.gz
cmp "$work/expected" "$dir/test.json.gz"
echo 'NVD downloader checks passed'
