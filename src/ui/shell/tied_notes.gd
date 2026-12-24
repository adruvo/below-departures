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

var line: TieLine = TieLine.new()
var arrow: TieLine = TieLine.new()

var _shell: Shell
var _stage: Stage
var _is_left: bool = false
var _height: float = 0.0
## What the note was about when it got its place.
var _about: Vector2 = Vector2.INF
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


## A note keeps its place as long as that is free and the thing has not come below it.
func _place_hint() -> void:
	arrow.visible = false
	var hint: HintCard = _shell.hint
	if not hint.visible:
		_is_placed = false
		return
	var about: Vector2 = _meant_by_hint()
	var is_about_something: bool = about != Vector2.INF
	var panels: Array[Rect2] = _panels_but(hint)
	var picture: Rect2 = Rect2(Vector2.ZERO, _shell.size).grow(-Tokens.EDGE)
	var place: Rect2 = Rect2(hint.position, hint.size)
	var may_stay: bool = _is_placed and (_about == Vector2.INF) != is_about_something
	may_stay = may_stay and not place.grow(NEAREST).has_point(about)
	if not (may_stay and HintPlace.is_free(place, picture, panels)):
		hint.position = HintPlace.anywhere(hint.size, picture, panels)
		if is_about_something:
			hint.position = HintPlace.beside(about, hint.size, picture, panels, hint.position)
	_about = about
	_is_placed = true
	if is_about_something:
		place = Rect2(hint.position, hint.size)
		arrow.tie(about.clamp(place.position, place.end), about)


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
		return Vector2(there.get_center().x, there.position.y) - _shell.global_position
	return _stage.hint_at if hint.cell != Floors.NOWHERE else Vector2.INF
