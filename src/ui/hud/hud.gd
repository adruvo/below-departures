class_name Hud
extends Control
## Everything that lies over the running airport. Holds the panels and their places; what
## buttons mean is decided by the game.

const EDGE: float = 20.0
const MENU_WIDTH: float = 60.0

var purse: PursePanel = PursePanel.new()
var power: PowerGauge = PowerGauge.new()
var clock: ClockPanel = ClockPanel.new()
var board: DeparturesBoard = DeparturesBoard.new()
var gates: GateList = GateList.new()
var bar: BuildBar = BuildBar.new()
var part: PartPanel = PartPanel.new()
var blueprints: BlueprintPanel = BlueprintPanel.new()
var radial: RadialMenu = RadialMenu.new()
var hint: HintCard = HintCard.new()
var legend: OverlayLegend = OverlayLegend.new()
var menu_button: Button

var _airport: Airport
var _right: VBoxContainer
var _top: HBoxContainer
var _beside_menu: Control = Control.new()
## Holds the menu button, and keeps the panels below it clear of the clock.
var _head: Control = Control.new()


func set_up(airport: Airport, tool: BuildTool, overlay: FlowOverlay) -> void:
	name = "Hud"
	_airport = airport
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: VBoxContainer = Ui.column(self, 12)
	left.position = Vector2(EDGE, EDGE)
	var purses: HBoxContainer = Ui.row(left)
	purses.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	purses.add_child(purse)
	purses.add_child(power)
	var lists: HBoxContainer = Ui.row(left)
	lists.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lists.add_child(board)
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	board.set_up(airport)
	lists.add_child(gates)
	gates.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	gates.set_up(airport)
	_top = Ui.row(self)
	_dock(_top, Control.PRESET_TOP_WIDE)
	_top.add_child(clock)
	_top.add_child(_beside_menu)
	_beside_menu.custom_minimum_size.x = MENU_WIDTH
	_beside_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right = Ui.column(self, 12)
	_dock(_right, Control.PRESET_TOP_RIGHT)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.add_child(_head)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button = Ui.button(_head, "", &"ToolButton")
	menu_button.icon = Ui.icon("menu")
	menu_button.expand_icon = true
	menu_button.custom_minimum_size = Vector2(MENU_WIDTH, MENU_WIDTH)
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.add_child(legend)
	legend.size_flags_horizontal = Control.SIZE_SHRINK_END
	legend.set_up(airport, overlay)
	_right.add_child(part)
	part.size_flags_horizontal = Control.SIZE_SHRINK_END
	part.set_up(airport, tool)
	_right.add_child(blueprints)
	blueprints.set_up(airport)
	blueprints.size_flags_horizontal = Control.SIZE_SHRINK_END
	var bottom: VBoxContainer = Ui.column(self, 14)
	_dock(bottom, Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_child(hint)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(bar)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.set_up(airport, tool)
	var cursor: CursorLabel = CursorLabel.new()
	add_child(cursor)
	cursor.set_up(airport, tool, self)
	add_child(radial)
	board.folded.connect(_place_clock)
	board.folded.connect(gates.close)
	board.gate_wanted.connect(gates.toggle)
	gates.chosen.connect(_on_gate_chosen)
	clock.resized.connect(_place_clock)


func refresh() -> void:
	purse.show_books(_airport.sim.books(), Fields.whole(_airport.map, "goal"))
	power.show_power(_airport.sim.power())
	bar.refresh()
	if _airport.is_day():
		gates.close()
	_place_clock()


func _on_gate_chosen(flight: int, stand: int) -> void:
	var command: Dictionary = {"do": "move_flight", "flight": flight, "stand": stand}
	if _airport.order(command).is_empty():
		board.refresh()
		Audio.play_sfx(&"place")
	else:
		Audio.play_ui(&"ui_error")


## The middle of the picture is for the clock. When the board or the power gauge need it, the clock
## stands beside the menu, and the panels on the right begin below it.
func _place_clock() -> void:
	var is_centered: bool = _airport.is_day() and not power.visible and board.is_folded()
	_head.custom_minimum_size.y = MENU_WIDTH if is_centered else maxf(MENU_WIDTH, clock.size.y)
	_beside_menu.visible = not is_centered
	_top.alignment = (BoxContainer.ALIGNMENT_CENTER if is_centered else BoxContainer.ALIGNMENT_END)


## Whether a panel that takes the focus of a pad is open.
func has_open_panel() -> bool:
	return part.visible or blueprints.visible or radial.visible or gates.visible


## Where panels lie over the airport.
func covered() -> Array[Rect2]:
	var places: Array[Rect2] = []
	for panel: Control in panels():
		if panel.is_visible_in_tree():
			places.append(panel.get_global_rect())
	return places


## Everything that may lie over the airport, open or not.
func panels() -> Array[Control]:
	return [purse, power, clock, board, gates, menu_button, legend, part, blueprints, hint, bar]


static func _dock(control: Control, preset: Control.LayoutPreset) -> void:
	control.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(EDGE))
