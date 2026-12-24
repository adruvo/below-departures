class_name SignView
extends Node3D
## Signs that float over the machine: the rules of diverters. Neighbours with the same rule share
## one sign, and flights that have left are not on it any more.

## From here a sign says nothing any more, it only covers the picture.
const FAR_AWAY: float = 220.0
## Parts with the same rule that are this close share a sign.
const TOGETHER: float = 2.3
const CHECK_SECONDS: float = 0.5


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
var _until_check: float = 0.0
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
	_gone = _flights_gone()
	for cluster: Cluster in _clusters():
		var sign: RuleSign = RuleSign.create(_airport, cluster.rule, cluster.middle())
		sign.stands_for = cluster.cell
		add_child(sign)
		_signs.append(sign)


func shown() -> Array[FloatingSign]:
	return _signs if visible else [] as Array[FloatingSign]


func follow(distance: float, delta: float) -> void:
	visible = is_wanted and distance < FAR_AWAY
	if not visible:
		return
	_until_check -= delta
	if _until_check <= 0.0:
		_check()


func _check() -> void:
	_until_check = CHECK_SECONDS
	if _flights_gone() != _gone:
		rebuild()


func _clusters() -> Array[Cluster]:
	var clusters: Array[Cluster] = []
	for spec: Dictionary in _airport.sim.signs():
		var rule: Dictionary = _still_true(RuleText.rule_of(spec))
		if rule.is_empty() or Floors.of(Fields.cell(spec)) != floor:
			continue
		var at: Vector3 = Floors.spot(Fields.cell(spec))
		var home: Cluster = null
		for cluster: Cluster in clusters:
			if cluster.rule == rule and rule.get("by", "none") != "none" and cluster.touches(at):
				home = cluster
		if home == null:
			home = Cluster.new()
			home.rule = rule
			home.cell = Fields.cell(spec)
			clusters.append(home)
		home.places.append(at)
	return clusters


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
	for flight: Dictionary in _airport.flights():
		if flight["phase"] == "gone":
			gone.append(Fields.whole(flight, "id"))
	return gone
