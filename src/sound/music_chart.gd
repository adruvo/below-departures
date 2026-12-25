class_name MusicChart
extends RefCounted
## What the game knows about a piece of music: pace, layers, and for every bar the bass and the
## tones that go with it. Written by the script that made the piece, see art/audio/mixdown.py.

const FOLDER: String = "music"
const OCTAVE: int = 12
## Shares of a full airport up to which the first and the second mask are used.
const THIN: float = 0.3
const BUSY: float = 0.65
## Tones of a bar that the machine uses, the best ones.
const BEST: int = 4
## A beat shorter than this is only half of what a foot taps to.
const QUICK_BEAT: float = 0.35


## One bar.
class Bar:
	extends RefCounted
	## Steps of the scale of twelve, 0 is C.
	var bass: int
	var tones: PackedInt32Array

	func _init(from: Array) -> void:
		var low: float = from[1]
		bass = int(low)
		var all: Array = from[2]
		tones = PackedInt32Array(all)


## What may be set over the ground of a night: the bar for which it was written, and how long it is.
class Phrase:
	extends RefCounted
	var bar: int
	var seconds: float

	func _init(from: Array) -> void:
		var first: float = from[0]
		bar = int(first)
		seconds = from[1]


var piece: StringName
var layers: PackedStringArray = PackedStringArray()
## The tones 6 5 2 1 of the tune in the key of the piece; the last one is home.
var gong: PackedInt32Array = PackedInt32Array()
var bars: Array[Bar] = []
## Places in a beat and in a bar, and seconds from one to the next.
var beat_steps: int
var bar_steps: int
var step_seconds: float
## Only at night: the phrases, and after how many bars the chords come again.
var phrases: Array[Phrase] = []
var phrase_bars: int = 0

var _masks: PackedStringArray = PackedStringArray()


static func read(name: StringName) -> MusicChart:
	var from: Dictionary = ContentFiles.parsed("%s/%s.json" % [FOLDER, name])
	var chart: MusicChart = MusicChart.new()
	chart.piece = name
	chart.layers = PackedStringArray(Fields.list(from, "layers"))
	chart.gong = PackedInt32Array(Fields.list(from, "gong"))
	chart._masks = PackedStringArray(Fields.list(from, "masks"))
	chart.beat_steps = Fields.whole(from, "steps")
	chart.bar_steps = Fields.whole(from, "beats") * chart.beat_steps
	chart.step_seconds = 60.0 / Fields.number(from, "tempo") / chart.beat_steps
	for bar: Array in Fields.list(from, "bars"):
		chart.bars.append(Bar.new(bar))
	if from.has("phrases"):
		chart.phrase_bars = Fields.whole(from, "phrase_bars")
		for phrase: Array in Fields.list(from, "phrases"):
			chart.phrases.append(Phrase.new(phrase))
	return chart


## One round of the piece.
func seconds() -> float:
	return bars.size() * bar_seconds()


func bar_seconds() -> float:
	return bar_steps * step_seconds


## What a foot taps to: a beat, or two of them where they are quick, as in seven eighths.
func pulse_seconds() -> float:
	return _pulse_steps() * step_seconds


## The next step at or after a moment of the piece.
func step_after(moment: float) -> int:
	return ceili(moment / step_seconds - 0.0001)


## Steps go on counting over the end of a round.
func bar_at(step: int) -> Bar:
	return bars[posmod(floori(float(step) / bar_steps), bars.size())]


func is_first_of_bar(step: int) -> bool:
	return posmod(step, bar_steps) == 0


## Whether voices of the machine may speak at a step, by how full the airport is.
func is_open(step: int, share: float) -> bool:
	var mask: String = _masks[0 if share < THIN else 1 if share < BUSY else 2]
	return mask[posmod(step, bar_steps)] == "x"


## Steps between two tones of the gong: three quarters of a pulse, or two thirds in a swing.
func gong_steps() -> int:
	return floori(_pulse_steps() * 0.75)


func _pulse_steps() -> int:
	return beat_steps * (2 if beat_steps * step_seconds < QUICK_BEAT else 1)


## The tone with this name that lies next to a note.
static func near(tone: int, about: int) -> int:
	var above: int = posmod(tone - about, OCTAVE)
	return about + (above if above <= OCTAVE / 2 else above - OCTAVE)
