#!/usr/bin/env bash
# Read-only snapshots. Use ANDROID_SERIAL to select a device.
set -euo pipefail
out=${1:?Usage: android-sample.sh OUTPUT_DIR [COUNT] [INTERVAL_SECONDS]}
count=${2:-1}
interval=${3:-30}
pkg=${GEKTUS_ANDROID_PACKAGE:-com.gektus.clashx.debug}
[[ "$pkg" =~ ^[a-zA-Z0-9_.]+$ && "$count" =~ ^[1-9][0-9]*$ && "$interval" =~ ^[1-9][0-9]*$ ]] || exit 2
umask 077
mkdir -p "$out"
adb get-state >/dev/null
adb shell 'getprop ro.product.model; getprop ro.build.version.release; getprop ro.build.version.sdk; getprop ro.product.cpu.abilist; grep "^MemTotal:" /proc/meminfo' > "$out/device.txt"

for ((i=1; i<=count; i++)); do
  dir="$out/$(date -u +%Y%m%dT%H%M%S)-$i"
  mkdir -p "$dir"
  date -u +%FT%TZ > "$dir/started-utc.txt"
  adb shell "cat /proc/uptime; getconf CLK_TCK" > "$dir/clock.txt" 2>&1 || true
  ps_data=$(adb shell ps -A -o PID,NAME | tr -d '\r')
  printf '%s\n' "$ps_data" | awk -v p="$pkg" '$2==p || index($2,p ":")==1' > "$dir/processes.txt"
  while read -r pid name; do
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    adb shell dumpsys meminfo "$pid" > "$dir/meminfo-$pid.txt" 2>&1 </dev/null || true
    adb shell "grep -E '^(VmRSS|RssAnon|RssFile|RssShmem|Threads):' /proc/$pid/status; cat /proc/$pid/stat; if test -r /proc/$pid/fd; then ls -1 /proc/$pid/fd | wc -l; fi" > "$dir/proc-$pid.txt" 2>&1 </dev/null || true
    # Same-UID fallback when adb shell lacks access. Inspect counts only.
    adb shell "run-as $pkg sh -c 'grep -E \"^(VmRSS|Threads):\" /proc/$pid/status; cat /proc/$pid/stat; if test -r /proc/$pid/fd; then ls -1 /proc/$pid/fd | wc -l; fi'" > "$dir/same-uid-proc-$pid.txt" 2>&1 </dev/null || true
  done < "$dir/processes.txt"
  adb shell dumpsys cpuinfo | awk -v p="$pkg" 'index($0,p) || /TOTAL|CPU usage from/' > "$dir/cpuinfo.txt"
  adb shell dumpsys power | awk '
    /Wakefulness=|Display Power:/ { print }
    /^[[:space:]]*Wake Locks: size=/ { inLocks=1; print; next }
    inLocks && /^[[:space:]]*$/ { inLocks=0 }
    inLocks && /GektusClashX:vpn-tunnel/ { print }
  ' > "$dir/power.txt"
  adb shell dumpsys battery | awk '/powered:|temperature:|level:|status:/' > "$dir/battery.txt"
  # Record lifecycle evidence without dumping Intent extras or profile data.
  adb shell dumpsys activity services "$pkg" | awk '/ServiceRecord\{|isForeground=|startRequested=|^\(nothing\)/' > "$dir/services.txt"
  if [[ ${GEKTUS_BATTERYSTATS:-0} == 1 ]]; then
    adb shell dumpsys batterystats "$pkg" | awk -v p="$pkg" 'index($0,p) || /Wake lock|GektusClashX:vpn-tunnel|Estimated power use/' > "$dir/batterystats.txt"
  fi
  if (( i < count )); then sleep "$interval"; fi
done
