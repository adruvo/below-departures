extends Node
## Takes one picture of an airport that the solver bot built, for judging the look.
## Run: godot --path . --resolution 1920x1080 -- --shot=C:/shots/a.png \
##   airport=puddleton day=4 seconds=120 cell=22,12 distance=45 yaw=34
## Without a distance it is the first look of a player. works=all or works=id,id shows landmarks
## that nobody bought, bot=off a day on which nobody builds, livery=1 the first colours of the
## house, tool=on the floor while somebody builds. save=FILE starts from a career written with
## keep=FILE, in the night before `day`.
## frames=600 measures that many frames before the picture, with pixels=3686400 as many of them as a
## 2560x1440 screen has, whatever fits on this one.
## mask=FILE takes a second picture of the same moment in which every bag is plain magenta, or
## red while it is unread, held or late, to measure how bright they are (tools/bag_light.py).

const SEED: int = 7
const STEPS_A_FRAME: int = 40
## Seconds in the airport that the picture sees before it is taken.
const LEAD: float = 40.0
const SETTLE_FRAMES: int = 40
## Milliseconds for a frame at 120 pictures a second, a little less. Every one above it is named.
const BUDGET: float = 8.0

## Where the picture goes, from --shot=FILE.
var argument: String = ""

var _options: Dictionary[String, String] = {
	"airport": "puddleton",
	"day": "1",
	"bot": "on",
	"seconds": "60",
	"cell": "",
	"distance": "",
	"yaw": "34",
	"overlay": "",
	"stress": "",
	"look": "",
	"floor": "0",
	"signs": "on",
	"quality": "2",
	"shadows": "",
	"smoothing": "",
	"share": "",
	"fine": "",
	"joy": "",
	"works": "",
	"livery": "0",
	"frames": "",
	"pixels": "",
	"language": "en",
	"tool": "off",
	"save": "",
	"keep": "",
	"mask": "",
}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		_options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	TranslationServer.set_locale(_options["language"])
	get_tree().current_scene.queue_free()
	_run()


func _run() -> void:
	var saved: String = _options["save"]
	if not saved.is_empty():
		saved = FileAccess.get_file_as_string(saved)
	var airport: Airport = Airport.open(_options["airport"], SEED, saved)
	if _options["stress"].is_empty():
		_play_until_day(airport)
	else:
		airport.size = SolverBot.begin_stress(airport.sim, _options["stress"].to_int())
		airport.map["parcels"] = [{"area": [0, 0, airport.size.x, airport.size.y], "cost": 0}]
		airport.refresh_look()
	if not _options["look"].is_empty():
		airport.id = _options["look"]
	_set_picture()
	var scene: PackedScene = load("res://src/game/view/airport_view.tscn")
	var view: AirportView = scene.instantiate()
	add_child(view)
	view.set_up(airport)
	view.show_floor(_options["floor"].to_int())
	_show_works(view)
	view.paint_house(_options["livery"].to_int())
	view.signs.is_wanted = _options["signs"] != "off"
	view.ground.show_grid(_options["tool"] == "on")
	view.step_aside(_options["tool"] == "on")
	_aim(view)
	var end: float = _end_of(airport)
	while airport.is_day() and airport.now() < end - LEAD:
		airport.run(STEPS_A_FRAME)
	# The picture plays the last part, so that planes and people are where they belong.
	view.pace.level = Pace.SPEEDS.size() - 1
	while airport.is_day() and airport.now() < end:
		view.advance(1.0 / Pace.BEATS)
	view.pace.level = 0
	view.joy.clear()
	for frame: int in SETTLE_FRAMES:
		view.advance(1.0 / 60.0)
		await get_tree().process_frame
	if not _options["overlay"].is_empty():
		view.overlay.show_mode(_options["overlay"].to_int() as FlowOverlay.Mode)
	for frame: int in SETTLE_FRAMES:
		view.advance(1.0 / 60.0)
		await get_tree().process_frame
	await _celebrate(view)
	if not _options["frames"].is_empty():
		await _measure(view, _options["frames"].to_int())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(argument)
	if not _options["mask"].is_empty():
		await _take_mask(_options["mask"])
	print(
		(
			"%s: %d bags on screen, %d below, second %d, from %d fields away"
			% [
				argument,
				view.shown_bags(),
				airport.sim.bag_count(),
				int(airport.now()),
				int(view.rig.current_distance())
			]
		)
	)
	get_tree().quit()


## One of the levels, and then single details.
func _set_picture() -> void:
	Settings.set_quality(_options["quality"].to_int() as PictureData.Quality)
	Settings.set_picture(
		func(picture: PictureData) -> void:
			if not _options["shadows"].is_empty():
				picture.shadows = _options["shadows"].to_int() as PictureData.Shadows
			if not _options["smoothing"].is_empty():
				picture.smoothing = _options["smoothing"].to_int() as PictureData.Smoothing
			if not _options["share"].is_empty():
				picture.scale = _options["share"].to_float()
			if not _options["fine"].is_empty():
				picture.fine_light = _options["fine"] == "1"
	)


## The shader of the bags with one line more: whatever it painted becomes magenta.
func _take_mask(file: String) -> void:
	var include: ShaderInclude = load("res://src/game/view/shaders/bag.gdshaderinc")
	var plain: Shader = Shader.new()
	plain.code = (
		"shader_type spatial;\nrender_mode ambient_light_disabled, shadows_disabled, fog_disabled;\n"
		+ include.code.replace('#include "', '#include "res://src/game/view/shaders/').replace(
			"	SPECULAR = s.specular;",
			(
				"	SPECULAR = 0.0;\n	ALBEDO = vec3(0.0);\n	EMISSION = vec3(1.0, 0.0, "
				+ "float((flags & READ) != 0 && (flags & (SUSPICIOUS | LATE)) == 0));"
			)
		)
	)
	for floors: int in [1, 2]:
		Materials.bag(floors).shader = plain
	# No glow, no curves: only a bag is magenta.
	get_viewport().get_camera_3d().environment = Environment.new()
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


