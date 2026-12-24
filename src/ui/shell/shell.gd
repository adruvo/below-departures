class_name Shell
extends Control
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
var plan: PlanBoard
var part: PartLabel = PartLabel.new()
var blueprints: BlueprintPanel = BlueprintPanel.new()
var hint: HintCard = HintCard.new()
## Somebody waits for an answer.
var call: CallCard = CallCard.new()
var legend: OverlayLegend = OverlayLegend.new()
## What the airlines of today wish, and how far it is.
var wishes: WishBoard = WishBoard.new()

var _port: Port
var _right: FitBox = FitBox.new()
var _is_stale: bool = true
var _is_back: bool = false
var _coming: Tween
var _tied: TiedNotes


func set_up(port: Port) -> void:
	name = "Shell"
	_port = port
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_right)
	_right.align = Vector2(1.0, 0.0)
	var panels_there: VBoxContainer = Ui.column(_right, 12)
	for panel: Control in [call, wishes, legend, blueprints]:
		panel.size_flags_horizontal = Control.SIZE_SHRINK_END
		panels_there.add_child(panel)
	plan = PlanBoard.new(port)
	_tied = TiedNotes.new(self, port.stage)
	add_child(_tied.line)
	add_child(_tied.arrow)
	for piece: Control in [
		purse,
		power,
		rail,
		clock,
		note,
		plan,
		plan.chooser,
		part,
		chips,
		case,
		case.drawer,
		table,
		hint
	]:
		add_child(piece)
		piece.minimum_size_changed.connect(_make_stale)
		piece.visibility_changed.connect(_make_stale)
	# The first look says whether it is day.
	rail.visible = false
	plan.visible = false
	add_child(tip)
	add_child(cursor)
	add_child(plan.carry)
	add_child(wheel)
	_set_up_pieces()
	plan.changed_size.connect(_make_stale)
	part.set_up(_port)
	part.resized_itself.connect(_make_stale)
	part.visibility_changed.connect(_tied.choose_side)
	resized.connect(_make_stale)
	port.read.changed.connect(_on_changed)
	_arrange()


func refresh() -> void:
	_port.read.look_at_all()


## Once a frame.
func advance(delta: float) -> void:
	_port.read.look(delta)
	clock.advance()
	call.advance()
	var is_day: bool = _port.read.clock.is_day
	if rail.visible != is_day or plan.visible == is_day:
		rail.visible = is_day
		plan.visible = not is_day
		table.close()
		_make_stale()
	if _is_stale:
		_arrange()
	_tied.advance()


## Opens the whole board, or closes it.
func toggle_board() -> void:
	if table.visible:
		table.close()
	elif _port.read.clock.is_day:
		case.close_drawer()
		table.open(_room_below(SIDE_TOP))
		_arrange()
	elif InputHints.device == InputGlyphs.Device.GAMEPAD and not plan.is_ancestor_of(_focused()):
		plan.focus_first()
	else:
		plan.toggle_fold()


func _focused() -> Node:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused if focused != null else self


## Where a part is taken from, null while it is locked. Hints point at it.
func button_of(kind: String) -> Control:
	return case.tile_with(kind)


## A tool that is not a part, by the name of its icon.
func tool_button(icon: String) -> BaseButton:
	return chips.chip(icon)


func open_button() -> BaseButton:
	return clock.open_button()


func contracts_button() -> BaseButton:
	return purse


func speed_button(level: int) -> BaseButton:
	return clock.speed_button(level)


func pause_button() -> BaseButton:
	return clock.pause_button()


## A page lies over the hall. What cannot be used meanwhile is not shown.
func step_back(is_back: bool) -> void:
	if is_back == _is_back:
		return
	_is_back = is_back
	if _coming != null:
		_coming.kill()
		_coming = null
	if is_back:
		case.close_drawer()
		modulate.a = 0.0
	else:
		_coming = Juice.fade_in(self, Tokens.CALM_TIME)


## Whether the wheel has all input for itself.
func is_choosing() -> bool:
	return wheel.visible


## Whether a panel that takes the focus of a pad is open.
func has_open_panel() -> bool:
	return part.visible or blueprints.visible or plan.chooser.visible or is_choosing()


## Where panels lie over the airport.
func covered() -> Array[Rect2]:
	var places: Array[Rect2] = []
	if _is_back:
		return places
	for panel: Control in panels():
		if panel.is_visible_in_tree():
			places.append(panel.get_global_rect())
	return places


## Everything that may lie over the airport, open or not.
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
		plan,
		plan.chooser,
		call,
		wishes,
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
	call.set_up(_port)
	legend.set_up(_port)
	wishes.set_up(_port)
	blueprints.set_up(_port.read.plans)
	cursor.set_up(_port)
	cursor.panels = covered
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
	_arrange_plan(top + Clipboard.CLIP, bottom)
	_tied.arrange_part(SIDE_TOP, bottom)
	var right: float = size.x - Tokens.EDGE
	if part.visible and part.position.x > size.x * 0.5:
		right = part.position.x - GAP
	_right.position = Vector2(right - size.x * 0.4, SIDE_TOP)
	_right.size = Vector2(size.x * 0.4, bottom - SIDE_TOP)
	if table.visible:
		table.fit(_room_below(SIDE_TOP))
		var most: float = size.x - table.size.x - Tokens.EDGE
		table.position = Vector2(clampf(rail.position.x, 0.0, maxf(most, 0.0)), SIDE_TOP - 6.0)
	note.set_aside([case.drawer, table, part].any(_is_over_note))


## The slip with the gates lies beside the line it is about.
func _arrange_plan(top: float, bottom: float) -> void:
	if not plan.visible:
		return
	plan.room = bottom - top
	plan.position = Vector2(Tokens.EDGE + 6.0, top)
	var chooser: GateChooser = plan.chooser
	if chooser.visible:
		var line: PlanLine = plan.line_of(chooser.flight.index)
		var at: float = line.get_global_rect().get_center().y - global_position.y
		var most: float = bottom - chooser.size.y
		chooser.position = Vector2(
			plan.position.x + plan.size.x + GAP,
			clampf(at - chooser.size.y * 0.5, minf(SIDE_TOP, most), most)
		)


func _is_over_note(panel: Control) -> bool:
	var place: Rect2 = Rect2(note.position, note.size)
	return panel.visible and place.intersects(Rect2(panel.position, panel.size))
