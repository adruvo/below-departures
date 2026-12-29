extends Node
## What the single long frames of a large airport cost: a save in the middle of the day, the start
## and the end of a day, the way back to the building after the night. A game that runs smoothly
## but stops for a moment feels broken, and no average shows it.
##
## Run: godot --path . -- --moments=out/nights/meridian_24.json airport=meridian
## The night comes from the example `career` of the prover, see docs/testing.md. Needs a window.

const SAVE_PATH: String = "user://moments_save.json"
## Milliseconds the main thread may take for each, in the frame itself and in those that follow.
const LIMITS: Dictionary[String, float] = {
	"day start": 33.0,
	"day end": 33.0,
	"back to the building": 33.0,
	"new land": 33.0,
	"another gate": 16.0,
	"scene LIGHTS": 16.6,
	"scene GLASS": 16.6,
	"scene RIDE": 16.6,
	"scene END": 16.6,
	"scene QUILL": 16.6,
}
## The same for what happens in the middle of a day, without its frame.
const OWN_LIMITS: Dictionary[String, float] = {"autosave": 3.0}
const TIMES: int = 5
## The evening of the last bag is measured scene by scene instead, as somebody watches it.
const ENDING: String = "homecoming"
const LAST_SCENE: String = "scene QUILL"
const FRAMES_AFTER: int = 120
const TICKS_AT_ONCE: int = 8
## When a gate changes: planes are under way, and most of the day still has to be planned anew.
const EARLY: float = 0.15

## A save of a night, from --moments=FILE.
var argument: String = ""

var _has_bags: bool = true
var _worst: Dictionary[String, float] = {}


func _ready() -> void:
	var id: String = DevTools.argument(OS.get_cmdline_user_args(), "airport")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Settings.use_path("user://moments_settings.cfg")
	Settings.reset_to_defaults()
	Save.use_path(SAVE_PATH)
	Save.data = SaveMigrations.defaults()
	# An empty hall is fast and proves nothing.
	var night: String = FileAccess.get_file_as_string(argument)
	var airport: Airport = Airport.open(id, 1, night) if not night.is_empty() else null
	if airport == null:
		push_error("no night of %s in %s" % [id, argument])
		get_tree().quit(1)
		return
	Career.keep(airport)
	SceneRouter.go_to_game()
	_run()


func _run() -> void:
	while not get_tree().current_scene is Game or SceneRouter.is_transitioning:
		await get_tree().process_frame
	var game: Game = get_tree().current_scene
	var day: float = Fields.number(game.airport.map, "day_seconds")
	await _quiet()
	if game.airport.sim.evening().get("card") == ENDING:
		await _measure_ending(game)
	for time: int in 0 if _worst.has(LAST_SCENE) else TIMES:
		await _measure("day start", game.day.begin_day)
		await _run_until(game, day * EARLY)
		await _measure("another gate", _move_a_flight.bind(game.airport))
		await _run_until(game, day * 0.5)
		var bags: int = game.airport.sim.bag_count()
		print("  %d bags" % bags)
		_has_bags = _has_bags and bags > 0
		await _measure("autosave", game.keeper.store)
		await _measure("board refresh", game.ui().refresh)
		await _measure("whole picture", game.view.rebuild)
		await _run_until(game, _last_close(game.airport))
		await _end_day(game)
		_close_pages(game)
		await _measure("back to the building", game.night.back_to_building)
		_close_pages(game)
		await _measure("new land", game.view.refresh_land)
	var is_ok: bool = _has_bags
	if not is_ok:
		push_error("a day without bags was measured")
	for moment: String in _worst:
		is_ok = _judge(moment) and is_ok
	Save.finish()
	Save.store.delete_all()
	get_tree().quit(0 if is_ok else 1)


