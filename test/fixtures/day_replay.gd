class_name DayReplay
extends RefCounted
## Plays a recorded stretch of a day to the sound desk, frame by frame, and writes down what it asks
## for. The recordings are in test/fixtures/sound: a line per tick with the bags below, the motions
## ("kind:count") and the sounds of what happened.

const FRAME: float = 1.0 / 60.0
const TICKS: float = 20.0


## A stroke that was asked for.
class Heard:
	extends RefCounted
	var cue: SoundCue
	var at: float
	var take: String


## One tick of the recording.
class Tick:
	extends RefCounted
	var number: int
	var bags: int = -1
	var motions: Dictionary[int, int] = {}
	var sounds: PackedStringArray = PackedStringArray()


var heard: Array[Heard] = []
## Seconds at which an alarm rang in the airport.
var alarms: PackedFloat64Array = PackedFloat64Array()
## How long it took the player.
var seconds: float = 0.0

var _desk: SoundDesk = SoundDesk.new(7)
var _bank: SoundBank = SoundBank.new(7)
var _clock: float = 0.0


func _init(recording: String, airport_id: String, speed: int) -> void:
	_desk.stage = _desk.book.stage(airport_id)
	var chart: MusicChart = MusicChart.read(_desk.stage.day[0])
	var ticks: Array[Tick] = _read(recording)
	var next: int = 0
	while next < ticks.size() or _clock < seconds:
		_clock += FRAME
		_desk.keep_time(chart, _clock)
		while next < ticks.size() and ticks[next].number <= _clock * TICKS * speed:
			_happen(ticks[next])
			next += 1
			seconds = _clock + SignalDesk.PATIENCE
		for cue: SoundCue in _desk.advance(FRAME):
			var stroke: Heard = Heard.new()
			stroke.cue = cue
			stroke.at = _clock
			stroke.take = _bank.pick(cue.sound, cue.note).take
			heard.append(stroke)


func times_of(sound: StringName) -> PackedFloat64Array:
	var times: PackedFloat64Array = PackedFloat64Array()
	for stroke: Heard in heard:
		if stroke.cue.sound == sound:
			times.append(stroke.at)
	return times


## The most strokes of a rank, or of all when it is -1, that sound at the same time.
func most_at_once(rank: int = -1) -> int:
	var edges: Array[Vector2] = []
	for stroke: Heard in heard:
		if rank < 0 or stroke.cue.rank == rank:
			edges.append(Vector2(stroke.at, 1.0))
			edges.append(Vector2(stroke.at + _bank.seconds(stroke.cue.sound), -1.0))
	edges.sort()
	var now: int = 0
	var most: int = 0
	for edge: Vector2 in edges:
		now += int(edge.y)
		most = maxi(most, now)
	return most


## How often the busiest file is played in any minute.
func most_of_a_take() -> int:
	var times: Dictionary[String, PackedFloat64Array] = {}
	var most: int = 0
	for stroke: Heard in heard:
		var of_take: PackedFloat64Array = times.get_or_add(stroke.take, PackedFloat64Array())
		of_take.append(stroke.at)
		while of_take[0] < stroke.at - 60.0:
			of_take.remove_at(0)
		times[stroke.take] = of_take
		most = maxi(most, of_take.size())
	return most


func _happen(tick: Tick) -> void:
	if tick.bags >= 0:
		_desk.share = _desk.stage.share(tick.bags)
	for kind: int in tick.motions:
		var rule: SoundRule = _desk.book.rule_of_motion(kind)
		if rule.rank == SoundRule.Rank.MACHINE:
			_desk.report(rule, tick.motions[kind], 0.0)
			continue
		if rule.name == &"alarm":
			alarms.append(_clock)
		_desk.say(rule.name)
	for sound: String in tick.sounds:
		_desk.say(sound)


static func _read(recording: String) -> Array[Tick]:
	var ticks: Array[Tick] = []
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/sound/%s.txt" % recording)
	for line: String in text.split("\n", false):
		var fields: PackedStringArray = line.split(";")
		var tick: Tick = Tick.new()
		tick.number = int(fields[0])
		if not fields[1].is_empty():
			tick.bags = int(fields[1])
		for motion: String in fields[2].split(" ", false):
			tick.motions[int(motion.get_slice(":", 0))] = int(motion.get_slice(":", 1))
		tick.sounds = fields[3].split(" ", false)
		ticks.append(tick)
	return ticks