func _show_works(view: AirportView) -> void:
	var known: Array = AirportLook.of(view.airport.id).works()
	var wanted: PackedStringArray = _options["works"].split(",", false)
	for id: String in known:
		if wanted.has(id) or _options["works"] == "all":
			view.works.show_work(id, false)


## Times of the graphics card, the script and the whole frame. The tenth percentile is what other
## programs did not disturb.
func _measure(view: AirportView, count: int) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var viewport: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	if not _options["pixels"].is_empty():
		var window: Vector2 = get_window().size
		get_viewport().scaling_3d_scale = sqrt(_options["pixels"].to_float() / window.x / window.y)
	var gpu: PackedFloat32Array = PackedFloat32Array()
	var script: PackedFloat32Array = PackedFloat32Array()
	var whole: PackedFloat32Array = PackedFloat32Array()
	var drawing: float = 0.0
	# What happened in the airport during each frame.
	var news: Dictionary[int, PackedStringArray] = {}
	var current: Array[int] = [0]
	view.airport.happened.connect(
		func(event: Dictionary) -> void:
			var seen: PackedStringArray = news.get_or_add(current[0], PackedStringArray())
			seen.append(str(event["type"]))
			news[current[0]] = seen
	)
	for frame: int in count + SETTLE_FRAMES:
		current[0] = frame - SETTLE_FRAMES
		var start: int = Time.get_ticks_usec()
		view.advance(1.0 / 60.0)
		var advanced: int = Time.get_ticks_usec()
		await get_tree().process_frame
		if frame >= SETTLE_FRAMES:
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			script.append((advanced - start) / 1000.0)
			whole.append((Time.get_ticks_usec() - start) / 1000.0)
			drawing += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			drawing += RenderingServer.get_frame_setup_time_cpu()
	for frame: int in count:
		if whole[frame] > BUDGET:
			var parts: Array[float] = [whole[frame], script[frame], gpu[frame]]
			var seen: PackedStringArray = news.get(frame, PackedStringArray())
			print(
				(
					"frame %d: %.2f ms, script %.2f, gpu %.2f, %s"
					% ([frame] + parts + [", ".join(seen)])
				)
			)
	for times: PackedFloat32Array in [gpu, script, whole]:
		times.sort()
	print(
		(
			"script %.2f ms median, %.2f at 99 of 100; frame %.2f ms undisturbed, %.2f median, %.2f"
			% [
				script[int(count * 0.5)],
				script[int(count * 0.99)],
				whole[int(count * 0.1)],
				whole[int(count * 0.5)],
				whole[int(count * 0.99)]
			]
		)
	)
	var kind: Viewport.RenderInfoType = Viewport.RENDER_INFO_TYPE_VISIBLE
	print(
		(
			"gpu %.2f ms undisturbed, %.2f median, %d triangles in %d draw calls"
			% [
				gpu[int(count * 0.1)],
				gpu[int(count * 0.5)],
				get_viewport().get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				get_viewport().get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			]
		)
	)
	print(
		(
			"drawing on the processor %.2f ms on average, %d MB on the graphics card"
			% [
				drawing / count,
				(
					RenderingServer.get_rendering_info(
						RenderingServer.RENDERING_INFO_VIDEO_MEM_USED
					)
					>> 20
				)
			]
		)
	)


## "joy=1.5" is a second and a half after the airport reached its goal.
func _celebrate(view: AirportView) -> void:
	if _options["joy"].is_empty():
		return
	view.joy.show_goal()
	for frame: int in int(_options["joy"].to_float() * 60.0):
		view.advance(1.0 / 60.0)
		await get_tree().process_frame


func _play_until_day(airport: Airport) -> void:
	for day: int in range(Fields.whole(airport.sim.books(), "day") - 1, _options["day"].to_int()):
		if _options["bot"] == "on":
			BotPlayer.prepare(airport)
		if not _options["keep"].is_empty() and day == _options["day"].to_int() - 1:
			var file: FileAccess = FileAccess.open(_options["keep"], FileAccess.WRITE)
			file.store_string(airport.sim.save_text())
			file.close()
		var problem: String = airport.order({"do": "open_day"})
		assert(problem.is_empty(), problem)
		while day < _options["day"].to_int() - 1 and airport.is_day():
			airport.run(STEPS_A_FRAME)


## "seconds=trouble+8" is eight seconds after the trouble of the day began.
func _end_of(airport: Airport) -> float:
	var parts: PackedStringArray = _options["seconds"].split("trouble")
	if parts.size() == 1:
		return parts[0].to_float()
	var trouble: Dictionary = airport.sim.incidents()[0]
	print(trouble, airport.sim.failing())
	var effect: Dictionary = Fields.list(trouble, "effects")[0]
	var begins: float = Fields.number(effect, "at" if effect.has("at") else "from")
	return begins / Airport.TICKS_PER_SECOND + parts[1].to_float()


func _aim(view: AirportView) -> void:
	if _options["distance"].is_empty():
		view.look_at_machine()
		view.rig.cut()
		return
	var cell: Vector2 = Vector2(view.airport.size) * 0.5
	if not _options["cell"].is_empty():
		var parts: PackedStringArray = _options["cell"].split(",")
		cell = Vector2(parts[0].to_float(), parts[1].to_float())
	view.rig.look_at_cell(cell, _options["distance"].to_float(), _options["yaw"].to_float())
	view.rig.cut()
