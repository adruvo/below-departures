class_name Hud
extends AirportUi
## Everything that lies over the running airport. Holds the panels and their places; what
## buttons mean is decided by the game.
##
## From top to bottom: a row with money and clock, the lists at both sides, a hint, the tools. Each
## of them is drawn smaller when there is too little room, so nothing ever leaves the picture.

const EDGE: int = 16
const MENU_WIDTH: float = 60.0
## The share of the width that the lists on the left may take.
const LEFT_SHARE: float = 0.6

var purse: PursePanel = PursePanel.new()
var power: PowerGauge = PowerGauge.new()
var clock: ClockPanel = ClockPanel.new()
var bar: BuildBar = BuildBar.new()
var tip: PartTip = PartTip.new()
var radial: RadialMenu = RadialMenu.new()
var menu_button: Button

var _airport: Airport
var _middle: Control = Control.new()


func set_up(airport: Airport, tool: BuildTool) -> void:
	name = "Hud"
	_airport = airport
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows: VBoxContainer = Ui.column(self, 12)
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, EDGE)
	_add_top(_row_box(rows))
	rows.add_child(_middle)
	_middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_middle.resized.connect(_share_room)
	_add_left()
	_add_right()
	_row_box(rows).add_child(hint)
	_row_box(rows).add_child(bar)
	bar.set_up(airport, tool)
	add_child(tip)
	tip.set_up(airport)
	bar.pointed.connect(tip.show_for)
	var cursor: CursorLabel = CursorLabel.new()
	add_child(cursor)
	cursor.set_up(airport, tool, self)
	add_child(radial)


func refresh() -> void:
	purse.show_books(_airport.sim.books(), Fields.whole(_airport.map, "goal"))
	show_now()
	bar.refresh()
	if _airport.is_day():
		gates.close()


## What changes with every moment of the day.
func show_now() -> void:
	power.show_fuse(_airport.sim.fuse(), _airport.is_day())


## Money on the left, clock and menu always in the right corner.
func _add_top(parent: FitBox) -> void:
	parent.fills_width = true
	var row: HBoxContainer = Ui.row(parent)
	row.add_child(purse)
	row.add_child(power)
	for panel: Control in [purse, power]:
		panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var between: Control = Control.new()
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(between)
	row.add_child(clock)
	menu_button = Ui.button(row, "", &"ToolButton")
	menu_button.icon = Ui.icon("menu")
	menu_button.expand_icon = true
	menu_button.custom_minimum_size = Vector2(MENU_WIDTH, MENU_WIDTH)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	menu_button.focus_mode = Control.FOCUS_NONE


func _add_left() -> void:
	var lists: HBoxContainer = Ui.row(_side(Vector2.ZERO, 0.0, LEFT_SHARE))
	lists.add_child(board)
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lists.add_child(gates)
	gates.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _add_right() -> void:
	var panels_there: VBoxContainer = Ui.column(_side(Vector2(1.0, 0.0), LEFT_SHARE, 1.0), 12)
	for panel: Control in [legend, part, blueprints]:
		panels_there.add_child(panel)
		panel.size_flags_horizontal = Control.SIZE_SHRINK_END


## A box at one side of the middle, from one share of its width to another.
func _side(align: Vector2, from: float, to: float) -> FitBox:
	var box: FitBox = FitBox.new()
	box.align = align
	_middle.add_child(box)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.anchor_left = from
	box.anchor_right = to
	return box


func _share_room() -> void:
	board.room = _middle.size.y


static func _row_box(parent: Control) -> FitBox:
	var box: FitBox = FitBox.new()
	box.takes_height = true
	parent.add_child(box)
	return box


func button_of(kind: String) -> Control:
	return bar.button_of(kind)


func tool_button(icon: String) -> BaseButton:
	return bar.button_of_tool(icon)


func open_button() -> BaseButton:
	return clock.open_button()


func contracts_button() -> BaseButton:
	return purse.contracts_button()


func speed_button(level: int) -> BaseButton:
	return clock.speed_button(level)


func is_choosing() -> bool:
	return radial.visible


## Everything that may lie over the airport, open or not.
func panels() -> Array[Control]:
	return [purse, power, clock, board, gates, menu_button, legend, part, blueprints, hint, bar]
