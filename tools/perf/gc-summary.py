#!/usr/bin/env python3
"""Summarize stage 4.5 Go diagnostic logs as tab-separated measurements."""
import json
import re
import statistics
import sys
from pathlib import Path

MIB = 1024 * 1024


def read_log(path):
    text = path.read_text()
    if not re.search(r"^PASS$", text, re.MULTILINE):
        raise ValueError(f"incomplete run: {path}")
    phases = {}
    for line in text.splitlines():
        if line.startswith("MEM "):
            record = json.loads(line[4:])
            phases[record["state"]] = record
    values = dict((key, int(value)) for key, value in re.findall(r"\b(\w+)=(\d+)\b", text))
    return phases, values


def measurements(phases, values):
    before, idle, settled = (phases[key] for key in ("pre-apply", "idle", "settled"))
    load_start, load_end = (phases[key] for key in ("load-start", "load-end"))
    traffic_start, traffic_end = (phases[key] for key in ("traffic-start", "traffic-end"))
    auto = "/gc/cycles/automatic:gc-cycles"
    forced = "/gc/cycles/forced:gc-cycles"
    gc = "/cpu/classes/gc/total:cpu-seconds"
    assist = "/cpu/classes/gc/mark/assist:cpu-seconds"
    limiter = "/gc/limiter/last-enabled:gc-cycle"
    observed_rss = max(phase["Rss_KiB"] for phase in phases.values()
                       if phase["elapsed_s"] <= settled["elapsed_s"])
    return {
        "apply_ms": values["apply_ns"] / 1e6,
        "snapshot_ms": values["snapshot_mean_ns"] / 1e6,
        "pipeline_cpu_s": settled["process_cpu_s"] - before["process_cpu_s"],
        "pipeline_auto": settled[auto] - before[auto],
        "pipeline_forced": settled[forced] - before[forced],
        "pipeline_gc_s": settled[gc] - before[gc],
        "pipeline_assist_s": settled[assist] - before[assist],
        "load_cpu_s": load_end["process_cpu_s"] - load_start["process_cpu_s"],
        "load_auto": load_end[auto] - load_start[auto],
        "load_alloc_mib": (load_end["alloc_B_total"] - load_start["alloc_B_total"]) / MIB,
        "idle_live_mib": idle["/gc/heap/live:bytes"] / MIB,
        "settled_live_mib": settled["/gc/heap/live:bytes"] / MIB,
        "settled_heap_alloc_mib": settled["heap_alloc_B"] / MIB,
        "settled_go_mib": settled["go_limited_B"] / MIB,
        "settled_rss_mib": settled["Rss_KiB"] / 1024,
        "settled_pss_mib": settled["Pss_KiB"] / 1024,
        "peak_rss_mib": max(settled["peak_rss_KiB"], observed_rss) / 1024,
        "limiter_last_cycle": settled[limiter],
        "traffic_ms": values["traffic_ns"] / 1e6,
        "traffic_cpu_s": traffic_end["process_cpu_s"] - traffic_start["process_cpu_s"],
        "traffic_auto": traffic_end[auto] - traffic_start[auto],
        "tcp_median_us": values["tcp_median_ns"] / 1000,
        "udp_median_us": values["udp_median_ns"] / 1000,
        "tcp_p95_us": values["tcp_p95_ns"] / 1000,
        "udp_p95_us": values["udp_p95_ns"] / 1000,
        "allocated_mib": (settled["alloc_B_total"] - before["alloc_B_total"]) / MIB,
    }


def format_value(values):
    if len(values) == 1:
        return f"{values[0]:.3f}"
    return f"{statistics.median(values):.3f} [{min(values):.3f}–{max(values):.3f}]"


def main():
    root = Path(sys.argv[1])
    mode = sys.argv[2]
    groups = {}
    for log in sorted(root.glob(f"{mode}-*.log")):
        tokens = log.stem.split("-")
        if len(tokens) < 3:
            continue
        _, profile, policy, *_ = tokens
        phases, values = read_log(log)
        groups.setdefault((profile, policy), []).append(measurements(phases, values))
    if not groups:
        raise ValueError("no measurement logs found")
    columns = next(iter(groups.values()))[0].keys()
    print("profile", "policy", "runs", *columns, sep="\t")
    for (profile, policy), rows in sorted(groups.items()):
        print(profile, policy, len(rows),
              *(format_value([row[column] for row in rows]) for column in columns), sep="\t")


if __name__ == "__main__":
    main()
