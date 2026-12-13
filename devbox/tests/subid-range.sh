#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/../scripts/subid-range.awk"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

printf 'node:x:1000:1000::/home/node:/bin/bash\n' >"$tmp/accounts"
: >"$tmp/subids"
[[ "$(awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts")" == 100000 ]]

printf 'node:100000:65536\nother:165536:65536\n' >"$tmp/subids"
[[ "$(awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts")" == existing ]]

printf '1000:100000:65536\n' >"$tmp/subids"
[[ "$(awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts")" == existing ]]

printf 'other:100000:65536\n' >"$tmp/subids"
printf 'other:x:250000:250000::/home/other:/bin/bash\n' >>"$tmp/accounts"
[[ "$(awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts")" == 165536 ]]

printf 'node:100000:65536\nother:150000:1000\n' >"$tmp/subids"
if awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts" >/dev/null 2>&1; then
  printf 'overlapping ranges unexpectedly accepted\n' >&2
  exit 1
fi

printf '1000:200000:65536\n' >"$tmp/subids"
if awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts" >/dev/null 2>&1; then
  printf 'range overlapping an account ID unexpectedly accepted\n' >&2
  exit 1
fi

printf 'other:4294967294:1\n' >"$tmp/subids"
[[ "$(awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts")" == 100000 ]]

printf 'other:100000:4294867295\n' >"$tmp/subids"
if awk -v node_id=1000 -f "$script" "$tmp/subids" "$tmp/accounts" >/dev/null 2>&1; then
  printf 'exhausted ID space unexpectedly accepted\n' >&2
  exit 1
fi

printf 'subordinate ID range tests passed\n'