## Every frame from the moment the lights go down to the last word.
func _measure_ending(game: Game) -> void:
	game.day.begin_day()
	while not Fields.flag(game.airport.sim.farewell(), "is_last"):
		await get_tree().process_frame
		game.airport.run(TICKS_AT_ONCE)
	var names: Array = FinaleScript.Scene.keys()
	var frames: int = 0
	var long: int = 0
	var seconds: float = 0.0
	while game.finale.scene() != FinaleScript.Scene.OVER:
		var moment: String = "scene %s" % names[game.finale.scene()]
		var before: int = Time.get_ticks_usec()
		await get_tree().process_frame
		var took: float = float(Time.get_ticks_usec() - before) / 1000.0
		if not _worst.has(moment) or _worst[moment] < took:
			_worst[moment] = took
		frames += 1
		seconds += took / 1000.0
		if took > 8.0:
			long += 1
			print("  %.1f ms in %s, %.2f s after the lights" % [took, moment, seconds])
	print("  %d frames, %d of them longer than 8 ms" % [frames, long])


func _judge(moment: String) -> bool:
	var limit: float = OWN_LIMITS.get(moment, LIMITS.get(moment, INF))
	var is_ok: bool = _worst[moment] <= limit
	var verdict: String = "OK" if is_ok else "TOO LONG, %.0f allowed" % limit
	print("%-22s %7.2f ms at worst, %s" % [moment, _worst[moment], verdict])
	return is_ok


## How long it takes itself, and the longest frame from then on. The first of them is the one in
## which it happens.
func _measure(moment: String, call: Callable) -> void:
	var start: int = Time.get_ticks_usec()
	call.call()
	await _note(moment, float(Time.get_ticks_usec() - start) / 1000.0)


func _note(moment: String, own: float) -> void:
	var longest: float = await _quiet(own)
	print("%-22s %7.2f ms, the longest frame with it %6.2f ms" % [moment, own, longest])
	var counts: float = longest if LIMITS.has(moment) else own
	if _worst.get(moment, 0.0) < counts:
		_worst[moment] = counts


## Lets some frames go by and gives the milliseconds of the longest. The first has begun already.
func _quiet(begun: float = 0.0) -> float:
	var longest: float = 0.0
	for frame: int in FRAMES_AFTER:
		var before: int = Time.get_ticks_usec()
		await get_tree().process_frame
		longest = maxf(longest, begun + float(Time.get_ticks_usec() - before) / 1000.0)
		begun = 0.0
	return longest


## Ahead to a second of the day, without drawing it, and then the frames until all has settled.
func _run_until(game: Game, seconds: float) -> void:
	while game.airport.is_day() and game.airport.now() < seconds:
		game.airport.run(TICKS_AT_ONCE)
	# Nobody watched what the machines did meanwhile.
	game.airport.sim.motions()
	game.view.rebuild()
	await _quiet()


## The day ends within one tick. Nobody knows before which one it is.
func _end_day(game: Game) -> void:
	var longest: float = 0.0
	var left: int = 0
	while game.airport.is_day():
		left = game.airport.sim.bag_count()
		var start: int = Time.get_ticks_usec()
		game.airport.run(1)
		longest = maxf(longest, float(Time.get_ticks_usec() - start) / 1000.0)
	print("  %d bags are left when the airport closes" % left)
	game.airport.sim.motions()
	await _note("day end", longest)


## The last flight that has another gate to go to. Its planes and all vehicles need new times.
func _move_a_flight(airport: Airport) -> void:
	var flights: Array[Dictionary] = airport.flights()
	for number: int in range(flights.size() - 1, -1, -1):
		for stand: int in airport.stand_count():
			var command: Dictionary = {
				"do": "move_flight", "flight": Fields.whole(flights[number], "id"), "stand": stand
			}
			if Fields.whole(flights[number], "stand") != stand:
				if airport.order(command).is_empty():
					return
	push_error("no flight can go to another gate")


func _last_close(airport: Airport) -> float:
	var last: float = 0.0
	for flight: Dictionary in airport.flights():
		last = maxf(last, Fields.number(flight, "close"))
	return last / Airport.TICKS_PER_SECOND


func _close_pages(game: Game) -> void:
	for page: Node in game.get_node("Layer").get_children():
		if page is Page or page is ConfirmDialog:
			UiOverlay.close(page as Control)
	get_tree().paused = false
