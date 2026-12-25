class_name SoundBank
extends RefCounted
## All short sounds, ready to play. The files are ogg; to start one of those costs the main thread
## more than half a millisecond every time, so all of them are unpacked once, beside the game. Until
## that is done nothing short is heard, which is over before the first menu stands.
##
## Which files there are, and how loud each is meant to be, stands in content/bank, written by the
## scripts that made them.

const FOLDER: String = "res://assets/audio"
const SHELVES: PackedStringArray = ["machine", "interface", "signals"]
## Heard once in an evening and nine seconds long: they stay packed.
const FEAST: String = "feast"
const TONES: String = "tones"
const BEDS: String = "beds"
## A pitch is bent from the nearest recorded note.
const HALF_TONES: float = 12.0
## Head of a wav file: 32 bit floats, two channels.
const HEAD_BYTES: int = 44
const FRAME_BYTES: int = 8


## One sound or one instrument.
class Entry:
	extends RefCounted
	var path: String
	var takes: int
	## Decibels that bring the file back to its place in the mix.
	var gain: float
	var seconds: float
	## Recorded notes of an instrument.
	var notes: PackedInt32Array = PackedInt32Array()
	var last_take: int = 0
	## Takes that still have their turn in this round.
	var round: PackedInt32Array = PackedInt32Array()


## What a player needs.
class Stroke:
	extends RefCounted
	var stream: AudioStream
	var gain: float
	var pitch: float = 1.0
	var take: String


var _entries: Dictionary[StringName, Entry] = {}
var _beds: Dictionary
var _streams: Dictionary[String, AudioStream] = {}
var _unpacked: Dictionary[String, AudioStream] = {}
## Its own thread: a task of low priority in the pool of the engine crashes it on four cores when
## the game is left in the first moments.
var _worker: Thread
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()


## A seed other than 0 picks the same takes every time.
func _init(chance_seed: int = 0) -> void:
	if chance_seed == 0:
		_chance.randomize()
	else:
		_chance.seed = chance_seed
	for shelf: String in SHELVES:
		_read(shelf)
	_read(FEAST)
	_read(TONES)
	_beds = ContentFiles.parsed("bank/%s.json" % BEDS)


func has_sound(sound: StringName) -> bool:
	return _entries.has(sound)


func sounds() -> Array[StringName]:
	return _entries.keys()


func seconds(sound: StringName) -> float:
	return _entries[sound].seconds


## Every file of a sound or an instrument.
func files(sound: StringName) -> PackedStringArray:
	var entry: Entry = _entries[sound]
	var paths: PackedStringArray = PackedStringArray()
	for take: int in range(1, entry.takes + 1):
		if entry.notes.is_empty():
			paths.append("%s_%d.ogg" % [entry.path, take])
		for note: int in entry.notes:
			paths.append("%s_%d_%d.ogg" % [entry.path, note, take])
	return paths


## Unpacks everything on another thread.
func prepare() -> void:
	var stereo: PackedStringArray = PackedStringArray()
	var mono: PackedStringArray = PackedStringArray()
	var feasts: PackedStringArray = PackedStringArray()
	for sound: StringName in _entries:
		if _entries[sound].path.begins_with(FOLDER.path_join(FEAST)):
			feasts.append_array(files(sound))
		elif _entries[sound].notes.is_empty():
			stereo.append_array(files(sound))
		else:
			mono.append_array(files(sound))
	var rate: int = int(AudioServer.get_mix_rate())
	_worker = Thread.new()
	_worker.start(_unpack.bind(stereo, mono, feasts, rate), Thread.PRIORITY_LOW)


## True as soon as all sounds are unpacked.
func is_ready() -> bool:
	if _worker != null and not _worker.is_alive():
		finish()
	return _worker == null and not _streams.is_empty()


## Waits for the other thread.
func finish() -> void:
	if _worker == null:
		return
	_worker.wait_to_finish()
	_worker = null
	_streams = _unpacked


