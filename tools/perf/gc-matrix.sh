#!/usr/bin/env bash
# One test process per policy/profile pair. Run sequentially for comparable CPU.
set -euo pipefail
binary=$(realpath "${1:?Usage: gc-matrix.sh TEST_BINARY OUTPUT_DIR screen|paired|profiles}")
out=$(realpath -m "${2:?OUTPUT_DIR required}")
mode=${3:?mode required}
umask 077
mkdir -p "$out"
export GEKTUS_MEMORY_FIXTURES="$out/fixtures"
if [[ ! -f "$out/fixtures/geo/geosite.dat" ]]; then
  GEKTUS_MEMORY_MAKE_FIXTURES="$GEKTUS_MEMORY_FIXTURES" "$binary" \
    -test.run '^TestPerfMemoryFixtures$' -test.v > "$out/fixtures.log"
fi

run() {
  local policy=$1 profile=$2 file=$3
  shift 3
  local gc limit
  case "$policy" in
    baseline) gc=-1; limit=70 ;;
    A) gc=-1; limit=96 ;;
    B) gc=-1; limit=128 ;;
    C) gc=50; limit=70 ;;
    D) gc=50; limit=96 ;;
    E) gc=100; limit=96 ;;
    F) gc=100; limit=128 ;;
    *) return 2 ;;
  esac
  printf '%s %s %s\n' "$policy" "$profile" "$file"
  local args=(-test.run '^TestPerfMemoryPolicy$' -test.v -test.timeout=2m)
  if [[ "$mode" == profiles ]]; then args+=("-test.cpuprofile=${file%.log}.cpu.pprof"); fi
  env GEKTUS_MEMORY_GOGC="$gc" GEKTUS_MEMORY_LIMIT_MIB="$limit" \
    GEKTUS_MEMORY_PROFILE="$profile" GEKTUS_MEMORY_TRAFFIC=1 "$@" \
    "$binary" "${args[@]}" > "$file" 2>&1
}

case "$mode" in
  screen)
    for profile in small medium large mrs geo; do
      for policy in baseline A B C D E F; do
        run "$policy" "$profile" "$out/screen-${profile}-${policy}.log"
      done
    done
    ;;
  paired)
    for round in 1 2 3; do
      if (( round % 2 == 1 )); then order=(baseline A E B); else order=(B E A baseline); fi
      for profile in small mrs geo; do
        for policy in "${order[@]}"; do
          run "$policy" "$profile" "$out/paired-${profile}-${policy}-${round}.log" \
            GEKTUS_MEMORY_SNAPSHOTS=400 GEKTUS_MEMORY_CYCLES=10 GEKTUS_MEMORY_IDLE_SECONDS=3
        done
      done
    done
    ;;
  profiles)
    for policy in baseline A; do
      prefix="$out/pprof-geo-${policy}"
      run "$policy" geo "$prefix.log" GEKTUS_MEMORY_SNAPSHOTS=800 \
        GEKTUS_MEMORY_CYCLES=20 GEKTUS_MEMORY_PROFILE_PREFIX="$prefix" \
        GEKTUS_MEMORY_LEGACY_APPLY=1
    done
    ;;
  *) exit 2 ;;
esac
