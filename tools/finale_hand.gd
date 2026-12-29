extends RefCounted
## Watches the last evening of a career as a player does: follows the last bag by a click, looks at
## every picture, and turns the last pages.

const Driver: GDScript = preload("res://tools/driver.gd")
const EVERY: float = 5.0
const LONGEST: float = 240.0
const PAGE_SECONDS: float = 12.0

var _driver: Driver
var _game: Game
var _shot: Callable


func _init(driver: Driver, game: Game, shot: Callable) -> void:
	_driver = driver
	_game = game
	_shot = shot


## Until the last word is said. False when that never comes.
func watch() -> bool:
	Engine.time_scale = 1.0
	var is_following: bool = false
	var left: float = LONGEST
	var number: int = 0
	while _game.finale.is_running() and left > 0.0:
		var lines: FinaleLines = _game.layer.get_node("FinaleLines")
		if not is_following and lines.follow_button().is_visible_in_tree():
			is_following = true
			await _driver.press(lines.follow_button())
		await _shot.call("ending_%02d" % number)
		number += 1
		left -= EVERY
		await _driver.wait(EVERY)
	return left > 0.0


## Page eight, and the page with everybody who came.
func turn_pages() -> bool:
	for page: String in ["BlankPage", "EndingPage"]:
		var is_there: Callable = func() -> bool: return _game.find_child(page, true, false) != null
		if not await _driver.until(is_there, PAGE_SECONDS):
			return false
		await _driver.wait(2.0)
		await _shot.call(page.to_snake_case())
		if page == "BlankPage":
			await _driver.key(KEY_ENTER)
	return true
