class_name SignView
extends Node3D
## Signs that float over the machine: rules of diverters, and a warning over parts that cannot
## work as they stand.

const NEAR: float = 26.0
const WARNING_HEIGHT: float = 1.25
const CHECK_SECONDS: float = 0.5

var _airport: Airport
var _signs: Array[RuleSign] = []
var _warnings: Dictionary[Vector2i, Sprite3D] = {}
var _until_check: float = 0.0
var _age: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport


func rebuild() -> void:
	for sign: RuleSign in _signs:
		sign.queue_free()
	_signs.clear()
	for spec: Dictionary in _airport.sim.signs():
		var sign: RuleSign = RuleSign.create(_airport, spec)
		add_child(sign)
		_signs.append(sign)
	_check()


func follow(camera: Camera3D, distance: float, delta: float) -> void:
	_age += delta
	_until_check -= delta
	if _until_check <= 0.0:
		_check()
	var size: float = clampf(distance / NEAR, 0.85, 3.2)
	for sign: RuleSign in _signs:
		sign.face(camera, size)
	var bounce: float = 0.0 if Juice.reduced_motion else absf(sin(_age * 3.0)) * 0.14
	for cell: Vector2i in _warnings:
		_warnings[cell].position.y = WARNING_HEIGHT + size * 0.35 + bounce
		_warnings[cell].scale = Vector3.ONE * size


func _check() -> void:
	_until_check = CHECK_SECONDS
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


func _warning(cell: Vector2i) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = preload("res://assets/icons/warning.svg")
	sprite.pixel_size = 0.009
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.shaded = false
	sprite.render_priority = 4
	sprite.position = Vector3(cell.x + 0.5, WARNING_HEIGHT, cell.y + 0.5)
	add_child(sprite)
	return sprite
