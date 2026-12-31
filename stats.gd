extends RefCounted

# Values are elapsed wall-clock frame intervals in milliseconds.
static func summarize(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {}
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for x in sorted:
		if x <= 0.0 or not is_finite(x):
			return {}
		total += x
	var mean: float = total / sorted.size()
	return {
		"frames": sorted.size(),
		"mean_ms": mean,
		"average_fps": 1000.0 / mean,
		"p50_ms": percentile(sorted, 0.50),
		"p95_ms": percentile(sorted, 0.95),
		"p99_ms": percentile(sorted, 0.99),
		"worst_ms": sorted[-1],
		"within_16_67ms_pct": percentage_within(sorted, 1000.0 / 60.0),
		"within_33_33ms_pct": percentage_within(sorted, 1000.0 / 30.0)
	}

static func percentile(sorted: Array[float], p: float) -> float:
	var rank := clampi(ceili(p * sorted.size()) - 1, 0, sorted.size() - 1)
	return sorted[rank]

static func percentage_within(sorted: Array[float], threshold: float) -> float:
	var count := 0
	for x in sorted:
		if x <= threshold:
			count += 1
	return 100.0 * count / sorted.size()
