class_name PlayerHand
extends RefCounted
## Somebody at the real game: mouse and pad, press by press through the whole tree. What only works
## when a test calls it is of no use to a player.

const GAME: String = "res://src/game/game.tscn"
const PAGES_AT_MOST: int = 12
## A page needs so many frames at most to be there.
const PATIENCE: int = 240
## The smallest screen the game promises: what fits here fits everywhere.
const SCREEN: Vector2i = Vector2i(1280, 720)

var game: Game

var _runner: GdUnitSceneRunner
var _suite: GdUnitTestSuite


func _init(suite: GdUnitTestSuite) -> void:
	_suite = suite


## A save of its own in `dir`, nothing moves for its beauty.
static func prepare(dir: String) -> void:
	DevTools.force_automated = true
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


static func put_back() -> void:
	DevTools.force_automated = false
	(Engine.get_main_loop() as SceneTree).paused = false
	Settings.reset_to_defaults()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	Save.data = SaveMigrations.defaults()


## An airport on one of its nights, played up to there by the solver.
static func night_of(id: String, evening: int, seed: int = 1) -> Airport:
	var airport: Airport = Airport.open(id, seed)
	play_on(airport, evening)
	return airport


static func play_on(airport: Airport, evening: int) -> void:
	while Fields.whole(airport.sim.books(), "day") < evening:
		BotPlayer.prepare(airport)
		var refusal: String = airport.order({"do": "open_day"})
		assert(refusal.is_empty(), refusal)
		while airport.is_day():
			airport.run(400)


## An airport with so much money that it is no question.
static func rich(airport: Airport) -> Airport:
	var saved: String = airport.sim.save_text()
	saved = RegEx.create_from_string('"money":\\d+').sub(saved, '"money":900000')
	return Airport.open(airport.id, 1, saved)


## The same after its goal: whoever comes from there may bring something along.
static func finished(airport: Airport) -> Airport:
	var saved: String = rich(airport).sim.save_text().replace('"finished":false', '"finished":true')
	return Airport.open(airport.id, 1, saved)


## The evening after the last goal of all. Nothing stands in the hall: the worst way to get there.
static func before_the_last_bag() -> Airport:
	var last: String = Catalog.airports()[-1]
	var saved: String = finished(Airport.open(last, 1)).sim.save_text()
	# The roof is built with the last wishes of the airlines, and the guests of that evening need it.
	saved = saved.replace('"works":[]', '"works":["dome_1","dome_2","dome_3"]')
	var airport: Airport = Airport.open(last, 1, saved)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	assert(str(airport.sim.evening()["card"]) == "homecoming", "another evening")
	return airport


## Lets the day run until every other plane is gone.
static func run_to_the_last_bag(airport: Airport) -> void:
	airport.order({"do": "open_day"})
	while not Fields.flag(airport.sim.farewell(), "is_last"):
		airport.run(20)


## Opens the game with this airport in the save. The pages that wait there are closed unless
## `clears` is false.
func sit_down(airport: Airport, clears: bool = true) -> void:
	Career.keep(airport)
	(Engine.get_main_loop() as SceneTree).root.size = SCREEN
	_runner = _suite.scene_runner(GAME)
	await frames(3)
	game = _runner.scene() as Game
	if clears:
		await clear_desk()


func clear_desk() -> void:
	for tries: int in 12:
		var page: Page = top()
		if page == null:
			return
		page.show_all()
		page.finish()
		await frames(3)


## The page on top of the others, or null.
func top() -> Page:
	var pages: Array[Node] = game.find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return node is Page and not node.is_queued_for_deletion()
	)
	return pages[-1] if not pages.is_empty() else null


func frames(count: int) -> void:
	await _runner.simulate_frames(count)


## Waits until a page is there, null when none comes.
func page() -> Page:
	for frame: int in PATIENCE:
		var found: Page = top()
		if found != null and found.is_shown:
			return found
		await frames(1)
	return null


func click(at: Vector2) -> void:
	await _move(at)
	await _hold(true, at)
	await _hold(false, at)


