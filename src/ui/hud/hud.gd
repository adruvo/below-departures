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
	left.add_child(board)
	board.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	board.set_up(airport)
	_top = Ui.row(self)
	_dock(_top, Control.PRESET_TOP_WIDE)
	_top.add_child(clock)
	_top.add_child(_beside_menu)
	_beside_menu.custom_minimum_size.x = MENU_WIDTH
	_beside_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right = Ui.column(self, 12)
	_dock(_right, Control.PRESET_TOP_RIGHT)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu_button = Ui.button(_right, "", &"ToolButton")
	menu_button.icon = Ui.icon("menu")
	menu_button.expand_icon = true
	menu_button.custom_minimum_size = Vector2(MENU_WIDTH, MENU_WIDTH)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu_button.focus_mode = Control.FOCUS_NONE
	_right.add_child(legend)
	legend.size_flags_horizontal = Control.SIZE_SHRINK_END
	legend.set_up(overlay)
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
	cursor.set_up(tool)
	add_child(radial)


func refresh() -> void:
	purse.show_books(_airport.sim.books(), Fields.whole(_airport.map, "goal"))
	power.show_power(_airport.sim.power())
	bar.refresh()
	# At night the board needs more room, and so does the power gauge: the clock moves out of the way.
	var is_centered: bool = _airport.is_day() and not power.visible
	_beside_menu.visible = not is_centered
	_top.alignment = (BoxContainer.ALIGNMENT_CENTER if is_centered else BoxContainer.ALIGNMENT_END)


## Whether a panel that takes the focus of a pad is open.
func has_open_panel() -> bool:
	return part.visible or blueprints.visible or radial.visible


static func _dock(control: Control, preset: Control.LayoutPreset) -> void:
	control.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(EDGE))
