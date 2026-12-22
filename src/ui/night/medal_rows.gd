class_name MedalRows
extends RefCounted
## The three medals of an airport: what was earned, today's value and the next step.

const KEYS: PackedStringArray = ["on_time", "compact", "energy"]
const TITLES: PackedStringArray = ["MEDAL_ON_TIME", "MEDAL_COMPACT", "MEDAL_ENERGY"]
const COLORS: PackedStringArray = ["3a3f49", "c98a55", "c9d2dc", "ffc72c"]
const GOLD: int = 3


## The level of a value: 0 without a medal, 3 is gold. Less energy is better.
static func level_of(key: String, value: float, steps: Array) -> int:
	var level: int = 0
	for step: float in steps:
		var is_reached: bool = value <= step if key == "energy" else value >= step
		level += 1 if is_reached else 0
	return level


## One line per medal with the value of the day and what the next level asks for.
static func add_progress(parent: Control, airport: Airport, report: Dictionary) -> void:
	var limits: Dictionary = Fields.group(airport.map, "medals")
	for index: int in KEYS.size():
		var key: String = KEYS[index]
		var value: float = Fields.number(report, key)
		var steps: Array = Fields.list(limits, key)
		var level: int = level_of(key, value, steps)
		var row: HBoxContainer = Ui.row(parent, 10)
		_medal(row, level, 34.0)
		var title: Label = Ui.label(row, TITLES[index], &"BodyLabel")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.tooltip_text = TITLES[index] + "_TIP"
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		Ui.label(row, _number(key, value), &"MonoLabel", false)
		if level < GOLD:
			var goal: float = steps[level]
			var next: Label = Ui.label(row, "> " + _number(key, goal), &"MonoLabel", false)
			next.add_theme_color_override("font_color", Color(COLORS[level + 1]))
			_medal(row, level + 1, 24.0)


## The best medals so far, side by side.
static func add_earned(parent: Control, levels: PackedInt32Array) -> void:
	var row: HBoxContainer = Ui.row(parent, 8)
	for index: int in levels.size():
		_medal(row, levels[index], 36.0)
		Ui.label(row, TITLES[index], &"DimLabel")


static func _medal(parent: Control, level: int, size: float) -> void:
	Ui.picture(parent, Ui.icon("medal"), size).modulate = Color(COLORS[level])


## On time is a share in thousandths, the others are plain numbers.
static func _number(key: String, value: float) -> String:
	return "%.1f%%" % (value / 10.0) if key == "on_time" else str(int(value))
