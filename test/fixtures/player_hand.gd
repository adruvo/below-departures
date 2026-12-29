class_name PlayerHand
extends RefCounted
## Somebody at the real game: mouse and pad, press by press through the whole tree. What only works when
## a test calls it is of no use to a player.

const GAME: String = "res://src/game/game.tscn"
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


## Opens the game with this airport in the save. The pages that wait there are closed.
func sit_down(airport: Airport) -> void:
	Career.keep(airport)
	(Engine.get_main_loop() as SceneTree).root.size = SCREEN
	_runner = _suite.scene_runner(GAME)
	await frames(3)
	game = _runner.scene() as Game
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
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_push(move)
	await frames(2)
	for is_pressed: bool in [true, false]:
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
	await click(game.view.rig.camera.unproject_position(Floors.spot(cell, 0.0)))


func look_at(cell: Vector2i, distance: float = 24.0) -> void:
	game.view.show_floor(Floors.of(cell))
	game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), distance, AirportView.START_YAW)
	game.view.rig.cut()
	await frames(2)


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
