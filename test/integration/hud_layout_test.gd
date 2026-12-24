extends GdUnitTestSuite

## The panels over a running airport: they never lie on each other or leave the picture, no price is
## cut, and a click right beside a panel reaches the world below. In all eight airports, in both
## languages, on a full screen and on a small one.

## 1920x1080, what a window of 1280x800 has after scaling, and both with the largest interface.
const CANVASES: Array[Vector2i] = [
	Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1280, 720), Vector2i(1280, 800)
]
## So far from a panel a click is meant for the world.
const BESIDE: float = 4.0
## More money, stamps and hours than anybody will have.
const FULL_PURSE: int = 1234567
const DIVERTER: Dictionary = {
	"kind": "diverter",
	"cell": [6, 6],
	"dir": "east",
	"mirror": false,
	"config": {"rule": {"by": "flight", "flights": [0]}}
}

var _canvas: SubViewport
var _hud: Hud
var _airport: Airport
var _tool: BuildTool
var _overlay: FlowOverlay
var _world: World


## Stands for everything below the panels.
class World:
	extends Node
	var clicks: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			clicks += 1


func before() -> void:
	Settings.use_path(create_temp_dir("hud").path_join("settings.cfg"))


func after() -> void:
	Settings.set_language("en")


func _open(id: String, size: Vector2i) -> void:
	_canvas = auto_free(SubViewport.new())
	_canvas.size = size
	add_child(_canvas)
	_world = World.new()
	_canvas.add_child(_world)
	_airport = Airport.open(id, 1)
	_tool = BuildTool.new(_airport)
	_overlay = FlowOverlay.new()
	_canvas.add_child(_overlay)
	_overlay.set_up(_airport)
	_hud = Hud.new()
	_canvas.add_child(_hud)
	_hud.set_up(_airport, _tool)
	UiLink.set_up_panels(_hud, _airport, _tool, _overlay)
	_refresh()


## Everything as wide as it can get.
func _refresh() -> void:
	_hud.refresh()
	var open: Array = Fields.list(_airport.map, "parts").duplicate()
	for group: Dictionary in Fields.list(_airport.map, "unlocks"):
		open.append_array(Fields.list(group, "parts"))
	_hud.bar.list_parts(open)
	var books: Dictionary = _airport.sim.books()
	books["money"] = FULL_PURSE
	books["stamps"] = 88
	_hud.purse.show_books(books, 15)
	_hud.clock.show_time(_airport, Pace.new(), 188)


func _settle() -> void:
	for frame: int in 3:
		await await_idle_frame()


func _visible_panels() -> Array[Control]:
	return _hud.panels().filter(func(panel: Control) -> bool: return panel.is_visible_in_tree())


func _name_of(panel: Control) -> String:
	return "%s at %s in %s" % [panel.get_script(), panel.get_global_rect(), _airport.id]


func _check_places(state: String) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
	var panels: Array[Control] = _visible_panels()
	for index: int in panels.size():
		var place: Rect2 = panels[index].get_global_rect()
		var is_inside: bool = picture.encloses(place)
		(
			assert_bool(is_inside)
			. override_failure_message(
				"%s: %s leaves the picture" % [state, _name_of(panels[index])]
			)
			. is_true()
		)
		for other: Control in panels.slice(index + 1):
			var meets: bool = place.intersects(other.get_global_rect())
			(
				assert_bool(meets)
				. override_failure_message(
					"%s: %s lies on %s" % [state, _name_of(panels[index]), _name_of(other)]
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


## Points around a panel, at its corners and in the middle of its sides.
func _points_beside(place: Rect2) -> PackedVector2Array:
	var around: Rect2 = place.grow(BESIDE)
	var points: PackedVector2Array = PackedVector2Array()
	for share: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		points.append(around.position + Vector2(around.size.x * share, 0.0))
		points.append(around.position + Vector2(around.size.x * share, around.size.y))
		points.append(around.position + Vector2(0.0, around.size.y * share))
		points.append(around.position + Vector2(around.size.x, around.size.y * share))
	return points


func _check_clicks(state: String) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
	var covered: Array[Rect2] = _hud.covered()
	for panel: Control in _visible_panels():
		for at: Vector2 in _points_beside(panel.get_global_rect()):
			var is_free: bool = picture.has_point(at)
			for other: Rect2 in covered:
				is_free = is_free and not other.has_point(at)
			if is_free:
				(
					assert_bool(_clicks_through(at))
					. override_failure_message(
						"%s: a click at %s beside %s is lost" % [state, at, _name_of(panel)]
					)
					. is_true()
				)
		if panel.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		(
			assert_bool(_clicks_through(panel.global_position + Vector2(3.0, 3.0)))
			. override_failure_message("%s: a click on %s falls through" % [state, _name_of(panel)])
			. is_false()
		)


func _check_prices() -> void:
	for button: ToolButton in _hud.bar.find_children("*", "ToolButton", true, false):
		if button.price_strip() == null:
			continue
		var strip: Rect2 = button.price_strip().get_global_rect()
		(
			assert_bool(button.get_global_rect().encloses(strip))
			. override_failure_message("a price is cut in %s" % _airport.id)
			. is_true()
		)


func _check(state: String) -> void:
	await _settle()
	_check_places(state)
	_check_clicks(state)


func _go_through_a_day() -> void:
	await _check("night")
	_check_prices()
	_hud.board.set_folded(true)
	_hud.blueprints.toggle()
	_hud.hint.show_hint("HINT_RULE")
	await _check("night with blueprints")
	_hud.blueprints.toggle()
	_airport.order({"do": "open_day"})
	_overlay.show_mode(FlowOverlay.Mode.HEAT)
	_refresh()
	_tool.selected.emit(DIVERTER)
	await _check("day with a rule open")
	_hud.board.set_folded(false)
	_hud.hint.hide_hint()
	_overlay.show_mode(FlowOverlay.Mode.LATE)
	_tool.selected.emit({})
	await _check("day with the board open")


func test_panels_leave_each_other_and_the_world_alone() -> void:
	for id: String in GameConfig.AIRPORTS:
		await _try_airport(id)


func test_the_price_at_the_pointer_is_silent_over_a_panel() -> void:
	_open("puddleton", CANVASES[0])
	await _settle()
	var label: CursorLabel = _hud.find_children("*", "CursorLabel", true, false)[0]
	var pointer_before: Vector2 = InputHints.pointer
	_tool.take_part("belt")
	_tool.point_at(Vector2i(10, 6))
	assert_bool(label.visible).is_true()
	InputHints.pointer = Vector2(_canvas.size) * 0.5
	await _settle()
	assert_float(label.modulate.a).is_equal(1.0)
	InputHints.pointer = _hud.bar.get_global_rect().get_center()
	await _settle()
	assert_float(label.modulate.a).is_equal(0.0)
	InputHints.pointer = pointer_before


func _try_airport(id: String) -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for size: Vector2i in CANVASES:
			_open(id, size)
			await _go_through_a_day()
			remove_child(_canvas)
