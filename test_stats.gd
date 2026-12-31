extends SceneTree
const Stats = preload("res://stats.gd")

func _initialize() -> void:
	var samples: Array[float] = [10.0, 20.0, 30.0, 40.0]
	var summary := Stats.summarize(samples)
	assert(summary.frames == 4)
	assert(is_equal_approx(summary.mean_ms, 25.0))
	assert(is_equal_approx(summary.average_fps, 40.0))
	assert(is_equal_approx(summary.p50_ms, 20.0))
	assert(is_equal_approx(summary.p95_ms, 40.0))
	assert(is_equal_approx(summary.p99_ms, 40.0))
	assert(is_equal_approx(summary.within_16_67ms_pct, 25.0))
	assert(is_equal_approx(summary.within_33_33ms_pct, 75.0))
	var empty: Array[float] = []
	var invalid: Array[float] = [0.0, 10.0]
	assert(Stats.summarize(empty).is_empty())
	assert(Stats.summarize(invalid).is_empty())
	print("PASS: statistics, percentiles, thresholds, empty and invalid inputs")
	quit()
