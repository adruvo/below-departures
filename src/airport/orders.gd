class_name Orders
extends RefCounted
## Everything a player can tell an airport to do, and the only place where orders are put together.
## Each one gives back why it was refused, `&""` when it was done; its twin `can_...` only asks.

## The way round when a part is turned.
const DIRS: PackedStringArray = ["east", "south", "west", "north"]

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


func open_day() -> StringName:
	return _give({"do": "open_day"})


## Sends a flight to another gate, both by their places in the airport file.
func move_flight(flight: int, gate: int) -> StringName:
	return _give(_move(flight, gate))


func can_move_flight(flight: int, gate: int) -> StringName:
	return _ask(_move(flight, gate))


func buy_land(parcel: int) -> StringName:
	return _give({"do": "buy_parcel", "parcel": parcel})


func set_rule(cell: Vector2i, rule: SortRule) -> StringName:
	return _configure(cell, {"rule": rule.to_fields()})


## The side of a merge or splitter that goes first, "" for taking turns.
func set_first(cell: Vector2i, side: String) -> StringName:
	var first: Variant = null if side.is_empty() else side
	return _configure(cell, {"first": first})


## How many seconds before their gate opens a store lets its bags go.
func set_lead(cell: Vector2i, seconds: int) -> StringName:
	return _configure(cell, TowerOrder.read(_config_of(cell)).to_config(seconds))


## Which bags of a flight a tower hands out first.
func set_order(cell: Vector2i, order: TowerOrder) -> StringName:
	return _configure(cell, order.to_config(TowerOrder.lead_of(_config_of(cell))))


## What a hold bar waits for.
func set_hold(cell: Vector2i, hold: HoldNow) -> StringName:
	return _configure(cell, {"hold": hold.to_fields()})


## Turns a part to the other side of its belt, and one without another side by a quarter.
func flip(cell: Vector2i) -> StringName:
	var part: Dictionary = _airport.sim.part_at(cell)
	var turned: Dictionary = {}
	for field: String in ["kind", "cell", "dir", "mirror", "config"]:
		turned[field] = part[field]
	if PartCatalog.has_trait(str(part["kind"]), PartCatalog.MIRROR):
		turned["mirror"] = not Fields.flag(part, "mirror")
	else:
		var next: int = (DIRS.find(str(part["dir"])) + 1) % DIRS.size()
		turned["dir"] = DIRS[next]
	return _give({"do": "edit", "place": [turned]})


## Gives a spare stamp back to the town for money.
func trade_stamp() -> StringName:
	return _give({"do": "trade_stamp"})


func remove(cell: Vector2i) -> StringName:
	return _give({"do": "edit", "remove": [[cell.x, cell.y]]})


## `person` is who gets it when two want the same.
func sign_contract(id: String, person: String = "") -> StringName:
	if person.is_empty():
		return _give({"do": "sign_contract", "contract": id})
	return _give({"do": "sign_for", "contract": id, "person": person})


func refuse(id: String) -> StringName:
	return _give({"do": "refuse", "contract": id})


## The next card of the calendar in spite of a bad day.
func hear_news() -> StringName:
	return _give({"do": "hear_news"})


## Somebody gets back what lay on the shelf.
func give_back(keepsake: String) -> StringName:
	return _give({"do": "give_back", "keepsake": keepsake})


func can_hear_news() -> StringName:
	return _ask({"do": "hear_news"})


## A stamp buys a group of parts, by its place in the airport file.
func unlock(group: int) -> StringName:
	return _give({"do": "unlock", "group": group})


func build(work: String) -> StringName:
	return _give({"do": "build", "work": work})


## What the money is meant for from now on.
func save_for(work: String) -> StringName:
	return _give({"do": "save_for", "work": work})


func can_build(work: String) -> StringName:
	return _ask({"do": "build", "work": work})


## The colours of the house, 0 for the bare ones.
func paint(livery: int) -> StringName:
	return _give({"do": "paint", "livery": livery})


## All that stands in front of the desks from now on, see [HallBook].
func set_upstairs(stalls: Array) -> StringName:
	return _give({"do": "upstairs", "stalls": stalls})


## Whoever stays gets a little more to do every day.
func stay_open() -> StringName:
	return _give({"do": "stay_open"})


func can_stay_open() -> StringName:
	return _ask({"do": "stay_open"})


## What somebody who waits is told, see [CallBook].
func decide(incident: String, choice: String) -> StringName:
	return _give({"do": "decide", "incident": incident, "choice": choice})


## Who stands in the hall tomorrow.
func choose_shift(people: PackedStringArray) -> StringName:
	return _give({"do": "shift", "people": Array(people)})


## Calls somebody on shift to a place that `pointed` of the simulation has named.
func send(person: String, pointed: Dictionary) -> StringName:
	var command: Dictionary = {"do": "decide", "incident": person, "choice": "go"}
	for whom: String in ["flight", "hall", "cell"]:
		if pointed.get(whom) != null:
			command[whom] = pointed[whom]
	return _give(command)


func undo() -> StringName:
	return _give({"do": "undo"})


func redo() -> StringName:
	return _give({"do": "redo"})


## The text for a refusal.
static func words(refusal: StringName) -> String:
	return "ERROR_" + String(refusal).to_upper()


static func _move(flight: int, gate: int) -> Dictionary:
	return {"do": "move_flight", "flight": flight, "stand": gate}


func _config_of(cell: Vector2i) -> Dictionary:
	var config: Variant = _airport.sim.part_at(cell).get("config")
	return config if config is Dictionary else {}


func _configure(cell: Vector2i, config: Dictionary) -> StringName:
	return _give({"do": "configure", "cell": [cell.x, cell.y], "config": config})


func _give(command: Dictionary) -> StringName:
	return StringName(_airport.order(command))


func _ask(command: Dictionary) -> StringName:
	return StringName(_airport.sim.check(command))
