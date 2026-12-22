extends Node
## Frame times of the design budget: a machine of 20 000 parts with 60 000 bags on it, seen in
## two ways. Prints the numbers and saves a picture of each view in out/bench/.
##
## Run: tools\bench.cmd [blocks]    (155 blocks are 60 000 bags; needs a window)

const OUT_DIR: String = "res://out/bench"
const WARMUP_FRAMES: int = 120
const MEASURED_FRAMES: int = 600
const BUDGET_MS: float = 8.0
const PIXELS: float = 2560.0 * 1440.0
## Distance of the camera for a working view and for the widest one.
const VIEWS: Dictionary[String, float] = {"working": 55.0, "whole": 520.0}

## Blocks of the stress machine, from --bench=N.
var argument: String = "155"

var _view: AirportView


func _ready() -> void:
	get_tree().current_scene.queue_free()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run()


func _run() -> void:
	var airport: Airport = Airport.open(GameConfig.AIRPORTS[0], 1)
	airport.size = airport.sim.begin_stress(argument.to_int())
	airport.map["parcels"] = [{"area": [0, 0, airport.size.x, airport.size.y], "cost": 0}]
	airport.refresh_look()
	var scene: PackedScene = load("res://src/game/view/airport_view.tscn")
	_view = scene.instantiate()
	add_child(_view)
	_view.set_up(airport)
	# As many pixels as the budget asks for, whatever fits on this screen.
	var pixels: Vector2 = get_window().size
	get_viewport().scaling_3d_scale = sqrt(PIXELS / (pixels.x * pixels.y))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var size: Vector2i = get_window().size
	print(
		(
			"%d bags, window %dx%d, %s"
			% [airport.sim.bag_count(), size.x, size.y, RenderingServer.get_video_adapter_name()]
		)
	)
	var is_ok: bool = true
	for view: String in VIEWS:
		is_ok = await _measure(view) and is_ok
	get_tree().quit(0 if is_ok else 1)


## Returns whether 99 of 100 frames of this view keep the budget.
func _measure(view: String) -> bool:
	_view.rig.look_at_cell(Vector2(_view.airport.size) * 0.5, VIEWS[view], 34.0)
	_view.rig.cut()
	for frame: int in WARMUP_FRAMES:
		_view.advance(1.0 / 60.0)
		await get_tree().process_frame
	var viewport: RID = get_viewport().get_viewport_rid()
	var frames: PackedFloat32Array = PackedFloat32Array()
	var scripts: float = 0.0
	# The frames in which the rules went on and all bags moved on.
	var stepping: PackedFloat32Array = PackedFloat32Array()
	var counted: Array[int] = [0]
	var on_step: Callable = func(_motions: PackedInt32Array) -> void: counted[0] += 1
	_view.stepped.connect(on_step)
	var gpu: PackedFloat32Array = PackedFloat32Array()
	var drawing: float = 0.0
	var before: int = Time.get_ticks_usec()
	for frame: int in MEASURED_FRAMES:
		var start: int = Time.get_ticks_usec()
		var steps: int = counted[0]
		_view.advance(float(start - before) / 1e6)
		var script: float = float(Time.get_ticks_usec() - start) / 1000.0
		scripts += script
		if counted[0] > steps:
			stepping.append(script)
		await get_tree().process_frame
		frames.append(float(Time.get_ticks_usec() - start) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		drawing += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		before = start
	_view.stepped.disconnect(on_step)
	var total: float = 0.0
	for time: float in frames:
		total += time
	frames.sort()
	var average: float = _per_frame(total)
	print("%-8s %6d bags on screen" % [view, _view.shown_bags()])
	var slow: float = frames[_at(0.99)]
	stepping.sort()
	print("  frame %.2f ms average, %.2f median, %.2f p99" % [average, frames[_at(0.5)], slow])
	print("  script %.2f, drawing %.2f" % [_per_frame(scripts), _per_frame(drawing)])
	print(
		(
			"  script in the %d frames with a step: %.2f median, %.2f p99"
			% [
				stepping.size(),
				stepping[stepping.size() / 2],
				stepping[int(stepping.size() * 0.99)]
			]
		)
	)
	# Other programs on the graphics card make frames longer, never shorter.
	gpu.sort()
	print(
		(
			"  gpu %.2f median, %.2f undisturbed, %.2f p99"
			% [gpu[_at(0.5)], gpu[_at(0.1)], gpu[_at(0.99)]]
		)
	)
	var kind: Viewport.RenderInfoType = Viewport.RENDER_INFO_TYPE_VISIBLE
	var triangles: int = get_viewport().get_render_info(
		kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
	)
	var calls: int = get_viewport().get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("  %d triangles in %d draw calls" % [triangles, calls])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT_DIR, view])
	return slow <= BUDGET_MS


func _per_frame(total: float) -> float:
	return total / MEASURED_FRAMES


func _at(share: float) -> int:
	return int(MEASURED_FRAMES * share)