func _move(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_push(move)
	await frames(2)


func _hold(is_pressed: bool, at: Vector2) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = at
	event.global_position = at
	_push(event)
	await frames(2)


## Clicks what lies on the screen. It has to be there, whole and not below something else.
func click_on(control: Control) -> void:
	var middle: Vector2 = control.get_global_rect().get_center()
	var screen: Rect2 = game.get_viewport().get_visible_rect()
	_suite.assert_bool(control.is_visible_in_tree() and screen.has_point(middle)).is_true()
	await click(middle)


## Brings a field to the middle of the picture and clicks it.
func click_field(cell: Vector2i) -> void:
	await look_at(cell)
	await click(_seen(cell))


## Pulls from one field to another, over every field between them.
func drag_fields(from: Vector2i, to: Vector2i) -> void:
	await look_at((from + to) / 2)
	await _move(_seen(from))
	await _hold(true, _seen(from))
	var way: Vector2i = to - from
	var steps: int = maxi(absi(way.x), absi(way.y))
	for step: int in range(1, steps + 1):
		await _move(_seen(from + Vector2i((Vector2(way) * step / steps).round())))
	await _hold(false, _seen(to))


func _seen(cell: Vector2i) -> Vector2:
	return game.view.rig.camera.unproject_position(Floors.spot(cell, 0.0))


func look_at(cell: Vector2i, distance: float = 24.0) -> void:
	game.view.show_floor(Floors.of(cell))
	game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), distance, AirportView.START_YAW)
	game.view.rig.cut()
	await frames(2)


## Presses everything on a page that can be pressed, the way on last, and is done when the page is
## gone or nothing is left. Gives how many presses that were.
func press_all(of: Control) -> int:
	var pressed: Dictionary[PackedInt32Array, bool] = {}
	while is_instance_valid(of) and not of.is_queued_for_deletion() and _is_there(of):
		var next: BaseButton = _next_of(of, pressed)
		if next == null:
			break
		pressed[_place_of(next)] = true
		var scroll: ScrollContainer = _scroll_of(next)
		if scroll != null:
			scroll.ensure_control_visible(next)
			await frames(2)
		await click_on(next)
	return pressed.size()


## A page is there while it lies on top, the label of a part while it is open.
func _is_there(what: Control) -> bool:
	return top() == what if what is Page else what.is_visible_in_tree() and top() == null


## Every page that lies there, one after the other, with everything on it pressed. Gives their
## names.
func read_all() -> PackedStringArray:
	var seen: PackedStringArray = []
	for count: int in PAGES_AT_MOST:
		if top() == null:
			await frames(20)
		if top() == null:
			return seen
		var there: Page = await page()
		var script: Script = there.get_script()
		seen.append(script.get_global_name())
		there.show_all()
		await press_all(there)
		if is_instance_valid(there) and top() == there:
			there.finish()
		await frames(4)
	return seen


func _next_of(of: Control, pressed: Dictionary[PackedInt32Array, bool]) -> BaseButton:
	var last: BaseButton
	for button: BaseButton in of.find_children("*", "BaseButton", true, false):
		if button.disabled or pressed.has(_place_of(button)):
			continue
		if not button.is_visible_in_tree() or not button.can_process():
			continue
		if not _is_in_foot(of, button):
			return button
		last = button
	return last


## Where it stands in the tree: a page that is filled anew after a press has new buttons in the same
## places.
static func _place_of(node: Node) -> PackedInt32Array:
	var place: PackedInt32Array = []
	while node != null and not node is Page and not node is PartLabel:
		place.append(node.get_index())
		node = node.get_parent()
	return place


static func _is_in_foot(of: Control, button: BaseButton) -> bool:
	var foot: Node = of.get("foot")
	return foot != null and foot.is_ancestor_of(button)


static func _scroll_of(control: Control) -> ScrollContainer:
	var above: Node = control.get_parent()
	while above != null and not above is ScrollContainer:
		above = above.get_parent()
	return above as ScrollContainer


func pad(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		_push(event)
		await frames(2)


## Moves the focus with the cross until it lies on `control`.
func pad_to(control: Control) -> void:
	var ways: Array[JoyButton] = [
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP
	]
	for step: int in 40:
		var focus: Control = game.get_viewport().gui_get_focus_owner()
		if focus == control:
			return
		var way: JoyButton = JOY_BUTTON_DPAD_DOWN
		if focus != null:
			var far: Vector2 = control.get_global_rect().get_center()
			far -= focus.get_global_rect().get_center()
			var is_level: bool = absf(far.x) > absf(far.y)
			way = ways[(0 if far.x > 0.0 else 2) if is_level else (1 if far.y > 0.0 else 3)]
		await pad(way)
	_suite.fail("the pad does not get to " + str(control))


func _push(event: InputEvent) -> void:
	game.get_viewport().push_input(event, true)
