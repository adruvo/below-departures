extends GdUnitTestSuite

## The new interface over a running airport: its pieces never lie on each other or leave the
## picture, the hall in the middle stays free, and a click beside a piece reaches the world. In all
## airports, in both languages and with words a good third longer, from 80 to 150 percent.

## The canvas at each size of the interface, and the share of it that may be covered on a day.
const CANVASES: Dictionary[Vector2i, float] = {
	Vector2i(2400, 1350): 0.09,
	Vector2i(1920, 1080): 0.12,
	Vector2i(1920, 1200): 0.12,
	Vector2i(1600, 900): 0.17,
	Vector2i(1280, 720): 0.20,
	Vector2i(1280, 800): 0.18
}
const NIGHTS: Dictionary[Vector2i, float] = {
	Vector2i(2400, 1350): 0.20,
	Vector2i(1920, 1080): 0.31,
	Vector2i(1920, 1200): 0.29,
	Vector2i(1600, 900): 0.40,
	Vector2i(1280, 720): 0.46,
	Vector2i(1280, 800): 0.46
}
const DIVERTER: Dictionary = {
	"kind": "diverter",
	"dir": "east",
	"mirror": false,
	"config": {"rule": {"by": "flight", "flights": [0]}}
}
const BESIDE: float = 4.0
## This much around the middle belongs to the hall, in each direction, and on a small canvas.
const MIDDLE: float = 0.6
const SMALL_MIDDLE: float = 0.5
## Words that are a third longer may cover this much more.
const LONGER: float = 0.01
const LANGUAGES: PackedStringArray = ["en", "sk", "longer"]
const EXPANSION: String = "internationalization/pseudolocalization/"

var _canvas: SubViewport
var _shell: Shell
var _airport: Airport
var _port: Port
var _tool: BuildTool
var _world: World
var _with_rule: Vector2i
var _is_longer: bool = false


## Stands for everything below the panels.
class World:
	extends Node
	var clicks: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			clicks += 1


func before() -> void:
	Settings.use_path(create_temp_dir("shell").path_join("settings.cfg"))


func after() -> void:
	_speak("en")


func _speak(language: String) -> void:
	_is_longer = language == "longer"
	Settings.set_language("en" if _is_longer else language)
	for setting: String in ["replace_with_accents", "double_vowels", "fake_bidi", "override"]:
		ProjectSettings.set_setting(EXPANSION + setting, false)
	ProjectSettings.set_setting(EXPANSION + "expansion_ratio", 0.38)
	ProjectSettings.set_setting(EXPANSION + "prefix", "")
	ProjectSettings.set_setting(EXPANSION + "suffix", "")
	TranslationServer.pseudolocalization_enabled = _is_longer
	TranslationServer.reload_pseudolocalization()


func _open(id: String, size: Vector2i) -> void:
	_canvas = auto_free(SubViewport.new())
	_canvas.size = size
	add_child(_canvas)
	_world = World.new()
	_canvas.add_child(_world)
	_airport = Airport.open(id, 1)
	_tool = BuildTool.new(_airport)
	_lay_a_diverter()
	_port = Port.new(_airport)
	_port.stage.floors = _airport.floors
	_shell = Shell.new()
	_shell.set_up(_port)
	ShellLink.set_up_panels(_shell, _tool)
	_canvas.add_child(_shell)
	_port.hand.part_wanted.connect(func(kind: String) -> void: _port.hand.hold(Hand.PART, kind))
	_port.hand.tool_wanted.connect(func(tool: StringName) -> void: _port.hand.hold(tool, ""))


## Everything there is to buy, more money than anybody will have, and trouble with many bags.
func _fill() -> void:
	var open: Array = Fields.list(_airport.map, "parts").duplicate()
	for group: Dictionary in Fields.list(_airport.map, "unlocks"):
		open.append_array(Fields.list(group, "parts"))
	_port.read.shop.offer(open)
	_port.read.changed.emit(AirportReader.SHOP)
	_port.read.till.money = 1234567
	_port.read.till.stamps = 88
	_port.read.changed.emit(AirportReader.TILL)


func _settle() -> void:
	for frame: int in 4:
		_shell.advance(0.0)
		await await_idle_frame()


func _name_of(panel: Control) -> String:
	var script: Script = panel.get_script()
	return "%s at %s" % [script.resource_path.get_file(), panel.get_global_rect()]


func _visible_panels() -> Array[Control]:
	return _shell.panels().filter(func(panel: Control) -> bool: return panel.is_visible_in_tree())


func _state(name: String) -> String:
	return "%s, %s, %s, %s" % [name, _airport.id, _canvas.size, TranslationServer.get_locale()]


func _check_places(state: String) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
	var panels: Array[Control] = _visible_panels()
	for index: int in panels.size():
		var place: Rect2 = panels[index].get_global_rect()
		(
			assert_bool(picture.encloses(place))
			. override_failure_message(
				"%s: %s leaves the picture" % [_state(state), _name_of(panels[index])]
			)
			. is_true()
		)
		for other: Control in panels.slice(index + 1):
			(
				assert_bool(place.intersects(other.get_global_rect()))
				. override_failure_message(
					"%s: %s lies on %s" % [_state(state), _name_of(panels[index]), _name_of(other)]
				)
				. is_false()
			)


func _clicks_through(at: Vector2) -> bool:
	var before: int = _world.clicks
	for is_pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = is_pressed
		_canvas.push_input(click, true)
	return _world.clicks > before


