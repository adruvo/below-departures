class_name Shell
extends AirportUi
## The interface over the running airport. Everything lies at the edges: purse, rail and clock at
## the top, the tool case at the bottom, one note in the corner. The middle belongs to the hall.
##
## The places are worked out here from the width there is, not by containers: only the shell knows
## that the rail gets what purse and clock leave, and where the note finds room.

## Below this width there is only room for what is needed most.
const TIGHT: float = 1600.0
const TOP: float = 14.0
const BOTTOM: float = 16.0
const GAP: float = 14.0
## Panels at the sides begin under the rail.
const SIDE_TOP: float = 96.0

static var is_on: bool = false

var purse: PurseTag = PurseTag.new()
var power: PowerStrip = PowerStrip.new()
var rail: FlightRail = FlightRail.new()
var clock: ClockCase = ClockCase.new()
var note: TroubleNoteCard = TroubleNoteCard.new()
var case: ToolCase = ToolCase.new()
var chips: ChipRow = ChipRow.new()
var table: FlightTable = FlightTable.new()
var wheel: ToolWheel = ToolWheel.new()
var tip: TipCase = TipCase.new()
var cursor: CursorNote = CursorNote.new()

var _port: Port
var _left: FitBox = FitBox.new()
var _right: FitBox = FitBox.new()
var _hint_box: FitBox = FitBox.new()
var _is_stale: bool = true


## While it grows beside the old interface: `--shell`, or a test that says so.
static func is_wanted() -> bool:
	return is_on or OS.get_cmdline_user_args().has("--shell")


func set_up(port: Port) -> void:
	name = "Shell"
	_port = port
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left)
	_left.align = Vector2.ZERO
	var lists: HBoxContainer = Ui.row(_left)
	add_child(_right)
	_right.align = Vector2(1.0, 0.0)
	var panels_there: VBoxContainer = Ui.column(_right, 12)
	add_child(_hint_box)
	_hint_box.align = Vector2(0.5, 1.0)
	_hint_box.add_child(hint)
	for list: Control in [board, gates]:
		list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		lists.add_child(list)
	for panel: Control in [legend, part, blueprints]:
		panel.size_flags_horizontal = Control.SIZE_SHRINK_END
		panels_there.add_child(panel)
	for piece: Control in [purse, power, rail, clock, note, chips, case, case.drawer, table]:
		add_child(piece)
		piece.minimum_size_changed.connect(_make_stale)
		piece.visibility_changed.connect(_make_stale)
	# The night has the old board, the first look says whether it is day.
	rail.visible = false
	add_child(tip)
	add_child(cursor)
	add_child(wheel)
	_set_up_pieces()
	resized.connect(_make_stale)
	hint.visibility_changed.connect(_make_stale)
	port.read.changed.connect(_on_changed)
	_arrange()


func refresh() -> void:
	_port.read.look_at_all()


## Once a frame.
func advance(delta: float) -> void:
	_port.read.look(delta)
	clock.advance()
	var is_day: bool = _port.read.clock.is_day
	if rail.visible != is_day:
		rail.visible = is_day
		board.visible = not is_day
		table.close()
		_make_stale()
	if _is_stale:
		_arrange()


## Opens the whole board, or closes it.
func toggle_board() -> void:
	if table.visible:
		table.close()
	elif _port.read.clock.is_day:
		case.close_drawer()
		table.open(_room_below(SIDE_TOP))
		_arrange()
	else:
		board.set_folded(not board.is_folded())


func button_of(kind: String) -> Control:
	return case.tile_with(kind)


func tool_button(icon: String) -> BaseButton:
	return chips.chip(icon)


func open_button() -> BaseButton:
	return clock.open_button()


func contracts_button() -> BaseButton:
	return purse


func speed_button(level: int) -> BaseButton:
	return clock.speed_button(level)


func is_choosing() -> bool:
	return wheel.visible


func panels() -> Array[Control]:
	return [
		purse,
		power,
		rail,
		clock,
		note,
		case,
		case.drawer,
		chips,
		table,
		board,
		gates,
		legend,
		part,
		blueprints,
		hint
	]


func is_tight() -> bool:
	return size.x < TIGHT


func _set_up_pieces() -> void:
	purse.set_up(_port)
	power.set_up(_port)
	rail.set_up(_port)
	clock.set_up(_port)
	note.set_up(_port)
	case.set_up(_port)
	chips.set_up(_port)
	table.set_up(_port)
	wheel.set_up(_port)
	wheel.visibility_changed.connect(_on_wheel_turned)
	cursor.set_up(_port)
	cursor.is_covered = func(at: Vector2) -> bool:
		return covered().any(func(place: Rect2) -> bool: return place.has_point(at))
	rail.board_pressed.connect(toggle_board)
	case.pointed.connect(tip.show_part)
	case.drawer_moved.connect(_make_stale)
	chips.pointed.connect(_on_chip_pointed)


