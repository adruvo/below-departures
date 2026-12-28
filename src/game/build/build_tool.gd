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
## The player pointed at an opening that bags come out of.
signal hall_pressed(hall: int)

enum Mode { SELECT, PART, ERASE, COPY, PASTE }

const NOWHERE: Vector2i = Vector2i(-1000, -1000)
const IN_THE_WAY: String = "in_the_way"

## Asked first about a field that is pressed with an empty hand: true when it was an answer.
var take_field: Callable = func(_at: Vector2i) -> bool: return false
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
## The field that stops the belt or on which a machine cannot stand, NOWHERE when it is all fine.
var blocked_at: Vector2i = NOWHERE
## Old belts that would lead somewhere else afterwards.
var turns: Array[Vector2i] = []
var cost: int = 0
## The sign under the pointer, null when there is none or something is in the hand.
var sign: FloatingSign
## A key or a pad chose the part.
var is_by_key: bool = false
## Whether a new diverter gets the rule that follows from where it leads.
var fills_rules: bool = true

var _airport: Airport
var _belt: BeltHand = BeltHand.new()
## The player chose the side of the part in the hand, so it does not look for one on its own.
var _is_side_chosen: bool = false
## The player turned it, so it does not look to the belt it touches either.
var _is_dir_chosen: bool = false
var _stamp: Array = []
## The part of the sign that was clicked last.
var _sign_cell: Vector2i = NOWHERE
var _stamp_anchor: Vector2i
var _turns: int = 0


func _init(airport: Airport) -> void:
	_airport = airport
	airport.books_changed.connect(_plan.bind(false))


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
	var bounds: Rect2i = CopiedParts.bounds_of(parts)
	_stamp_anchor = Floors.on(CopiedParts.home_floor(parts), bounds.position + bounds.size / 2)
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
	_is_dir_chosen = true
	_belt.is_turned = not _belt.is_turned
	_plan()


func flip() -> void:
	if mode == Mode.PART and not PartCatalog.has_trait(kind, PartCatalog.MIRROR):
		flip_refused.emit()
		return
	if mode == Mode.PART and PartCatalog.lay_of(kind) == PartCatalog.Lay.CLICK and not plan.is_empty():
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
		_belt.trail.append(cell)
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
			if take_field.call(cell):
				return
			var parcel: int = Land.for_sale(_airport, cell)
			var part: Dictionary = _airport.sim.part_at(cell)
			selected.emit(PartCatalog.box_owner(_airport, cell) if part.is_empty() else part)
			if parcel >= 0:
				land_pressed.emit(parcel)
			elif not part.is_empty() and str(part["kind"]) == "source":
				look_at_hall(cell)
		Mode.PASTE:
			_place()
		Mode.PART when PartCatalog.lay_of(kind) == PartCatalog.Lay.CLICK:
			_place()
		_:
			_belt.begin(cell)
			is_dragging = true
			_plan()


## What the keyboard or the pad points at. Its label takes the keys then.
func open_with_key() -> void:
	is_by_key = true
	press()
	is_by_key = false


func look_at_hall(at: Vector2i) -> void:
	for hall: int in _airport.source_count():
		if _airport.source_cell(hall) == at:
			hall_pressed.emit(hall)


## Looks at the part a sign speaks about. A second click on the same sign means the field below it.
func look_at_part(at: Vector2i) -> void:
	var is_again: bool = at == _sign_cell
	_sign_cell = NOWHERE if is_again else at
	if is_again:
		press()
	elif not take_field.call(at):
		selected.emit(_airport.sim.part_at(at))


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


func _take(new_mode: Mode) -> void:
	mode = new_mode
	kind = ""
	is_dragging = false
	_turns = 0
	_is_side_chosen = false
	_is_dir_chosen = false
	_stamp = []
	selected.emit({})


func _place() -> void:
	var refusal: String = problem
	if refusal.is_empty() and plan.is_empty():
		refusal = IN_THE_WAY if stop.is_empty() else stop
	elif refusal.is_empty() and gone.is_empty() and mode == Mode.PART:
		refusal = "stands_there" if RefusalText.stand_there(_airport, plan) else ""
	if not refusal.is_empty():
		if cell != NOWHERE:
			refused.emit(refusal)
		return
	var command: Dictionary = _command()
	var money: int = cost
	var parts: Array = plan
	if fills_rules and mode == Mode.PART:
		parts = _airport.sim.with_rules(command, _airport.has_gate_rules())
		command["place"] = parts
	var is_filled: bool = parts != plan
	# The order plans the next hand already.
	var drawn: Array[Vector2i] = _belt.trail
	if _order(command):
		_belt.built(parts, drawn)
		built.emit(parts, money)
		if is_filled:
			rules_filled.emit(parts)


func _command() -> Dictionary:
	return {"do": "edit", "remove": gone, "place": plan}


func _erase(where: Rect2i) -> void:
	var cells: Array = _airport.sim.parts_in(where).map(Fields.cell)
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


## Works out what a click or the end of the drag would do. An empty hand has no plan to renew.
func _plan(is_new_hand: bool = true) -> void:
	if mode == Mode.SELECT and not is_new_hand:
		return
	plan = []
	gone = []
	area = Rect2i()
	problem = ""
	stop = ""
	blocked_at = NOWHERE
	turns = []
	cost = 0
	if cell != NOWHERE:
		match mode:
			Mode.PART:
				plan = _part_plan()
			Mode.PASTE:
				plan = _airport.sim.plan_copy(_stamp, _stamp_anchor, cell, _turns)
			Mode.ERASE, Mode.COPY:
				var from: Vector2i = _belt.trail[0] if is_dragging else cell
				area = Rect2i(from, Vector2i.ZERO).expand(cell).grow_individual(0, 0, 1, 1)
	if not plan.is_empty():
		var command: Dictionary = _command()
		if problem.is_empty():
			problem = _airport.sim.check(command)
			if problem == IN_THE_WAY:
				blocked_at = _airport.sim.blocker(command, NOWHERE)
		if kind == "cart_start" and not is_dragging and problem == "no_partner":
			# The way of a cart begins with the first press.
			problem = ""
		cost = _airport.sim.cost_of(command)
	changed.emit()


func _part_plan() -> Array:
	var index: int = PartCatalog.index_of(kind)
	var from: Vector2i = _belt.trail[0] if is_dragging else cell
	match PartCatalog.lay_of(kind):
		PartCatalog.Lay.DRAG:
			var drag: Dictionary = _belt.plan(_airport.sim, index, cell if not is_dragging else NOWHERE, dir)
			stop = drag["stop"]
			blocked_at = drag["stop_at"] if not stop.is_empty() else blocked_at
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
	return _airport.sim.plan_machine(index, cell, dir, mirror, _is_side_chosen, _is_dir_chosen)
