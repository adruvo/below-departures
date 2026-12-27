class_name SignView
extends Node3D
## Signs that float over the machine: the rules of diverters, what hold bars wait for
## and what towers hand out first.
## Neighbours with the same rule share one sign, and flights that have left are not on it any more.

## From here a sign says nothing any more, it only covers the picture.
const FAR_AWAY: float = 220.0
## Parts with the same rule that are this close share a sign.
const TOGETHER: float = 2.3


class Cluster:
	var rule: Dictionary
	var places: PackedVector3Array
	## The first part with this rule.
	var cell: Vector2i

	func middle() -> Vector3:
		var sum: Vector3 = Vector3.ZERO
		for place: Vector3 in places:
			sum += place
		return sum / places.size()

	func touches(place: Vector3) -> bool:
		for mine: Vector3 in places:
			if mine.distance_to(place) <= TOGETHER:
				return true
		return false


## Off in the menu, where nobody reads rules.
var is_wanted: bool = true
## The floor whose signs are on show.
var floor: int = 0:
	set(value):
		floor = value
		rebuild()

var _airport: Airport
var _signs: Array[FloatingSign] = []
## The same by what they say and where.
var _said: Dictionary[int, FloatingSign] = {}
var _turn: Turn = Turn.take()
var _gone: Array[int] = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _airport != null:
		rebuild.call_deferred()


func set_up(airport: Airport) -> void:
	_airport = airport


func rebuild() -> void:
	for sign: FloatingSign in _signs:
		sign.queue_free()
	_signs.clear()
	_said.clear()
	_gone = _flights_gone()
	_say_again()


## Only signs that say something else than before are made anew: a big airport has a hundred.
func _say_again() -> void:
	var said: Dictionary[int, FloatingSign] = {}
	for cluster: Cluster in _clusters():
		var key: int = hash([cluster.rule, cluster.cell, cluster.middle()])
		var sign: FloatingSign = _said.get(key)
		if sign == null:
			sign = RuleSign.create(_airport, cluster.rule, cluster.middle())
			sign.stands_for = cluster.cell
			add_child(sign)
		said[key] = sign
	for key: int in _said:
		if not said.has(key):
			_said[key].queue_free()
	_said = said
	_signs.assign(said.values())


func shown() -> Array[FloatingSign]:
	return _signs if visible else [] as Array[FloatingSign]


func follow(distance: float, delta: float) -> void:
	visible = is_wanted and distance < FAR_AWAY
	if not visible:
		return
	if _turn.is_due(delta):
		_check()


func _check() -> void:
	var gone: Array[int] = _flights_gone()
	if gone != _gone:
		_gone = gone
		_say_again()


func _clusters() -> Array[Cluster]:
	var clusters: Array[Cluster] = []
	for spec: Dictionary in _airport.sim.signs():
		var rule: Dictionary = _still_true(_said_by(spec))
		if rule.is_empty() or Floors.of(Fields.cell(spec)) != floor:
			continue
		var at: Vector3 = Floors.spot(Fields.cell(spec))
		var home: Cluster = null
		for cluster: Cluster in clusters:
			if cluster.rule == rule and _says_something(rule) and cluster.touches(at):
				home = cluster
		if home == null:
			home = Cluster.new()
			home.rule = rule
			home.cell = Fields.cell(spec)
			clusters.append(home)
		home.places.append(at)
	return clusters


func _says_something(rule: Dictionary) -> bool:
	return not rule.has("by") or rule["by"] != "none" or RuleText.is_when_full(rule)


## What a part says: its rule, what it waits for, or its order.
func _said_by(spec: Dictionary) -> Dictionary:
	var rule: Dictionary = RuleText.rule_of(spec)
	return spec["config"] if rule.is_empty() and spec["config"] is Dictionary else rule


## The rule without flights that have left. Empty when nothing is left to say.
func _still_true(rule: Dictionary) -> Dictionary:
	if rule.get("by", "none") != "flight":
		return rule
	var coming: Array = Fields.list(rule, "flights").filter(
		func(flight: int) -> bool: return not _gone.has(flight)
	)
	if coming.is_empty():
		return {}
	var short: Dictionary = rule.duplicate()
	short["flights"] = coming
	return short


func _flights_gone() -> Array[int]:
	var gone: Array[int] = []
	gone.assign(range(_airport.flight_defs.size()))
	for flight: Dictionary in _airport.flights():
		if flight["phase"] != "gone":
			gone.erase(Fields.whole(flight, "id"))
	return gone
