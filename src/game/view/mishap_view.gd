class_name MishapView
extends Node3D
## Says in the picture what went wrong with a bag, at the place where it happened.

const REASONS: PackedStringArray = ["too_wide", "broken", "upset", "incident", "burst"]
const SECONDS: float = 3.0
const HEIGHT: float = 1.4
const RISE: float = 0.9
const LETTERS: float = 0.42
## Grows with the distance of the camera, so that it stays readable.
const READING_DISTANCE: float = 24.0
const MOST: int = 12


class Words:
	extends Label3D
	var age: float = 0.0
	var cell: Vector2i
	var floor_height: float = HEIGHT


var _shown: Array[Words] = []


func handle(event: Dictionary) -> void:
	if str(event["type"]) not in ["harmed", "lost"]:
		return
	var reason: String = str(event["reason"])
	# What was harmed on the way was told there, not again at the plane.
	var is_told: bool = event["type"] == "lost" and reason in ["broken", "upset"]
	if REASONS.has(reason) and not is_told:
		_say(tr(RuleText.LOSS_KEYS[reason]), Fields.cell(event))


func follow(camera: Camera3D, distance: float, delta: float) -> void:
	for words: Words in _shown.duplicate():
		words.age += delta
		if words.age >= SECONDS:
			_shown.erase(words)
			words.queue_free()
			continue
		var share: float = words.age / SECONDS
		var size: float = maxf(1.0, distance / READING_DISTANCE) * minf(1.0, words.age * 8.0 + 0.2)
		words.basis = camera.global_basis.scaled(Vector3.ONE * size)
		words.position.y = words.floor_height + RISE * share
		words.modulate.a = clampf((1.0 - share) * 3.0, 0.0, 1.0)


func shown_count() -> int:
	return _shown.size()


func clear() -> void:
	for words: Words in _shown:
		words.queue_free()
	_shown.clear()


## At one place new words do not come before the last ones are gone.
func _say(text: String, cell: Vector2i) -> void:
	var is_said: bool = _shown.any(func(other: Words) -> bool: return other.cell == cell)
	if is_said or _shown.size() >= MOST:
		return
	var words: Words = Words.new()
	Prop.style(words, text, LETTERS, Palette.ACCENT)
	words.outline_size = 36
	words.outline_modulate = Color(0.05, 0.04, 0.03)
	words.no_depth_test = true
	words.cell = cell
	words.position = Vector3(cell.x + 0.5, HEIGHT, cell.y + 0.5)
	add_child(words)
	_shown.append(words)