## The next take of a sound, never the one that was heard last. `note` is for instruments.
func pick(sound: StringName, note: int = -1) -> Stroke:
	var entry: Entry = _entries[sound]
	var stroke: Stroke = Stroke.new()
	stroke.gain = entry.gain
	entry.last_take = _next_take(entry)
	var name: String = entry.path
	if note >= 0:
		var near: int = nearest(entry.notes, note)
		name += "_%d" % near
		stroke.pitch = pow(2.0, (note - near) / HALF_TONES)
	stroke.take = "%s_%d.ogg" % [name, entry.last_take]
	stroke.stream = _streams.get(stroke.take)
	return stroke


## A sound that never ends, as a stream that loops, and its place in the mix.
func bed(name: String) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load("%s/%s/%s.ogg" % [FOLDER, BEDS, name])
	stream.loop = true
	return stream


func bed_gain(name: String) -> float:
	return Fields.number(Fields.group(_beds, name), "gain")


static func nearest(notes: PackedInt32Array, wanted: int) -> int:
	var best: int = notes[0]
	for note: int in notes:
		if absi(note - wanted) < absi(best - wanted):
			best = note
	return best


## Every take has its turn before one comes again, and never the same one twice in a row.
func _next_take(entry: Entry) -> int:
	if entry.round.is_empty():
		entry.round = PackedInt32Array(range(1, entry.takes + 1))
	var place: int = _chance.randi_range(0, entry.round.size() - 1)
	if entry.round[place] == entry.last_take and entry.round.size() > 1:
		place = (place + 1) % entry.round.size()
	var take: int = entry.round[place]
	entry.round.remove_at(place)
	return take


func _read(shelf: String) -> void:
	var content: Dictionary = ContentFiles.parsed("bank/%s.json" % shelf)
	for sound: String in content:
		var from: Dictionary = Fields.group(content, sound)
		var entry: Entry = Entry.new()
		entry.path = "%s/%s/%s" % [FOLDER, shelf, sound]
		entry.takes = Fields.whole(from, "takes")
		entry.gain = Fields.number(from, "gain")
		entry.seconds = Fields.number(from, "seconds")
		if from.has("notes"):
			entry.notes = PackedInt32Array(Fields.list(from, "notes"))
		_entries[StringName(sound)] = entry


## Runs on another thread and touches nothing but `_unpacked`, which nobody reads before the end.
func _unpack(
	stereo: PackedStringArray, mono: PackedStringArray, feasts: PackedStringArray, rate: int
) -> void:
	for path: String in feasts:
		_unpacked[path] = load(path)
	for path: String in stereo:
		_unpacked[path] = _wave(path, rate, false)
	for path: String in mono:
		_unpacked[path] = _wave(path, rate, true)


static func _wave(path: String, rate: int, is_mono: bool) -> AudioStreamWAV:
	var packed: AudioStream = load(path)
	var playback: AudioStreamPlayback = packed.instantiate_playback()
	playback.start(0.0)
	var frames: PackedVector2Array = playback.mix_audio(1.0, ceili(packed.get_length() * rate))
	var samples: PackedByteArray = frames.to_byte_array()
	var bytes: PackedByteArray = _head(samples.size(), rate)
	bytes.append_array(samples)
	return AudioStreamWAV.load_from_buffer(bytes, {"force/mono": is_mono})


static func _head(size: int, rate: int) -> PackedByteArray:
	var head: PackedByteArray = PackedByteArray()
	head.resize(HEAD_BYTES)
	for at: int in 4:
		head[at] = "RIFF".unicode_at(at)
		head[at + 8] = "WAVE".unicode_at(at)
		head[at + 12] = "fmt ".unicode_at(at)
		head[at + 36] = "data".unicode_at(at)
	head.encode_u32(4, HEAD_BYTES - 8 + size)
	head.encode_u32(16, 16)
	# Floats, left and right.
	head.encode_u16(20, 3)
	head.encode_u16(22, 2)
	head.encode_u32(24, rate)
	head.encode_u32(28, rate * FRAME_BYTES)
	head.encode_u16(32, FRAME_BYTES)
	head.encode_u16(34, 32)
	head.encode_u32(40, size)
	return head
