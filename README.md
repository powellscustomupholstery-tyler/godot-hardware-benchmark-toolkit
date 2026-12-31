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

Headless smoke is explicitly labeled and is not graphics performance evidence. Automated calculation and comparator tests passed in Godot 4.8 and Python, and the six-case headless smoke path completed. Three rendered hardware runs also passed on Intel UHD Graphics (see the validation below). This is a synthetic benchmark, not a predictor of any game's FPS; it does not model animation, physics, complex materials or streaming. No community adoption figures are claimed.

## Related projects

This is an independent community project, not an official Godot product. Godot's official engine-regression suite is at https://github.com/godotengine/godot-benchmarks and https://benchmarks.godotengine.org/. Our narrower scope is developer-facing comparison of instancing strategy and repeatability.

## Contributions

Feedback is welcome: report the engine version, renderer, GPU and reproduction steps. Share only information you are comfortable making public. See CONTRIBUTING.md.

## Initial real-hardware validation (2026-12-31)

Three complete runs (18 cases) were captured on one Windows machine using Intel(R) UHD Graphics, Godot 4.8 stable, Compatibility, a reported 1280×720 viewport and a requested uncapped frame rate. Each measurement lasted approximately 10 seconds. All raw reports were checked for matching metadata, positive frame counts, interval-duration consistency and correct percentile ordering. The offline comparison utility accepted run 1 versus runs 2 and 3.

| Boxes | Separate draw calls | MultiMesh draw calls | Separate P95 frame interval (ms), range | MultiMesh P95 frame interval (ms), range |
|---:|---:|---:|---:|---:|
| 100 | 101 | 2 | 1.12–1.27 | 0.91–0.97 |
| 400 | 401 | 2 | 1.42–1.62 | 1.00–1.11 |
| 900 | 901 | 2 | 2.12–2.34 | 1.07–1.38 |

Draw calls are the reported per-frame mean and include the overlay. The fixed camera and shared material/box transforms are specified identically in both cases. These are synthetic elapsed process-frame intervals, not monitor refresh or isolated GPU execution times. One hardware configuration is not enough to establish broader performance conclusions. The order was fixed (separate before batched), so thermal/driver/compositor effects are possible. Additional independent hardware reports and screenshot-based visual checks are welcome.
