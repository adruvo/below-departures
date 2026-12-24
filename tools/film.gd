extends "res://tools/film_stage.gd"
## Plays short scenes of the real game for the store: trailer, loops and screenshots. The rules run
## as always; the airports come from nights that the solver bot built (`career` of the prover, see
## docs/testing.md), and only the camera is led.
##
## With the movie writer of the engine every take is a film with a fixed 60 frames a second, however
## slow this machine is: tools\film.cmd chute. A list next to the film says at which frame what
## happens, and store/trailer.py cuts by it. Stills are written as PNG on the way.

## Views: cell x, cell y, distance, yaw.
const MOUTH: Vector4 = Vector4(6.0, 36.4, 4.6, 128.0)
## The camera goes with the first suitcase, and time at this pace.
const BEHIND_IT: Vector4 = Vector4(6.0, 34.5, 4.6, 118.0)
const SLOW: float = 0.4
const CHUTE: Vector4 = Vector4(6.0, 34.6, 6.0, 118.0)
const FULL_HALL: Vector4 = Vector4(23.0, 11.5, 56.0, 24.0)
const SHOP_FLOOR: Vector4 = Vector4(17.0, 6.6, 31.0, 12.0)
## At Puddleton this column of belts and its diverter are built by hand, for this flight.
const NEW_BRANCH: int = 16
const NEW_FLIGHT: int = 1

## Name of the take, from --film=NAME.
var argument: String = "chute"

## A take and what it shows.
var _takes: Dictionary[String, Callable] = {
	"chute": _chute,
	"rush": _rush,
	"build": _build,
	"snow": _snow,
	"summer": _summer,
	"floors": _floors,
	"fog": _fog,
	"carts": _carts,
	"power": _power,
	"cause": _cause,
	"goal": _goal,
	"demo": _demo,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("saves="):
			saves = word.trim_prefix("saves=")
	_set_the_stage()
	if _takes.has(argument):
		await _takes[argument].call()
	else:
		_fail("no take %s" % argument)
	_mark("end")
	_write_marks(argument)
	Save.finish()
	Save.store.delete_all()
	# The last sounds are given back behind the mark.
	await _driver.frames(6)
	get_tree().quit(1 if _failed else 0)


## The first suitcase of the last day comes down at Meridian, in slow motion.
func _chute() -> void:
	await _open("meridian_16")
	_show_panels(false)
	_look(MOUTH)
	await _open_airport(game)
	if not await _driver.until(func() -> bool: return game.view.shown_bags() > 0, 30.0):
		_fail("no suitcase comes down")
	_mark("bag")
	Engine.time_scale = SLOW
	await _glide(MOUTH, BEHIND_IT, 2.4, true)
	Engine.time_scale = 1.0


## The same place in the rush of the same day, and then all of it.
func _rush() -> void:
	await _open("meridian_16")
	_show_panels(false)
	_look(CHUTE)
	await _play_to(234.0)
	_mark("close")
	await _driver.wait(1.5)
	_mark("leave")
	await _glide(CHUTE, FULL_HALL, 6.5)
	_mark("hall")
	await _glide(FULL_HALL, FULL_HALL + Vector4(6.0, 0.0, -6.0, 4.0), 6.0, true)
	_look(Vector4(15.0, 12.0, 31.0, 30.0))
	await _driver.wait(0.5)
	_mark("racks")
	await _driver.wait(4.0)
	await _still("meridian_racks")
	_show_panels(true)
	_look(Vector4(17.0, 11.0, 44.0, 24.0))
	await _driver.wait(1.0)
	await _still("meridian_hall")


## A belt, a diverter and its rule at Puddleton, by hand. The branch was there and is taken away.
func _build() -> void:
	await _open("puddleton_06")
	_look(SHOP_FLOOR)
	var gone: Array = range(1, 10).map(func(y: int) -> Array: return [NEW_BRANCH, y])
	game.airport.order({"do": "edit", "remove": gone, "place": []})
	game.hud().board.set_folded(true)
	await _driver.wait(1.0)
	await _still("puddleton_before")
	_mark("take_belt")
	await _hand_press(game.hud().bar.button_of("fast_belt"))
	_mark("drag")
	await _hand_drag(Vector2i(NEW_BRANCH, 8), Vector2i(NEW_BRANCH, 1))
	_mark("take_diverter")
	await _hand_press(game.hud().bar.button_of("diverter"))
	await _hand_to(_screen(game, Vector2i(NEW_BRANCH, 9)))
	await _driver.wait(0.3)
	await _still("puddleton_diverter")
	await _hand_click(_screen(game, Vector2i(NEW_BRANCH, 9)))
	_mark("rule")
	await _driver.wait(0.4)
	if game.hud().part.rule_editor() == null:
		_fail("the diverter does not ask for its rule")
		return
	await _hand_press(game.hud().part.rule_editor().button_of_flight(NEW_FLIGHT))
	await _driver.wait(0.5)
	_mark("ruled")
	await _still("puddleton_rule")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.5)
	_hide_hand()
	await _open_airport(game)
	await _play_to(46.0)
	_mark("runs")
	await _driver.wait(6.0)