func _on_wheel_turned() -> void:
	case.set_aside(wheel.visible)
	chips.visible = not wheel.visible


func _on_chip_pointed(chip: Button) -> void:
	if chip == null:
		tip.show_part(null)
	else:
		tip.show_chip(chip, chips.text_of(chip), chips.action_of(chip))


func _on_changed(what: StringName) -> void:
	if what == AirportReader.TILL or what == AirportReader.WORRIES:
		_make_stale()


func _make_stale() -> void:
	_is_stale = true


func _room_below(top: float) -> float:
	return size.y - top - BOTTOM - ToolTile.IN_BAR.y - 2.0 * Tokens.GAP_SMALL - GAP


func _arrange() -> void:
	_is_stale = false
	var is_small: bool = is_tight()
	purse.set_short(is_small)
	clock.set_short(is_small)
	purse.position = Vector2(Tokens.EDGE, TOP)
	power.reset_size()
	power.position = Vector2(Tokens.EDGE, TOP + PurseTag.HEIGHT + 8.0)
	clock.reset_size()
	clock.position = Vector2(size.x - Tokens.EDGE - clock.size.x, TOP)
	rail.position = Vector2(purse.position.x + purse.size.x + GAP, 0.0)
	rail.room = clock.position.x - rail.position.x - GAP
	_arrange_bottom()
	_arrange_sides()


## The case and its chips in the middle, or as far to the right as the note needs it. They stay
## there when it comes and goes. Without room for both the note lies over them.
func _arrange_bottom() -> void:
	case.reset_size()
	chips.reset_size()
	var width: float = case.size.x + GAP + chips.size.x
	var left: float = maxf((size.x - width) * 0.5, Tokens.EDGE)
	var beside: float = Tokens.EDGE + TroubleNoteCard.WIDTH + GAP
	var has_place: bool = beside + width + Tokens.EDGE <= size.x
	if has_place:
		left = maxf(left, beside)
	note.set_short(not has_place)
	var bottom: float = size.y - BOTTOM
	case.position = Vector2(left, bottom - case.size.y)
	chips.position = Vector2(left + width - chips.size.x, bottom - 4.0 - chips.size.y)
	var under: float = size.y - 24.0 if has_place else case.position.y - GAP
	note.position = Vector2(Tokens.EDGE, under - note.size.y)
	var drawer: ToolDrawer = case.drawer
	if drawer.visible:
		drawer.reset_size()
		var tile: Rect2 = case.tile_of(drawer.group.id).get_global_rect()
		var most: float = size.x - Tokens.EDGE - drawer.size.x
		var at: float = tile.get_center().x - global_position.x - drawer.size.x * 0.5
		drawer.position = Vector2(clampf(at, case.position.x, most), 0.0)
		drawer.position.y = case.position.y - 10.0 - drawer.size.y


func _arrange_sides() -> void:
	var top: float = SIDE_TOP
	if power.visible:
		top = power.position.y + power.size.y + GAP
	var bottom: float = case.position.y - GAP
	_put(_left, Rect2(Tokens.EDGE, top, size.x * 0.6, bottom - top))
	board.room = bottom - top
	_put(_right, Rect2(size.x * 0.55, SIDE_TOP, size.x * 0.45 - Tokens.EDGE, bottom - SIDE_TOP))
	if case.drawer.visible:
		bottom = case.drawer.position.y - GAP
	var is_over_note: bool = note.visible and note.position.y < case.position.y - GAP
	var side: float = note.size.x + Tokens.EDGE + GAP if is_over_note else Tokens.EDGE
	_put(_hint_box, Rect2(side, bottom - 200.0, size.x - side - Tokens.EDGE, 200.0))
	if table.visible:
		table.fit(_room_below(SIDE_TOP))
		var most: float = size.x - table.size.x - Tokens.EDGE
		table.position = Vector2(clampf(rail.position.x, 0.0, maxf(most, 0.0)), SIDE_TOP - 6.0)
	note.set_aside(_is_over_note(case.drawer) or _is_over_note(table))


func _is_over_note(panel: Control) -> bool:
	var place: Rect2 = Rect2(note.position, note.size)
	return panel.visible and place.intersects(Rect2(panel.position, panel.size))


static func _put(control: Control, place: Rect2) -> void:
	control.position = place.position
	control.size = place.size
