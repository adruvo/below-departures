class_name MenuBoard
extends Control
## The main menu: the name of the game over a departures board, and under it the airport that waits.

signal chosen(id: StringName)

const EDGE: Vector2 = Vector2(96.0, 60.0)
const HEIGHT: float = 44.0
const LEAST_HEIGHT: float = 24.0
const REMARK_CELLS: int = 8
const LEAST_CELLS: int = 17
const ROW_GAP: int = 2
## Of the picture, at most.
const WIDEST: float = 0.94
## What the name and the foot need besides the board.
const AROUND: float = 390.0
const LOW: float = 860.0
const LOW_AROUND: float = 250.0
const TITLE: int = 104
const LOW_TITLE: int = 62
const TITLE_LINES: int = -28

var hints: HintBar = HintBar.new()

var _lines: Array[MenuLine] = []
var _rows: Array[MenuRow] = []
var _frame: VBoxContainer
var _title: Label
var _case: PanelContainer
var _table: VBoxContainer
var _foot: HBoxContainer
var _where: Label
var _version: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame = Ui.column(self, 0)
	_title = Ui.label(_frame, "GAME_TITLE", &"MenuTitle")
	_title.add_theme_constant_override("line_spacing", TITLE_LINES)
	Ui.label(_frame, "GAME_TAGLINE", &"MenuStory")
	Ui.space(_frame, 26.0)
	_case = Ui.panel(_frame, &"MenuCase")
	_case.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_table = Ui.column(_case, ROW_GAP)
	Ui.space(_frame, 22.0)
	_foot = Ui.row(_frame, 14)
	hints.look = &"MenuNote"
	hints.name = "Hints"
	_foot.add_child(hints)
	_where = Ui.label(_foot, "", &"MenuNote", false)
	_where.name = "Where"
	_version = Ui.label(self, "", &"MenuNote", false)


func _ready() -> void:
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	resized.connect(_build)


func show_version(version: String) -> void:
	_version.text = "v%s" % version


## `where` says which airport waits, "" when none does.
func show_lines(lines: Array[MenuLine], where: String) -> void:
	_lines = lines
	_where.text = where
	if is_node_ready():
		_build()


func row_of(id: StringName) -> MenuRow:
	for index: int in _lines.size():
		if _lines[index].id == id:
			return _rows[index]
	return null


func _build() -> void:
	var focused: MenuRow = get_viewport().gui_get_focus_owner() as MenuRow
	var held: int = maxi(_rows.find(focused), 0)
	_rows.clear()
	Ui.clear(_table)
	if _lines.is_empty():
		return
	var is_low: bool = size.y < LOW
	_title.add_theme_font_size_override("font_size", LOW_TITLE if is_low else TITLE)
	_title.text = tr("GAME_TITLE") if is_low else tr("GAME_TITLE").replace(" ", "\n")
	var cells: Vector2i = Vector2i(LEAST_CELLS, REMARK_CELLS)
	for line: MenuLine in _lines:
		cells.x = maxi(cells.x, tr(line.title).length())
		cells.y = maxi(cells.y, tr(line.remark).length() if not line.remark.is_empty() else 0)
	var height: float = _height(cells, LOW_AROUND if is_low else AROUND)
	_add_head(cells, height)
	for line: MenuLine in _lines:
		var row: MenuRow = MenuRow.create(line, cells, height)
		row.pressed.connect(chosen.emit.bind(line.id))
		_table.add_child(row)
		_rows.append(row)
		row.show_line(line)
	if focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED:
		UiOverlay.focus(_rows[mini(held, _rows.size() - 1)])
	_place.call_deferred()


## As high as the letters can be, so that all lines and the longest one fit.
func _height(cells: Vector2i, around: float) -> float:
	var height: float = HEIGHT
	var rows: int = _lines.size() + 1
	while height > LEAST_HEIGHT:
		var is_wide: bool = MenuRow.width_of(cells, height) > size.x * WIDEST - EDGE.x
		var is_high: bool = rows * (height + 2.0 * MenuRow.EDGE + ROW_GAP) > size.y - around
		if not is_wide and not is_high:
			break
		height -= 1.0
	return height


func _add_head(cells: Vector2i, height: float) -> void:
	var small: float = roundf(height * MenuRow.SMALL)
	var head: HBoxContainer = Ui.row(_table, 0)
	Ui.space(head, 0.0)
	(head.get_child(0) as Control).custom_minimum_size.x = MenuRow.EDGE
	var time: Label = Ui.label(head, "MENU_LEAVES", &"CaseTiny")
	time.custom_minimum_size.x = FlapText.width_of(MenuRow.TIME_CELLS, small) + MenuRow.GAP
	var to: Label = Ui.label(head, "MENU_TO", &"CaseTiny")
	to.custom_minimum_size.x = FlapText.width_of(cells.x, height)
	var remark: Label = Ui.label(head, "MENU_REMARK", &"CaseTiny")
	remark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _place() -> void:
	_frame.reset_size()
	var edge: Vector2 = Vector2(minf(EDGE.x, size.x * 0.05), 0.0)
	edge.y = clampf((size.y - _frame.size.y) * 0.5, 8.0, EDGE.y)
	_frame.position = edge.round()
	_version.reset_size()
	_version.position = size - _version.size - Vector2(24.0, 18.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_build()
