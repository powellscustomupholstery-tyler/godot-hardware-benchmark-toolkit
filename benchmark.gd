extends Node3D

const Stats = preload("res://stats.gd")
const COUNTS := [100, 400, 900]
const WARMUP_SECONDS := 3.0
const SAMPLE_SECONDS := 10.0

var cases: Array[Dictionary] = []
var results: Array[Dictionary] = []
var samples: Array[float] = []
var scene_root: Node3D
var label: Label
var camera: Camera3D
var case_index := 0
var phase := "warmup"
var phase_start := 0
var previous_tick := 0
var smoke := false
var draw_samples: Array[float] = []

func _ready() -> void:
	smoke = "--smoke" in OS.get_cmdline_user_args()
	var headless := DisplayServer.get_name() == "headless"
	if headless and not smoke:
		push_error("Headless runs do not measure graphical performance. Use -- --smoke only for validation.")
		get_tree().quit(2)
		return
	Engine.max_fps = 0
	# A constant camera and matching geometry/material allow an apples-to-apples
	# comparison of separate MeshInstance3D nodes and MultiMesh instances.
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 42.0
	camera.position = Vector3(0, 40, 35)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-50, -25, 0)
	light.shadow_enabled = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.09, 0.12, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.72, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	label = Label.new()
	overlay.add_child(label)
	label.position = Vector2(18, 12)
	label.add_theme_font_size_override("font_size", 18)
	for count in COUNTS:
		cases.append({"mode": "separate_meshes", "instances": count})
		cases.append({"mode": "multimesh", "instances": count})
	begin_case()

func begin_case() -> void:
	if is_instance_valid(scene_root):
		remove_child(scene_root)
		scene_root.queue_free()
	scene_root = Node3D.new()
	add_child(scene_root)
	var spec := cases[case_index]
	var count: int = spec.instances
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.29, 0.56, 0.69)
	box.material = material
	var side := ceili(sqrt(float(count)))
	if spec.mode == "separate_meshes":
		for i in range(count):
			var instance := MeshInstance3D.new()
			instance.mesh = box
			instance.position = grid_position(i, side)
			scene_root.add_child(instance)
	else:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = box
		batch.instance_count = count
		for i in range(count):
			batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, grid_position(i, side)))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		scene_root.add_child(instance)
	samples.clear()
	draw_samples.clear()
	phase = "warmup"
	phase_start = Time.get_ticks_usec()
	previous_tick = phase_start
	update_label()

func grid_position(i: int, side: int) -> Vector3:
	var center := (side - 1) / 2.0
	return Vector3((i % side - center) * 1.15, 0, (floori(float(i) / side) - center) * 1.15)

func update_label() -> void:
	var spec := cases[case_index]
	label.text = "Godot Hardware Benchmark Toolkit | %d/%d\n%s • %d boxes • %s\nEsc: stop (no result saved)" % [
		case_index + 1, cases.size(), spec.mode, spec.instances, phase
	]

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit(3)
		return
	var now := Time.get_ticks_usec()
	var elapsed := (now - phase_start) / 1000000.0
	if phase == "warmup":
		if elapsed >= (0.10 if smoke else WARMUP_SECONDS):
			phase = "measurement"
			phase_start = now
			previous_tick = now
			update_label()
		return
	var interval := (now - previous_tick) / 1000.0
	previous_tick = now
	if interval > 0.0:
		samples.append(interval)
		draw_samples.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if elapsed < (0.20 if smoke else SAMPLE_SECONDS):
		return
	var summary := Stats.summarize(samples)
	if summary.is_empty():
		push_error("No valid samples")
		get_tree().quit(4)
		return
	var spec := cases[case_index].duplicate()
	spec["metrics"] = summary
	spec["mean_draw_calls"] = average(draw_samples)
	spec["measurement_seconds"] = elapsed
	results.append(spec)
	case_index += 1
	if case_index < cases.size():
		begin_case()
	else:
		finish()

func average(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / maxf(1.0, values.size())

func finish() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var report := {
		"schema": 1,
		"tool_version": "0.2.0-preview",
		"engine": Engine.get_version_info().string,
		"os": OS.get_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"viewport": [viewport_size.x, viewport_size.y],
		"smoke_only": smoke,
		"timestamp_utc": Time.get_datetime_string_from_system(true),
		"case_order": "ascending_count_separate_then_multimesh",
		"warmup_seconds": 0.10 if smoke else WARMUP_SECONDS,
		"target_measurement_seconds": 0.20 if smoke else SAMPLE_SECONDS,
		"cases": results
	}
	var path := "user://benchmark-smoke.json" if smoke else "user://benchmark-%d.json" % Time.get_unix_time_from_system()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write benchmark report: " + path)
		get_tree().quit(5)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("Report: ", ProjectSettings.globalize_path(path), " | cases: ", results.size(), " | smoke only: ", smoke)
	get_tree().quit()