func _snow() -> void:
	await _open("alpine_halt_10")
	_look(Vector4(9.0, 9.0, 20.0, 34.0))
	await _play_to(300.0)
	_mark("start")
	await _glide(Vector4(8.0, 9.5, 17.0, 40.0), Vector4(15.0, 8.0, 26.0, 26.0), 5.0, true)
	await _still("alpine_close")
	_look(Vector4(19.0, 8.0, 42.0, 24.0))
	await _driver.wait(0.5)
	await _still("alpine")


func _summer() -> void:
	await _open("costa_mirage_15")
	_look(Vector4(16.0, 9.0, 14.0, 34.0))
	await _play_to(286.0)
	_mark("start")
	await _glide(Vector4(16.0, 9.0, 13.0, 34.0), Vector4(24.0, 11.0, 30.0, 24.0), 5.0, true)
	await _still("costa")
	_look(Vector4(16.0, 9.0, 14.0, 34.0))
	_show_panels(false)
	await _driver.wait(0.5)
	await _still("costa_close")


## Up and down again: the same hall on two floors.
func _floors() -> void:
	await _open("old_harbour_14")
	_look(Vector4(20.0, 12.0, 30.0, 26.0))
	await _play_to(326.0)
	_mark("start")
	await _driver.wait(2.0)
	_mark("up")
	await _driver.key(KEY_V)
	await _driver.wait(3.0)
	_mark("down")
	await _driver.key(KEY_V)
	await _driver.wait(2.0)
	await _still("harbour_down")
	_look(Vector4(10.0, 7.0, 32.0, 26.0))
	await _driver.key(KEY_V)
	await _driver.wait(2.0)
	await _still("harbour_up")


func _fog() -> void:
	await _open("fogmoor_12")
	_look(Vector4(10.0, 12.0, 30.0, 26.0))
	await _play_to(262.0)
	_mark("start")
	await _glide(Vector4(8.0, 12.5, 22.0, 30.0), Vector4(11.0, 12.0, 31.0, 26.0), 6.0, true)
	await _still("fogmoor")


func _carts() -> void:
	await _open("dune_gate_15")
	_look(Vector4(76.0, 7.0, 30.0, 26.0))
	await _play_to(168.0)
	_mark("start")
	await _glide(Vector4(70.0, 8.0, 22.0, 32.0), Vector4(76.0, 7.0, 29.0, 26.0), 6.0, true)
	await _still("dune")


## Two more sorter loops in the hall, and the power of the station does not last.
func _power() -> void:
	await _open("aurora_north_09")
	for corners: Rect2i in [Rect2i(12, 7, 19, 4), Rect2i(37, 7, 15, 4)]:
		var loop: Dictionary = game.airport.sim.plan_ring(corners.position, corners.end, true)
		loop["do"] = "edit"
		game.airport.order(loop)
	for column: int in [24, 45]:
		var branch: Array = [
			{"kind": "splitter", "cell": [column, 5], "dir": "west"},
			{"kind": "express_belt", "cell": [column, 6], "dir": "south"},
		]
		game.airport.order({"do": "edit", "remove": [], "place": branch})
	game.hud().board.set_folded(true)
	await _play_to(48.0)
	_look(Vector4(24.0, 6.5, 30.0, 14.0))
	_mark("start")
	if not await _driver.until(_is_dark, 30.0):
		_fail("the fuse holds")
	_mark("dark")
	await _driver.wait(1.2)
	await _still("aurora_dark")
	await _driver.wait(3.0)


func _is_dark() -> bool:
	return Fields.number(game.airport.sim.fuse(), "dark") > 0.0


func _cause() -> void:
	await _open("puddleton_06")
	var wrong: Dictionary = {"kind": "fast_belt", "cell": [NEW_BRANCH, 9], "dir": "east"}
	game.airport.order({"do": "edit", "remove": [], "place": [wrong]})
	await _play_to(70.0)
	_look(SHOP_FLOOR)
	_mark("lost")
	await _driver.wait(3.0)
	await _play_to(INF)
	await _driver.wait(2.5)
	_mark("report")
	await _still("report")
	await _driver.wait(3.5)
	await _driver.key(KEY_ENTER)
	await _driver.wait(1.0)
	while _find_node("ContractScreen") != null or _find_node("UnlockScreen") != null:
		await _driver.key(KEY_ENTER)
		await _driver.wait(0.8)
	_mark("place")
	await _driver.wait(2.5)
	await _still("report_place")


## The evening of the last day.
func _goal() -> void:
	await _open("meridian_16")
	await _play_to(640.0)
	_mark("evening")
	await _driver.wait(3.0)
	await _still("meridian_evening")
	while game.airport.is_day():
		game.airport.run(1)
	_mark("goal")
	await _driver.wait(1.5)
	await _still("meridian_goal")
	await _driver.wait(6.0)


## Only what the demo has.
func _demo() -> void:
	await _open("puddleton_11")
	await _play_to(166.0)
	_look(SHOP_FLOOR)
	_mark("rush")
	await _driver.wait(4.0)
	await _still("demo_rush")
	_look(Vector4(9.0, 7.5, 13.0, 30.0))
	await _driver.wait(1.0)
	_mark("close")
	await _still("demo_close")
	await _driver.wait(4.0)
	_show_panels(false)
	_mark("belt")
	await _driver.wait(5.0)
