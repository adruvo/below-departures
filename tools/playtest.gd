extends Node
## What every scripted playtest needs: a hand on mouse and keyboard, pictures of what it sees, and
## the first steps of a game. A step that does not see what it expected fails the test.

const OUT_DIR: String = "res://out/autoplay"
## As long as a page of the night may take to open.
const PAGE_SECONDS: float = 2.0
## As long as an airport may take to open on a busy machine.
const LOADING_SECONDS: float = 30.0
## As long as the menu slides in.
const MENU_SECONDS: float = 0.6
const Driver: GDScript = preload("res://tools/driver.gd")
const BuilderHand: GDScript = preload("res://tools/builder_hand.gd")

var _shot_index: int = 0
var _failed: bool = false
var _driver: Driver = Driver.new()


func _start_game() -> void:
	var menu: MainMenu = get_tree().current_scene as MainMenu
	var start: Button = menu.get_node("%Continue")
	# The first frame of the menu can take longer than any wait; the buttons have no place before.
	await _driver.frames(3)
	await _driver.wait(MENU_SECONDS)
	await _driver.press(start)
	await _driver.until(func() -> bool: return _game() != null, LOADING_SECONDS)
	await _driver.wait(1.0)
	_expect_scene("Game")


## The five steps of the introduction.
func _repair(game: Game) -> void:
	await _shot("hint_watch")
	if not await _driver.until(func() -> bool: return game.view.pace.paused, 30.0):
		_fail("the introduction does not stop the time")
	await _driver.wait(0.3)
	await _shot("hint_take")
	await _driver.press(game.hud().bar.button_of("diverter"))
	var spot: Vector2 = _screen(game, Onboarding.REPAIR_CELL)
	await _driver.move(spot)
	await _driver.wait(0.5)
	await _shot("hint_place")
	await _driver.click(spot)
	await _driver.wait(0.5)
	await _shot("hint_rule")
	if game.hud().part.rule_editor() == null:
		_fail("placing a diverter does not open its rule")
		return
	await _driver.press(game.hud().part.rule_editor().button_of_flight(Onboarding.REPAIR_FLIGHT))
	await _driver.wait(0.4)
	await _shot("hint_run")
	await _driver.key(KEY_SPACE)
	await _driver.wait(0.3)
	if game.view.pace.paused:
		_fail("space does not run the time")
	await _driver.wait(8.0)
	await _shot("repaired")


## The key that opens the airport. The game asks when something is not connected yet.
func _open_airport(game: Game) -> void:
	await _driver.key(KEY_SPACE)
	await _driver.wait(0.3)
	var question: Node = _find_node("ConfirmDialog")
	if question == null:
		return
	var dialog: ConfirmDialog = question
	print("opened with: %s" % [game.airport.faults()])
	await _driver.press(dialog.confirm_button())
	await _driver.wait(0.3)


func _is_open(screen_name: String) -> bool:
	return _find_node(screen_name) != null


## Clicks the card with this value on a page of the night, or the button that skips the page.
func _choose(screen_name: String, meta: StringName, wanted: Variant) -> void:
	if not await _driver.until(_is_open.bind(screen_name), PAGE_SECONDS):
		if wanted != null:
			_fail("%s does not open" % screen_name)
		return
	await _driver.wait(0.3)
	var screen: Node = _find_node(screen_name)
	var choice: Control = null
	for node: Node in screen.find_children("*", "Button", true, false):
		if not node.has_meta(meta):
			if choice == null and wanted == null:
				choice = node
		elif wanted != null and str(node.get_meta(meta)) == str(wanted):
			choice = node
	if choice == null:
		_fail("%s does not offer %s" % [screen_name, wanted])
		return
	await _driver.press(choice)
	await _driver.wait(0.5)


func _game() -> Game:
	return get_tree().current_scene as Game


func _screen(game: Game, cell: Vector2i) -> Vector2:
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	return hand.screen(cell)


## Saves a picture. With a `file` name of its own the same one is written again.
func _shot(label: String, file: String = "") -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if file.is_empty():
		_shot_index += 1
		file = "%02d_%s" % [_shot_index, label]
	var path: String = "%s/%s.png" % [OUT_DIR, file]
	var error: Error = image.save_png(ProjectSettings.globalize_path(path))
	if error != OK:
		_fail("cannot save %s" % path)


func _expect_scene(scene_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func _expect_node(node_name: String) -> void:
	if _find_node(node_name) == null:
		_fail("expected %s on screen" % node_name)


func _find_node(node_name: String) -> Node:
	return get_tree().current_scene.find_child(node_name, true, false)


func _fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAILED: %s" % message)
