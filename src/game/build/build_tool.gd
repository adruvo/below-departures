class_name BuildTool
extends RefCounted
## What the player's hand does on the floor: which tool it holds, what would be built where it
## points, and the orders that come out of it. Knows nothing about mice, pads or drawing.

signal changed
## An order was carried out. `parts` are the new ones.
signal built(parts: Array, money: int)
signal removed(count: int, money: int)
signal refused(problem: String)
## Diverters that were just built know already who leaves there.
signal rules_filled(parts: Array)
## The part in the hand has no other side.
signal flip_refused
## The player pointed at something to look at it. An empty part closes the panel.
signal selected(part: Dictionary)
## An area was copied and is in the hand now.
signal copied(parts: Array)

## The player pointed at land that is for sale.
signal land_pressed(parcel: int)

enum Mode { SELECT, PART, ERASE, COPY, PASTE }

## Parts with a side that can be changed.
const WITH_SIDE: PackedStringArray = [
	"crossing", "diverter", "scanner", "big_scanner", "sorter_track", "sorter_exit"
]

const NOWHERE: Vector2i = Vector2i(-1000, -1000)

var mode: Mode = Mode.SELECT
## Name of the part in the hand, "" for the other tools.
var kind: String = ""
var dir: int = 0
var mirror: bool = false
var cell: Vector2i = NOWHERE
var is_dragging: bool = false

## The parts that would be built now.
var plan: Array = []
## Cells of old parts that make room for them.
var gone: Array = []
## Fields that would be cleared or copied now.
var area: Rect2i = Rect2i()
var problem: String = ""
## What the belt meets where it was to go on. It ends in front of it.
var stop: String = ""
## Old belts that would lead somewhere else afterwards.
var turns: Array[Vector2i] = []
var cost: int = 0
## The sign under the pointer, null when there is none or something is in the hand.
var sign: FloatingSign
## Whether a new diverter gets the rule that follows from where it leads.
var fills_rules: bool = true

var _airport: Airport
var _start: Vector2i = NOWHERE
## The fields the pointer was on since the press.
var _trail: Array[Vector2i] = []
## The last bend of a drag goes the other way round.
var _is_bend_turned: bool = false
## The player chose the side of the part in the hand, so it does not look for one on its own.
var _is_side_chosen: bool = false
var _stamp: Array = []
## The part of the sign that was clicked last.
var _sign_cell: Vector2i = NOWHERE
var _stamp_anchor: Vector2i
var _turns: int = 0


func _init(airport: Airport) -> void:
	_airport = airport
	airport.books_changed.connect(_plan)


func take_part(new_kind: String) -> void:
	_take(Mode.PART)
	kind = new_kind
	_plan()


func take_eraser() -> void:
	_take(Mode.ERASE)
	_plan()


func toggle_eraser() -> void:
	if mode == Mode.ERASE:
		put_away()
	else:
		take_eraser()


func take_copier() -> void:
	_take(Mode.COPY)
	_plan()


## Puts parts in the hand, copied just now or from a blueprint.
func take_stamp(parts: Array) -> void:
	if parts.is_empty():
		return
	_take(Mode.PASTE)
	_stamp = parts
	var bounds: Rect2i = bounds_of(parts)
	_stamp_anchor = Floors.on(home_floor(parts), bounds.position + bounds.size / 2)
	_plan()


func put_away() -> void:
	_take(Mode.SELECT)
	_plan()


## Lets go of a drag, or of the tool when nothing is being dragged.
func cancel() -> void:
	if is_dragging:
		is_dragging = false
		_plan()
	elif mode == Mode.SELECT:
		_sign_cell = NOWHERE
		selected.emit({})
	else:
		put_away()


func rotate(by: int = 1) -> void:
	dir = posmod(dir + by, 4)
	_turns = posmod(_turns + by, 4)
	_is_bend_turned = not _is_bend_turned
	_plan()


func flip() -> void:
	if mode == Mode.PART and not WITH_SIDE.has(kind):
		flip_refused.emit()
		return
	if mode == Mode.PART and PartCatalog.LAY[kind] == PartCatalog.Lay.CLICK and not plan.is_empty():
		# The other side of what is there to be seen.
		var part: Dictionary = plan[0]
		mirror = part.get("mirror", false)
		_is_side_chosen = true
	mirror = not mirror
	_plan()


func point_at(new_cell: Vector2i) -> void:
	if new_cell == cell:
		return
	cell = new_cell
	if is_dragging:
		_trail.append(cell)
	_plan()


## The pointer rests on a sign: it says all it knows, and one sees which machine it means.
func read_sign(new_sign: FloatingSign) -> void:
	if new_sign != sign:
		sign = new_sign
		changed.emit()


## The part the pointer speaks about: the one a sign stands for, else the one below it.
func meant_cell() -> Vector2i:
	return sign.stands_for if is_instance_valid(sign) else cell


func press() -> void:
	match mode:
		Mode.SELECT:
			_sign_cell = NOWHERE
			var parcel: int = _airport.parcel_for_sale(cell)
			var part: Dictionary = _airport.sim.part_at(cell)
			selected.emit(_beside(cell) if part.is_empty() else part)
			if parcel >= 0:
				land_pressed.emit(parcel)
		Mode.PASTE:
			_place()
		Mode.PART when PartCatalog.LAY[kind] == PartCatalog.Lay.CLICK:
			_place()
		_:
			_start = cell
			_trail = [cell]
			_is_bend_turned = false
			is_dragging = true
			_plan()


## Looks at the part a sign speaks about. A second click on the same sign means the field below it.
func look_at_part(at: Vector2i) -> void:
	var is_again: bool = at == _sign_cell
	_sign_cell = NOWHERE if is_again else at
	if is_again:
		press()
	else:
		selected.emit(_airport.sim.part_at(at))


