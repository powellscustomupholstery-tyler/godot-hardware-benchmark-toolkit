# Godot Hardware Benchmark Toolkit

Early preview (v0.2): a lightweight, offline benchmark project for Godot 4.8 developers who want to understand 3D instancing tradeoffs on modest hardware.

## What it tests

Six deterministic workloads compare separate MeshInstance3D nodes and MultiMesh using the same camera, geometry, material and light. Each pair uses 100, 400 or 900 boxes in the Compatibility renderer. Results include average FPS, frame interval percentiles (P50/P95/P99), worst frame, deadline percentages for 30/60 FPS and mean draw calls. The report is written locally as JSON. No telemetry, network calls, account or paid service is required.

## Run

Import project.godot in Godot 4.8 and press F5, or run:

```
godot --path .
```

The window requests 1280×720, VSync disabled and an uncapped frame rate. The complete run is approximately 78 seconds and ends automatically. Esc cancels without saving a result. The terminal prints the JSON report location. Open the Godot project's user data folder to retrieve it.

For fair comparisons run at least three times, close unrelated demanding applications, and keep power, graphics drivers, resolution and thermal conditions consistent. Only compare results from matched conditions. Requested resolution and VSync settings are not a guarantee of the desktop compositor's actual behavior. The measured frame interval includes scheduling and CPU/GPU pipeline costs; it is not isolated GPU execution time.

## Compare reports offline

Python 3 is optional for comparing two reports.

```
python compare_reports.py baseline.json repeated.json
```

The comparator rejects smoke reports, mismatched metadata, invalid metrics and missing/duplicate cases. It outputs JSON containing changes in FPS, P95/P99 and deadline percentages for each workload. It cannot verify external conditions. No report is uploaded automatically; review metadata before sharing.

## Test and development status

```
godot --headless --path . --script test_stats.gd
godot --headless --path . -- --smoke
python -m unittest discover -s . -p 'test_*.py'
```

Headless smoke is explicitly labeled and is not graphics performance evidence. Automated calculation and comparator tests passed in Godot 4.8 and Python, and the six-case headless smoke path completed. Real-GPU validation remains pending. This is a synthetic benchmark, not a predictor of any game's FPS; it does not model animation, physics, complex materials or streaming. No adoption figures or real GPU results are claimed.

## Related projects

This is an independent community project, not an official Godot product. Godot's official engine-regression suite is at https://github.com/godotengine/godot-benchmarks and https://benchmarks.godotengine.org/. Our narrower scope is developer-facing comparison of instancing strategy and repeatability.

## Contributions

Feedback is welcome: report the engine version, renderer, GPU and reproduction steps. Share only information you are comfortable making public. See CONTRIBUTING.md.
