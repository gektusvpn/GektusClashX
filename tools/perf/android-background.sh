#!/usr/bin/env bash
# Read-only Android snapshots on an already prepared device.
set -euo pipefail
out=${1:?Usage: android-background.sh OUTPUT_DIR MINUTES [GAP_SECONDS]}
minutes=${2:?MINUTES required}
gap=${3:-30}
[[ "$minutes" =~ ^[1-9][0-9]*$ && "$gap" =~ ^[1-9][0-9]*$ ]] || exit 2

umask 077
mkdir -p "$out"
collector="$(dirname "$0")/android-sample.sh"
start=$SECONDS
deadline=$((start + minutes * 60))
next=$start
index=0
while :; do
  elapsed=$((SECONDS-start))
  sample="$out/$(printf '%03d' "$index")-${elapsed}s"
  "$collector" "$sample"
  (( SECONDS >= deadline )) && break
  index=$((index+1))
  next=$((next+gap))
  if (( next > deadline )); then next=$deadline; fi
  if (( next > SECONDS )); then sleep "$((next-SECONDS))"; fi
done