## The box of a diverter or exit stands on the field next to it: a click there means the machine.
func _beside(at: Vector2i) -> Dictionary:
	for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var part: Dictionary = _airport.sim.part_at(at + way)
		if PartCatalog.WITH_RULE.has(str(part.get("kind", ""))):
			return part
	return {}


func release() -> void:
	if not is_dragging:
		return
	is_dragging = false
	match mode:
		Mode.PART:
			_place()
		Mode.ERASE:
			_erase(area)
		Mode.COPY:
			var parts: Array = _airport.sim.parts_in(area)
			if parts.is_empty():
				refused.emit("nothing_there")
			else:
				take_stamp(parts)
				copied.emit(parts)
	_plan()


## Clears the field under the pointer without changing tools.
func erase_here() -> void:
	_erase(Rect2i(cell, Vector2i.ONE))


func undo() -> void:
	_order({"do": "undo"})


func redo() -> void:
	_order({"do": "redo"})


func configure(at: Vector2i, config: Variant) -> bool:
	return _order({"do": "configure", "cell": [at.x, at.y], "config": config})


## The fields around some parts, seen from above.
static func bounds_of(parts: Array) -> Rect2i:
	var first: Dictionary = parts[0]
	var bounds: Rect2i = Rect2i(Floors.flat(Fields.cell(first)), Vector2i.ONE)
	for part: Dictionary in parts:
		var cell: Vector2i = Floors.flat(Fields.cell(part))
		bounds = bounds.expand(cell).expand(cell + Vector2i.ONE)
	return bounds


## The floor that copied parts were on: of the first one that stands on one floor only.
static func home_floor(parts: Array) -> int:
	for part: Dictionary in parts:
		if not PartCatalog.JOINS_FLOORS.has(str(part["kind"])):
			return Floors.of(Fields.cell(part))
	var first: Dictionary = parts[0]
	return Floors.of(Fields.cell(first))


func _take(new_mode: Mode) -> void:
	mode = new_mode
	kind = ""
	is_dragging = false
	_turns = 0
	_is_side_chosen = false
	_stamp = []
	selected.emit({})


func _place() -> void:
	if not problem.is_empty():
		refused.emit(problem)
		return
	if plan.is_empty():
		if cell != NOWHERE:
			refused.emit("in_the_way" if stop.is_empty() else stop)
		return
	var command: Dictionary = _command()
	var money: int = cost
	var parts: Array = plan
	if fills_rules and mode == Mode.PART:
		parts = _airport.sim.with_rules(command, _airport.has_gate_rules())
		command["place"] = parts
	var is_filled: bool = parts != plan
	if _order(command):
		built.emit(parts, money)
		if is_filled:
			rules_filled.emit(parts)


func _command() -> Dictionary:
	return {"do": "edit", "remove": gone, "place": plan}


func _erase(where: Rect2i) -> void:
	var cells: Array = _cells_of(_airport.sim.parts_in(where))
	if cells.is_empty():
		refused.emit("nothing_there" if _airport.sim.part_at(cell).is_empty() else "house")
		return
	var command: Dictionary = {"do": "edit", "remove": cells}
	var money: int = _airport.sim.cost_of(command)
	if _order(command):
		removed.emit(cells.size(), money)


func _order(command: Dictionary) -> bool:
	var answer: String = _airport.order(command)
	if not answer.is_empty():
		refused.emit(answer)
	return answer.is_empty()


## Works out what a click or the end of the drag would do.
func _plan() -> void:
	plan = []
	gone = []
	area = Rect2i()
	problem = ""
	stop = ""
	turns = []
	cost = 0
	if cell != NOWHERE:
		match mode:
			Mode.PART:
				plan = _part_plan()
			Mode.PASTE:
				plan = _airport.sim.plan_copy(_stamp, _stamp_anchor, cell, _turns)
			Mode.ERASE, Mode.COPY:
				var from: Vector2i = _start if is_dragging else cell
				area = Rect2i(from, Vector2i.ZERO).expand(cell)
				area.size += Vector2i.ONE
	if not plan.is_empty():
		var command: Dictionary = _command()
		if problem.is_empty():
			problem = _airport.sim.check(command)
		if kind == "cart_start" and not is_dragging and problem == "no_partner":
			# The way of a cart begins with the first press.
			problem = ""
		cost = _airport.sim.cost_of(command)
	changed.emit()


func _part_plan() -> Array:
	var index: int = PartCatalog.index_of(kind)
	var from: Vector2i = _start if is_dragging else cell
	match PartCatalog.LAY[kind]:
		PartCatalog.Lay.DRAG:
			var fields: Array[Vector2i] = _trail if is_dragging else ([cell] as Array[Vector2i])
			var drag: Dictionary = _airport.sim.plan_drag(index, fields, _is_bend_turned, dir)
			stop = drag["stop"]
			problem = drag["problem"]
			turns.assign(Fields.list(drag, "turns"))
			return Fields.list(drag, "place")
		PartCatalog.Lay.RING:
			var ring: Dictionary = _airport.sim.plan_ring(from, cell, not mirror)
			gone = Fields.list(ring, "remove")
			problem = ring["problem"] if is_dragging else ""
			return Fields.list(ring, "place")
		PartCatalog.Lay.CART:
			return _airport.sim.plan_cart(from, cell, _turns)
	return _airport.sim.plan_machine(index, cell, dir, mirror, _is_side_chosen)


static func _cells_of(parts: Array) -> Array:
	var cells: Array = []
	for part: Dictionary in parts:
		var at: Vector2i = Fields.cell(part)
		cells.append([at.x, at.y])
	return cells
