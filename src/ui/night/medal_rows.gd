class_name MedalRows
extends RefCounted
## The three medals of an airport: what was earned, today's value and the next step.

const KEYS: PackedStringArray = ["on_time", "compact", "energy"]
const TITLES: PackedStringArray = ["MEDAL_ON_TIME", "MEDAL_COMPACT", "MEDAL_ENERGY"]
const COLORS: PackedStringArray = ["3a3f49", "c98a55", "c9d2dc", "ffc72c"]
const GOLD: int = 3


## One line per medal with the value of the day and what the next level asks for.
static func add_progress(parent: Control, airport: Airport, report: Dictionary) -> void:
	var limits: Dictionary = Fields.group(airport.map, "medals")
	for index: int in KEYS.size():
		var key: String = KEYS[index]
		var value: float = Fields.number(report, key)
		var steps: Array = Fields.list(limits, key)
		var level: int = Fields.list(report, "levels")[index]
		var row: HBoxContainer = Ui.row(parent, 10)
		_medal(row, level, 34.0)
		var title: Label = Ui.label(row, TITLES[index], &"BodyLabel")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.tooltip_text = TITLES[index] + "_TIP"
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		Ui.label(row, _number(key, value), &"MonoLabel", false)
		if level < GOLD:
			_add_next(parent, key, level + 1, steps)


## What the next medal asks for, in a line of its own.
static func _add_next(parent: Control, key: String, level: int, steps: Array) -> void:
	var words: Dictionary = {
		"medal": TranslationServer.translate("MEDAL_LEVEL_%d" % level),
		"goal": _number(key, Fields.number({"goal": steps[level - 1]}, "goal")),
	}
	var text: String = "MEDAL_NEXT_LESS" if key == "energy" else "MEDAL_NEXT"
	var line: String = TranslationServer.translate(text).format(words)
	var next: Label = Ui.label(parent, line, &"TinyLabel", false)
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## The best medals so far, side by side.
static func add_earned(parent: Control, levels: PackedInt32Array) -> void:
	var row: HBoxContainer = Ui.row(parent, 8)
	for index: int in levels.size():
		_medal(row, levels[index], 40.0)


static func _medal(parent: Control, level: int, size: float) -> void:
	Ui.picture(parent, Ui.icon("medal"), size).modulate = Color(COLORS[level])


## On time is a share in thousandths, the others are plain numbers.
static func _number(key: String, value: float) -> String:
	return "%.1f%%" % (value / 10.0) if key == "on_time" else str(int(value))
