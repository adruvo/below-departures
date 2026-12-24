extends "res://tools/playtest.gd"
## What the takes of tools/film.gd need: a kept night in the real game, a camera that glides, a
## pointer that films show, marks for the cuts and stills for the screenshots.

const OUT: String = "res://out/film"
const SAVE_PATH: String = "user://film_save.json"
const SETTINGS_PATH: String = "user://film_settings.cfg"
const SEED: int = 7
const TICKS_A_FRAME: int = 40
## Seconds in the airport that the picture sees before a scene, so that planes and people stand
## where they belong.
const LEAD: float = 40.0
## Until sounds and signs of that time are over.
const SETTLE_SECONDS: float = 1.2
## How fast the pointer moves, in pixels of the canvas a second, and how long it rests.
const HAND_SPEED: float = 1500.0
const HAND_REST: float = 0.12
const ARROW: PackedVector2Array = [
	Vector2(0, 0),
	Vector2(0, 32),
	Vector2(8, 25),
	Vector2(14, 38),
	Vector2(20, 35),
	Vector2(14, 23),
	Vector2(24, 23)
]

## Folder with the nights that the example `career` of the prover keeps, from saves=FOLDER.
var saves: String = ""
var game: Game

var _marks: Dictionary[String, int] = {}
var _pointer: Polygon2D = Polygon2D.new()
var _hand_at: Vector2 = Vector2(960.0, 700.0)


func _set_the_stage() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	Settings.use_path(SETTINGS_PATH)
	Settings.reset_to_defaults()
	Settings.set_language("en")
	Settings.set_quality(SettingsData.Quality.HIGH)
	Save.use_path(SAVE_PATH)
	# The trailer has the music laid under it, and one piece cannot be cut into another.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	var above: CanvasLayer = CanvasLayer.new()
	above.layer = 120
	add_child(above)
	_pointer.polygon = ARROW
	_pointer.color = Color.WHITE
	_pointer.visible = false
	above.add_child(_pointer)
	var edge: Line2D = Line2D.new()
	edge.points = ARROW
	edge.closed = true
	edge.width = 2.5
	edge.default_color = Color(0.08, 0.09, 0.12)
	_pointer.add_child(edge)


## Opens a kept night, "meridian_16" is the one before day 16. Whoever plays there knows all tips.
func _open(night: String) -> void:
	var last: Node = get_tree().current_scene
	Save.data = SaveMigrations.defaults()
	var id: String = night.left(night.rfind("_"))
	for airport: String in Catalog.airports():
		for tip: String in Catalog.tips(airport):
			SaveProfile.mark_hint(Save.data, tip)
	SaveProfile.mark_hint(Save.data, TipHome.FIRST_WORDS + id)
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	var kept: String = FileAccess.get_file_as_string("%s/%s.json" % [saves, night])
	var airport: Airport = Airport.open(id, SEED, kept)
	if kept.is_empty() or airport == null:
		_fail("no night %s in %s" % [night, saves])
		return
	Career.keep(airport)
	SceneRouter.go_to_game()
	await _driver.until(
		func() -> bool: return _game() != null and get_tree().current_scene != last, LOADING_SECONDS
	)
	game = _game()
	await _driver.wait(1.5)


## Opens the airport and lets it run to this second of the day.
func _play_to(second: float) -> void:
	var airport: Airport = game.airport
	var master: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(master, true)
	if not airport.is_day():
		await _open_airport(game)
	while airport.is_day() and airport.now() < second - LEAD:
		airport.run(TICKS_A_FRAME)
	game.view.pace.level = Pace.SPEEDS.size() - 1
	while airport.is_day() and airport.now() < second:
		game.view.advance(1.0 / Pace.BEATS)
	game.view.pace.level = 0
	await _driver.wait(SETTLE_SECONDS)
	AudioServer.set_bus_mute(master, false)
	await _driver.wait(0.1)


## `from` and `to` are cell x, cell y, distance and yaw. Starts and ends softly, unless `is_even`.
func _glide(from: Vector4, to: Vector4, seconds: float, is_even: bool = false) -> void:
	var gone: float = 0.0
	while gone < seconds:
		var share: float = gone / seconds
		_look(_between(from, to, share if is_even else smoothstep(0.0, 1.0, share)))
		await get_tree().process_frame
		gone += _driver.passed()
	_look(to)


func _look(view: Vector4) -> void:
	game.view.rig.look_at_cell(Vector2(view.x, view.y), view.z, view.w)
	game.view.rig.cut()


## The distance changes by the same factor every second, as the eye expects it.
static func _between(from: Vector4, to: Vector4, share: float) -> Vector4:
	var view: Vector4 = from.lerp(to, share)
	view.z = from.z * pow(to.z / from.z, share)
	# Close up the camera stays over its thing until there is room to look around.
	if not is_equal_approx(from.z, to.z):
		var way: float = (view.z - from.z) / (to.z - from.z)
		view.x = lerpf(from.x, to.x, way)
		view.y = lerpf(from.y, to.y, way)
	return view


## Without panels the picture belongs to the machine.
func _show_panels(are_shown: bool) -> void:
	game.hud().visible = are_shown


## Moves the pointer the way a hand does.
func _hand_to(at: Vector2) -> void:
	_pointer.visible = true
	var from: Vector2 = _hand_at
	var seconds: float = maxf(from.distance_to(at) / HAND_SPEED, 0.12)
	var gone: float = 0.0
	while gone < seconds:
		gone += _driver.passed()
		_hand_at = from.lerp(at, smoothstep(0.0, 1.0, minf(gone / seconds, 1.0)))
		_pointer.position = _hand_at
		await _driver.move(_hand_at)


func _hand_click(at: Vector2) -> void:
	await _hand_to(at)
	await _driver.wait(HAND_REST)
	await _driver.click(at)
	await _driver.wait(HAND_REST)


func _hand_press(control: Control) -> void:
	await _hand_click(control.get_global_rect().get_center())


## Draws a belt from field to field.
func _hand_drag(from: Vector2i, to: Vector2i) -> void:
	await _hand_to(_screen(game, from))
	await _driver.wait(HAND_REST)
	await _driver.button(true)
	await _hand_to(_screen(game, to))
	await _driver.button(false)
	await _driver.wait(HAND_REST)


func _hide_hand() -> void:
	_pointer.visible = false


## Remembers the frame at which something happens.
func _mark(what: String) -> void:
	_marks[what] = Engine.get_process_frames()
	print("FILM %s %d" % [what, _marks[what]])


## Keeps the picture as it is on the screen.
## A picture for the store, as soon as no letter of the departures board turns.
func _still(what: String) -> void:
	await _driver.until(_is_board_quiet, 4.0)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(ProjectSettings.globalize_path("%s/still_%s.png" % [OUT, what]))


func _is_board_quiet() -> bool:
	var letters: Array[Node] = game.hud().find_children("*", "FlapLabel", true, false)
	return not letters.any(func(label: Node) -> bool: return label.is_processing())


func _write_marks(take: String) -> void:
	var file: FileAccess = FileAccess.open("%s/%s.json" % [OUT, take], FileAccess.WRITE)
	file.store_string(JSON.stringify(_marks, "\t", false))
