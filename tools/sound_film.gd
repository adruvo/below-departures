extends "res://tools/film_stage.gd"
## Plays whole stretches of recorded days for the ear, at normal speed and with the camera over the
## hall, as a player hears them. With the movie writer of the engine the sound is mixed frame by
## frame into a file and never reaches a loudspeaker: tools\sound_film.cmd. art/audio/scenes.py cuts
## the scenes out by the marks and measures them.
##
## The take "whole" is one full day of any kept night and some minutes of the night after it, by
## "day=meridian_12". It writes down what the band and the loudspeakers do to out/film/whole_*.log.
##
## Further words: "workshop" plays without the tones of the machine. "planned" lets the band
## of Costa Mirage play in every hall and without a rest, as in the drafts that set the levels.
## "only=Signals" mutes every other bus.

const OVER_THE_HALL: float = 40.0
const YAW: float = 24.0
## Seconds of the day at which a busy belt is taken away and laid again.
const JAM: Vector2 = Vector2(178.0, 210.0)
## How long the last scene goes on after the day.
const EVENING: float = 14.0
## How long the take "whole" listens to the night.
const NIGHT: float = 200.0
const PLANNED_WITH: String = "costa_mirage"
const DRIVEN: PackedStringArray = ["fast_belt", "express_belt", "belt"]


## The band never rests, and has the tune in every round but the first.
class Untiring:
	extends MusicPlan

	func round_at(index: int) -> Round:
		return Round.BAND if index == 0 else Round.TUNE

	func is_over(_index: int) -> bool:
		return false


## Name of the take, from --sound-film=NAME.
var argument: String = "puddleton"

var _is_planned: bool = false
var _takes: Dictionary[String, Callable] = {
	"puddleton": _puddleton,
	"costa": _costa,
	"whole": _whole,
}
var _night: String = "puddleton_11"
var _log: PackedStringArray = PackedStringArray()
var _was: Dictionary[String, String] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	for word: String in words:
		if word.begins_with("saves="):
			saves = word.trim_prefix("saves=")
	_set_the_stage()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(SoundBuses.MUSIC), false)
	# Nobody looks at these films, and without the hall they are made in a third of the time.
	get_viewport().disable_3d = true
	var take: String = argument
	for word: String in words:
		if word.begins_with("only="):
			_leave_only(word.trim_prefix("only="))
		if word.begins_with("day="):
			_night = word.trim_prefix("day=")
			take += "_" + _night
	if words.has("workshop"):
		Settings.set_machine_sound(SettingsData.MachineSound.WORKSHOP)
		take += "_workshop"
	_is_planned = words.has("planned")
	if _is_planned:
		take += "_planned"
	await _takes[argument].call()
	_mark("end")
	_write_marks(take)
	Save.store.delete_all()
	await Audio.hush()
	get_tree().quit(1 if _failed else 0)


## The first minute of a day, and a jam in the rush.
func _puddleton() -> void:
	await _begin("puddleton_11")
	await _live_to(60.0)
	_mark("morning_end")
	await _live_to(170.0)
	_mark("jam")
	await _live_to(JAM.x)
	var cell: Vector2i = _busiest_belt()
	var belt: Dictionary = game.airport.sim.part_at(cell)
	game.airport.order({"do": "edit", "remove": [[cell.x, cell.y]], "place": []})
	await _live_to(JAM.y)
	var again: Dictionary = {"kind": belt["kind"], "cell": [cell.x, cell.y], "dir": belt["dir"]}
	game.airport.order({"do": "edit", "remove": [], "place": [again]})
	await _live_to(230.0)
	_mark("jam_end")


## The evening wave of a full day, and its end, which reaches the goal.
func _costa() -> void:
	await _begin("costa_mirage_15")
	await _live_to(290.0)
	_mark("wave")
	await _live_to(350.0)
	_mark("wave_end")
	await _live_to(424.0)
	_mark("goal")
	await _live_to(INF)
	await _driver.wait(EVENING)
	_mark("goal_end")


func _whole() -> void:
	get_tree().process_frame.connect(_write_down)
	await _begin(_night)
	await _live_to(INF)
	_mark("night")
	await _driver.wait(NIGHT)
	var file: FileAccess = FileAccess.open("%s/whole_%s.log" % [OUT, _night], FileAccess.WRITE)
	file.store_string("\n".join(_log) + "\n")


## Notes whatever has changed since the last frame.
func _write_down() -> void:
	var music: MusicBox = Audio.music
	var solo: SoloPlayer = music.find_children("*", "SoloPlayer", true, false)[0]
	_note("piece", str(music.chart.piece) if music.chart != null else "")
	_note("band", str(music.is_sounding()))
	_note("tune", str(music.layers.has_tune and music.is_sounding()))
	_note("solo", solo.stream.resource_path.get_file() if solo.playing else "")
	_note("voice", str(Audio.announcer.is_speaking()))
	_note("jam", str(music.layers.is_jammed))
	_note("share", str(snappedf(music.layers.share, 0.25)))


func _note(what: String, now: String) -> void:
	if _was.get(what, "") == now:
		return
	_was[what] = now
	_log.append("%.2f %s %s" % [Engine.get_process_frames() / 60.0, what, now])


func _begin(night: String) -> void:
	await _open(night)
	var middle: Vector2 = Vector2(game.airport.size) * 0.5
	_look(Vector4(middle.x, middle.y, OVER_THE_HALL, YAW))
	if _is_planned:
		_borrow_the_band()
	await _open_airport(game)
	if _is_planned:
		await _driver.frames(2)
		Audio.music.set("_plan", Untiring.new(MusicPlan.Mood.DAY, Audio.desk.stage.day))
	game.view.pace.level = 0
	game.view.pace.paused = false
	_mark("morning")


func _leave_only(bus: String) -> void:
	for other: StringName in SoundBuses.LEVELS:
		if other != SoundBuses.MASTER and other != StringName(bus):
			AudioServer.set_bus_mute(AudioServer.get_bus_index(other), true)


func _borrow_the_band() -> void:
	var stage: SoundStage = Audio.desk.stage
	var other: SoundStage = Audio.desk.book.stage(PLANNED_WITH)
	stage.day = other.day
	stage.voices = other.voices
	stage.gong = other.gong
	stage.room = other.room
	SoundBuses.build_room(stage.room)
	Audio.music.enter(stage)


## The game runs by itself until this second of the day.
func _live_to(second: float) -> void:
	while game.airport.is_day() and game.airport.now() < second:
		await get_tree().process_frame
		if game.view.pace.paused:
			_fail("the clock of the airport stands at %.1f" % game.airport.now())
			game.view.pace.paused = false


func _busiest_belt() -> Vector2i:
	var heat: PackedInt32Array = game.airport.sim.heat()
	var best: Vector2i = Vector2i.ZERO
	var most: int = 0
	var across: int = game.airport.size.x
	for index: int in heat.size():
		if heat[index] <= most:
			continue
		var cell: Vector2i = Vector2i(index % across, floori(float(index) / across))
		var part: Dictionary = game.airport.sim.part_at(cell)
		if DRIVEN.has(str(part.get("kind", ""))):
			best = cell
			most = heat[index]
	print("FILM belt %s of %d bags" % [best, most])
	return best