func _check_clicks(state: String) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
	var covered: Array[Rect2] = _shell.covered()
	for panel: Control in _visible_panels():
		var around: Rect2 = panel.get_global_rect().grow(BESIDE)
		for share: float in [0.0, 0.5, 1.0]:
			for at: Vector2 in [
				around.position + Vector2(around.size.x * share, 0.0),
				around.position + Vector2(around.size.x * share, around.size.y),
				around.position + Vector2(0.0, around.size.y * share),
				around.position + Vector2(around.size.x, around.size.y * share)
			]:
				var is_free: bool = picture.has_point(at)
				for other: Rect2 in covered:
					is_free = is_free and not other.has_point(at)
				if is_free:
					(
						assert_bool(_clicks_through(at))
						. override_failure_message(
							(
								"%s: a click at %s beside %s is lost"
								% [_state(state), at, _name_of(panel)]
							)
						)
						. is_true()
					)


## The share of the picture under panels, by counting points.
func _covered_share() -> float:
	var covered: Array[Rect2] = _shell.covered()
	var hits: int = 0
	var count: int = 0
	for x: int in range(2, _canvas.size.x, 8):
		for y: int in range(2, _canvas.size.y, 8):
			count += 1
			for place: Rect2 in covered:
				if place.has_point(Vector2(x, y)):
					hits += 1
					break
	return float(hits) / count


func _check_middle(state: String) -> void:
	var picture: Vector2 = Vector2(_canvas.size)
	var share: float = SMALL_MIDDLE if _shell.is_tight() else MIDDLE
	var middle: Rect2 = Rect2(picture * (1.0 - share) * 0.5, picture * share)
	for place: Rect2 in _shell.covered():
		(
			assert_bool(place.intersects(middle))
			. override_failure_message("%s: %s lies in the middle" % [_state(state), place])
			. is_false()
		)


func _check_share(state: String, most: Dictionary[Vector2i, float]) -> void:
	var share: float = _covered_share()
	(
		assert_float(share)
		. override_failure_message("%s: %.1f percent covered" % [_state(state), share * 100.0])
		. is_less(most[_canvas.size] + (LONGER if _is_longer else 0.0))
	)


func _choose_a_gate(flight: FlightNow) -> void:
	_shell.plan.line_of(flight.index).pressed.emit()
	await _settle()
	assert_bool(_shell.plan.chooser.visible).is_true()
	_check_places("night with the gates of a flight")
	_shell.plan.chooser.close()


## The label of a rule, of a machine at the left and of one at the right.
func _check_label(state: String) -> void:
	for share: float in [0.2, 0.8]:
		_port.stage.part_at = Vector2(_canvas.size) * Vector2(share, 0.5)
		_shell.part.show_part(_with_rule)
		assert_bool(_shell.part.visible).is_true()
		await _settle()
		_check_places(state)
		_check_clicks(state)
	_shell.part.show_part(Floors.NOWHERE)


## Lays a diverter anywhere it fits.
func _lay_a_diverter() -> void:
	for y: int in _airport.size.y:
		for x: int in _airport.size.x:
			var part: Dictionary = DIVERTER.duplicate(true)
			part["cell"] = [x, y]
			if _airport.order({"do": "edit", "place": [part]}).is_empty():
				_with_rule = Vector2i(x, y)
				return


func _go_through_a_day() -> void:
	_fill()
	await _settle()
	_check_places("night")
	_check_clicks("night")
	_check_share("night", NIGHTS)
	assert_bool(_shell.open_button().visible).is_true()
	for flight: FlightNow in _port.read.flights():
		if flight.fixed.is_empty():
			await _choose_a_gate(flight)
			break
	await _check_label("night with a rule open")
	_port.hand.hold(Hand.PART, "belt")
	_shell.blueprints.toggle()
	await _settle()
	_check_places("night with blueprints")
	_shell.blueprints.toggle()
	_port.hand.hold(Hand.NOTHING, "")
	_airport.order({"do": "open_day"})
	_airport.run(20 * 60)
	_shell.refresh()
	_fill()
	await _settle()
	_check_places("day")
	_check_clicks("day")
	_check_middle("day")
	_check_share("day", CANVASES)
	_port.stage.show_overlay(Stage.HEAT)
	_shell.hint.show_hint("HINT_RULE")
	await _check_label("day with a rule open")
	_port.stage.show_overlay(&"")
	_shell.hint.hide_hint()
	var tile: ToolTile = _shell.case.tile_of(&"belts")
	for press: int in 2:
		tile.pressed.emit()
	await _settle()
	assert_bool(_shell.case.drawer.visible).is_true()
	_check_places("day with a drawer")


func _try_airport(id: String) -> void:
	for language: String in LANGUAGES:
		_speak(language)
		for size: Vector2i in CANVASES:
			_open(id, size)
			await _go_through_a_day()
			_canvas.free()
	_speak("en")


func test_the_pieces_leave_each_other_and_the_hall_alone() -> void:
	for id: String in GameConfig.AIRPORTS:
		await _try_airport(id)


func test_the_whole_board_and_its_lines() -> void:
	for size: Vector2i in CANVASES:
		_open("meridian", size)
		_fill()
		_airport.order({"do": "open_day"})
		_shell.refresh()
		await _settle()
		_shell.toggle_board()
		await _settle()
		var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
		assert_bool(picture.encloses(_shell.table.get_global_rect())).is_true()
		_check_places("whole board")
		var case: Rect2 = _shell.case.get_global_rect()
		assert_bool(_shell.table.get_global_rect().intersects(case)).is_false()
		for flight: FlightNow in _port.read.flights():
			var line: FlightLine = _shell.table.line_of(flight.index)
			assert_object(line).is_not_null()
			assert_bool(flight.to.length() <= FlightLine.TO_CELLS).is_true()
		_shell.toggle_board()
		assert_bool(_shell.table.visible).is_false()
		await _settle()
		assert_bool(_shell.note.visible).is_equal(_port.read.worries.worst != null)
		_canvas.free()
