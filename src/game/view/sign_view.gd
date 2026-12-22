class_name SignView
extends Node3D
## Signs that float over the machine: rules of diverters, and a warning over parts that cannot
## work as they stand. Neighbours with the same rule share one sign, and flights that have left
## are not on it any more.

const NEAR: float = 30.0
const LARGEST: float = 2.1
## From here a sign says nothing any more, it only covers the picture.
const FAR_AWAY: float = 220.0
## Parts with the same rule that are this close share a sign.
const TOGETHER: float = 2.3
const WARNING_HEIGHT: float = 1.25
const CHECK_SECONDS: float = 0.5


class Cluster:
	var rule: Dictionary
	var places: PackedVector3Array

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
var _warnings: Dictionary[Vector2i, Sprite3D] = {}
## Holds all warnings: they bounce together.
var _bouncing: Node3D = Node3D.new()
var _until_check: float = 0.0
var _age: float = 0.0
var _gone: Array[int] = []
## How large warnings are for this camera.
var _size: float = 1.0


func set_up(airport: Airport) -> void:
	_airport = airport
	add_child(_bouncing)


func rebuild() -> void:
	for sign: FloatingSign in _signs:
		sign.queue_free()
	_signs.clear()
	_gone = _flights_gone()
	for cell: Vector2i in _warnings:
		_warnings[cell].visible = Floors.of(cell) == floor
	for cluster: Cluster in _clusters():
		var sign: RuleSign = RuleSign.create(_airport, cluster.rule, cluster.middle())
		add_child(sign)
		_signs.append(sign)
	_check()


func shown() -> Array[FloatingSign]:
	return _signs if visible else [] as Array[FloatingSign]


func follow(distance: float, delta: float) -> void:
	_age += delta
	visible = is_wanted and distance < FAR_AWAY
	if not visible:
		return
	_until_check -= delta
	if _until_check <= 0.0:
		_check()
	var size: float = clampf(distance / NEAR, 0.75, LARGEST)
	_bouncing.position.y = 0.0 if Juice.reduced_motion else absf(sin(_age * 3.0)) * 0.14
	if size != _size:
		_size = size
		for cell: Vector2i in _warnings:
			_fit(cell)


## The farther away the camera, the larger a warning and the higher it hangs.
func _fit(cell: Vector2i) -> void:
	_warnings[cell].position.y = Floors.level(cell) + WARNING_HEIGHT + _size * 0.35
	_warnings[cell].scale = Vector3.ONE * _size


func _check() -> void:
	_until_check = CHECK_SECONDS
	if _flights_gone() != _gone:
		rebuild()
		return
	var advice: PackedInt32Array = _airport.sim.advice()
	var found: Dictionary[Vector2i, bool] = {}
	for index: int in range(0, advice.size(), 3):
		found[Vector2i(advice[index], advice[index + 1])] = true
	for cell: Vector2i in _warnings.keys():
		if not found.has(cell):
			_warnings[cell].queue_free()
			_warnings.erase(cell)
	for cell: Vector2i in found:
		if not _warnings.has(cell):
			_warnings[cell] = _warning(cell)
			_fit(cell)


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
	for flight: Dictionary in _airport.sim.flights():
		if flight["phase"] == "gone":
			gone.append(Fields.whole(flight, "id"))
	return gone


func _warning(cell: Vector2i) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = preload("res://assets/icons/warning.svg")
	sprite.pixel_size = 0.009
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.shaded = false
	sprite.render_priority = 4
	sprite.position = Floors.spot(cell, WARNING_HEIGHT)
	sprite.visible = Floors.of(cell) == floor
	_bouncing.add_child(sprite)
	return sprite
