extends RefCounted
## What the scripted player does beside the bags: answers the pages of a story, lays a belt on a
## chalk cross, and looks at the shelf when something new lies there.

const Driver: GDScript = preload("res://tools/driver.gd")
const BuilderHand := preload("res://tools/builder_hand.gd")
const MOST_PAGES: int = 3
const WAY_TO_CROSS: float = 30.0

var _driver: Driver
var _game: Game
## Takes a picture with a name.
var _shot: Callable


func _init(driver: Driver, game: Game, shot: Callable) -> void:
	_driver = driver
	_game = game
	_shot = shot


## Tonight's pages, each with its first answer.
func answer_pages() -> void:
	for page: int in MOST_PAGES:
		_game.port.read.look_at_all()
		var call: CallNow = _game.port.read.calls.now
		if call == null or not call.is_page():
			return
		await _driver.wait(0.5)
		await _shot.call("%s_page_%s" % [_game.airport.id, call.id])
		await _driver.press(_game.ui().call.answer_button(0))
		await _driver.wait(0.4)


## The shelf when the last day has brought something to light.
func look_at_shelf() -> void:
	if _game.port.read.reports.last_day().finds.is_empty():
		return
	await _driver.key(KEY_O)
	await _driver.wait(0.8)
	await _shot.call("%s_shelf" % _game.airport.id)
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)


func lay_on_crosses(hand: BuilderHand) -> void:
	for cell: Vector2i in EveningFloorView.crosses(_game.airport):
		var belt: Dictionary = {"kind": "belt", "cell": [cell.x, cell.y], "dir": "east"}
		if not _game.airport.sim.part_at(cell).is_empty():
			continue
		_game.view.rig.look_at_cell(Vector2(cell), WAY_TO_CROSS, 16.0)
		await _driver.wait(0.6)
		await _shot.call("%s_cross_%d" % [_game.airport.id, cell.x])
		await hand.place(belt)
