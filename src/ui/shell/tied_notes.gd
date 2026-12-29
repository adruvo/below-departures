class_name TiedNotes
extends RefCounted
## Places what speaks about a thing on the floor, the label of a part and the note of the day
## shift, and draws the lines that tie them to it.

## Space between a label and the edge of the picture.
const EDGE: float = 60.0
## From the upper edge of a label to what is about its middle.
const MIDDLE: float = 270.0
## Space between a note and everything else.
const AIR: float = 8.0
## So near may the thing come to its note before the note goes away.
const NEAREST: float = 20.0
## An arrow at a thing in a panel ends so far before that panel.
const BEFORE_PANEL: float = 6.0

var line: TieLine = TieLine.new()
var arrow: TieLine = TieLine.new()

var _shell: Shell
var _stage: Stage
var _is_left: bool = false
var _height: float = 0.0
## What the note was about when it got its place.
var _target: Control
var _cell: Vector2i = Floors.NOWHERE
var _size: Vector2
var _is_placed: bool = false


func _init(shell: Shell, stage: Stage) -> void:
	_shell = shell
	_stage = stage
	arrow.has_arrow = true


## Once a frame: the picture may have moved below them.
func advance() -> void:
	_tie_part()
	_place_hint()


## A label lies on the side away from its machine and about as high. It stays there as long as it is
## open, so that its tabs do not run away from the pointer.
func choose_side() -> void:
	if _shell.part.visible:
		var is_room_left: bool = not _shell.plan.visible
		_height = _stage.part_at.y - MIDDLE
		_is_left = _stage.part_at.x > _shell.size.x * 0.5 and is_room_left


func arrange_part(top: float, bottom: float) -> void:
	var part: PartLabel = _shell.part
	part.set_short(_shell.is_tight())
	if not part.visible:
		return
	part.room = bottom - top
	part.reset_size()
	var edge: float = Tokens.EDGE if _shell.is_tight() else EDGE
	var left: float = edge if _is_left else _shell.size.x - part.size.x - edge
	var most: float = maxf(bottom - part.size.y, top)
	part.position = Vector2(left, clampf(_height, top, most))


## The slip with the gates lies beside the line it is about.
func arrange_plan(top: float, bottom: float) -> void:
	var plan: PlanBoard = _shell.plan
	if not plan.visible:
		return
	plan.room = bottom - top
	plan.position = Vector2(Tokens.EDGE + 6.0, top)
	var chooser: GateChooser = plan.chooser
	if chooser.visible:
		var line_of_it: PlanLine = plan.line_of(chooser.flight.index)
		var at: float = line_of_it.get_global_rect().get_center().y - _shell.global_position.y
		var most: float = bottom - chooser.size.y
		var left: float = plan.position.x + plan.size.x + Shell.GAP
		chooser.fit(_shell.size.x - left - Tokens.EDGE)
		chooser.position = Vector2(
			left,
			clampf(at - chooser.size.y * 0.5, minf(Shell.SIDE_TOP, most), most)
		)


## The line runs from the edge of the label that looks at the machine.
func _tie_part() -> void:
	var part: PartLabel = _shell.part
	if not part.visible:
		line.visible = false
		return
	var there: Vector2 = _stage.part_at
	var place: Rect2 = Rect2(part.position, part.size)
	var from: Vector2 = Vector2(
		place.end.x if _is_left else place.position.x,
		clampf(there.y, place.position.y + 80.0, place.end.y - 30.0)
	)
	line.tie(from, there)
	line.visible = not place.grow(AIR).has_point(there)


## A note keeps its place as long as that is free and it speaks about the same thing.
func _place_hint() -> void:
	arrow.visible = false
	var hint: HintCard = _shell.hint
	if not hint.visible:
		_is_placed = false
		return
	var about: Vector2 = _meant_by_hint()
	var is_about_something: bool = about != Vector2.INF
	var picture: Rect2 = Rect2(Vector2.ZERO, _shell.size).grow(-Tokens.EDGE)
	var panels: Array[Rect2] = _panels_but(hint)
	var room: HintPlace = HintPlace.new(picture, panels)
	var place: Rect2 = Rect2(hint.position, hint.size)
	var is_same: bool = hint.target() == _target and hint.cell == _cell and hint.size == _size
	var is_clear: bool = is_same and not place.grow(NEAREST).has_point(about)
	if not (_is_placed and is_clear and room.is_free(place)):
		hint.position = room.anywhere(hint.size)
		if is_about_something:
			var parts: PackedVector2Array = _stage.parts_near.call(about)
			hint.position = room.beside(about, hint.size, parts, hint.position)
	_target = hint.target()
	_cell = hint.cell
	_size = hint.size
	_is_placed = true
	if is_about_something:
		var from: Vector2 = HintPlace.start(Rect2(hint.position, hint.size), about)
		var end: Vector2 = room.end_of_arrow(from, about)
		# What stands in a panel glows, so the arrow does not cross the panel to get there.
		arrow.gap = TieLine.RING if end == about else BEFORE_PANEL
		arrow.tie(from, end)


func _panels_but(note: Control) -> Array[Rect2]:
	var places: Array[Rect2] = []
	for panel: Control in _shell.panels():
		if panel != note and panel.is_visible_in_tree():
			var at: Vector2 = panel.global_position - _shell.global_position
			places.append(Rect2(at, panel.size).grow(AIR))
	return places


func _meant_by_hint() -> Vector2:
	var hint: HintCard = _shell.hint
	var target: Control = hint.target()
	if target != null:
		var there: Rect2 = target.get_global_rect()
		var is_high: bool = there.get_center().y < _shell.size.y * 0.5
		var edge: float = there.end.y if is_high else there.position.y
		return Vector2(there.get_center().x, edge) - _shell.global_position
	return _stage.hint_at if hint.cell != Floors.NOWHERE else Vector2.INF
