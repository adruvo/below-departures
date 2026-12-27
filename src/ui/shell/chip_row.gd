class_name ChipRow
extends HBoxContainer
## The round buttons beside the tool case: what the hand can do besides building, and the pictures
## that answer a question.

## The pointer rests on a chip, or on none: null.
signal pointed(chip: Button)

const SIDE: float = 46.0
## The tray below them reaches so far out: over a busy hall round buttons get lost.
const TRAY: float = 6.0

## Name of the icon: text and action.
const CHIPS: Dictionary[String, Array] = {
	"erase": ["TOOL_ERASE", &"remove"],
	"copy": ["TOOL_COPY", &"copy_area"],
	"blueprint": ["TOOL_BLUEPRINTS", &"show_blueprints"],
	"undo": ["TOOL_UNDO", &"undo"],
	"redo": ["TOOL_REDO", &"redo"],
	"heat": ["TOOL_HEAT", &"show_heat"],
	"late": ["TOOL_LATE", &"show_late"],
	"floors": ["TOOL_FLOORS", &"show_floor"],
	"works": ["TOOL_WORKS", &"show_works"],
	"shelf": ["TOOL_SHELF", &"show_shelf"],
	"shift": ["TOOL_SHIFT", &"show_shift"],
	"show_me": ["TOOL_ADVICE", &"show_advice"],
}

var _port: Port
var _chips: Dictionary[String, Button] = {}
## So many people on shift can still be called today.
var _badge: Badge


func set_up(port: Port) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 7)
	var stage: Stage = port.stage
	_add("erase", port.hand.toggle.bind(Hand.ERASE))
	_add("copy", port.hand.toggle.bind(Hand.COPY))
	_add("blueprint", port.open.bind(&"blueprints"))
	_add("undo", port.hand.undo_wanted.emit)
	_add("redo", port.hand.redo_wanted.emit)
	_add("heat", stage.overlay_wanted.emit.bind(Stage.HEAT))
	_add("late", stage.overlay_wanted.emit.bind(Stage.LATE))
	if stage.floors > 1:
		_add("floors", stage.floor_wanted.emit)
	_add("works", port.open.bind(&"works"))
	if port.read.shelf.is_there():
		_add("shelf", port.open.bind(&"shelf"))
	_add("shift", port.open.bind(&"shift"))
	_badge = Badge.new()
	_chips["shift"].add_child(_badge)
	_add("show_me", port.open.bind(&"advice"))
	port.hand.changed.connect(_show_state)
	stage.changed.connect(_show_state)
	port.read.changed.connect(_on_changed)
	_show_state()
	_on_changed(AirportReader.MACHINE)
	_on_changed(AirportReader.TILL)


func _draw() -> void:
	var tray: Rect2 = Rect2(Vector2.ZERO, size).grow(TRAY)
	draw_style_box(get_theme_stylebox(&"panel", &"CaseBar"), tray)


## By the name of its icon, null when it is not there.
func chip(name: String) -> Button:
	return _chips.get(name)


func text_of(chip_button: Button) -> String:
	return CHIPS[_chips.find_key(chip_button)][0]


func action_of(chip_button: Button) -> StringName:
	return CHIPS[_chips.find_key(chip_button)][1]


func _add(name: String, action: Callable) -> void:
	var button: Button = Ui.button(self, "", &"RoundButton", action)
	button.custom_minimum_size = Vector2(SIDE, SIDE)
	button.icon = Ui.icon(name)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.accessibility_name = CHIPS[name][0]
	# What it shows comes from the game, a press only asks for it.
	button.pressed.connect(_show_state)
	button.mouse_entered.connect(pointed.emit.bind(button))
	button.mouse_exited.connect(pointed.emit.bind(null))
	_chips[name] = button


func _show_state() -> void:
	var stage: Stage = _port.stage
	var lit: Dictionary[String, bool] = {
		"erase": _port.hand.tool == Hand.ERASE,
		"copy": _port.hand.tool == Hand.COPY,
		"heat": stage.overlay == Stage.HEAT,
		"late": stage.overlay == Stage.LATE,
		"floors": stage.floor > 0,
	}
	for name: String in _chips:
		var is_lit: bool = lit.get(name, false)
		_chips[name].set_pressed_no_signal(is_lit)


func _on_changed(what: StringName) -> void:
	if what == AirportReader.TILL:
		var is_day: bool = _port.read.clock.is_day
		# Nobody builds while planes wait.
		_chips["works"].visible = _port.read.till.has_works and not is_day
		_chips["shift"].visible = _port.read.shift.is_there()
		_badge.count = _port.read.shift.waiting()
		# Everything is read for it, and by day the money changes with every bag.
		if not is_day:
			_chips["show_me"].visible = _port.read.reports.has_advice()
	if what == AirportReader.MACHINE:
		_chips["undo"].disabled = not _port.read.machine.can_undo
		_chips["redo"].disabled = not _port.read.machine.can_redo
		for name: String in ["undo", "redo"]:
			_chips[name].self_modulate.a = 0.55 if _chips[name].disabled else 1.0
