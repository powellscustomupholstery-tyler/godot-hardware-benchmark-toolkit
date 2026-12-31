"""Compare two Godot benchmark runs offline. No external dependencies."""
import argparse
import json
import math
from pathlib import Path

MATCH_FIELDS = ("schema", "tool_version", "engine", "os", "renderer", "adapter", "viewport",
                "case_order", "warmup_seconds", "target_measurement_seconds")
METRICS = ("average_fps", "p95_ms", "p99_ms", "within_16_67ms_pct", "within_33_33ms_pct")
EXPECTED = {(mode, count) for count in (100, 400, 900)
            for mode in ("separate_meshes", "multimesh")}

def indexed(report):
    if report.get("smoke_only") is not False:
        raise ValueError("Smoke-only or unlabeled reports are not valid performance evidence.")
    if set(MATCH_FIELDS) - report.keys():
        raise ValueError("Report missing required comparison metadata.")
    result = {}
    for case in report["cases"]:
        key = case["mode"], case["instances"]
        if key in result:
            raise ValueError("Duplicate case.")
        metrics = case["metrics"]
        for name in METRICS:
            value = metrics.get(name)
            if (isinstance(value, bool) or not isinstance(value, (int, float))
                    or not math.isfinite(value) or value < 0):
                raise ValueError(f"Invalid metric: {name}")
            if name.endswith("_pct") and value > 100:
                raise ValueError(f"Invalid percentage: {name}")
        if (not isinstance(metrics.get("frames"), int) or metrics["frames"] < 1
                or metrics["average_fps"] <= 0 or metrics["p95_ms"] <= 0 or metrics["p99_ms"] <= 0):
            raise ValueError("Invalid frame measurement.")
        if metrics["p99_ms"] < metrics["p95_ms"]:
            raise ValueError("Invalid percentile order.")
        result[key] = metrics
    if result.keys() != EXPECTED:
        raise ValueError("Missing or unexpected workload cases.")
    return result

def compare(baseline, candidate):
    a, b = indexed(baseline), indexed(candidate)
    mismatches = [name for name in MATCH_FIELDS if baseline[name] != candidate[name]]
    if mismatches:
        raise ValueError("Reports are not comparable: " + ", ".join(mismatches))
    changes = []
    for mode, count in sorted(a, key=lambda key: (key[1], key[0])):
        original, later = a[mode, count], b[mode, count]
        changes.append({
            "mode": mode,
            "instances": count,
            "baseline": {k: original[k] for k in METRICS},
            "candidate": {k: later[k] for k in METRICS},
            "fps_change_pct": 100 * (later["average_fps"] / original["average_fps"] - 1),
            "p95_change_ms": later["p95_ms"] - original["p95_ms"],
            "p99_change_ms": later["p99_ms"] - original["p99_ms"],
            "deadline_60_change_pp": later["within_16_67ms_pct"] - original["within_16_67ms_pct"],
            "deadline_30_change_pp": later["within_33_33ms_pct"] - original["within_33_33ms_pct"],
        })
    return {"comparison": "matched metadata; unverified external conditions", "cases": changes}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    args = parser.parse_args()
    try:
        baseline = json.loads(args.baseline.read_text(encoding="utf-8"))
        candidate = json.loads(args.candidate.read_text(encoding="utf-8"))
        print(json.dumps(compare(baseline, candidate), indent=2, allow_nan=False))
    except (ValueError, TypeError, KeyError, OSError, OverflowError) as exc:
        parser.exit(2, f"Cannot compare: {exc}\n")

if __name__ == "__main__":
    main()
