class_name MishapView
extends Node3D
## Says in the picture what went wrong with a bag, at the place where it happened. The same thing
## close by is not said again, it is counted.

const REASONS: PackedStringArray = ["too_wide", "broken", "upset", "incident", "burst"]
## The same for the whole building, where most of the power went.
const FUSE: String = "FUSE_BLOWN"
const SECONDS: float = 3.0
const HEIGHT: float = 1.6
const PLATE: float = 0.6
const LETTERS: float = 0.34
const READING_DISTANCE: float = 26.0
const MOST: int = 12
## Fields between two places that count as the same one.
const TOGETHER: float = 7.0
## How long it takes to appear and to leave.
const TURN_SECONDS: float = 0.18


class Words:
	extends FloatingSign
	var age: float = 0.0
	var cell: Vector2i
	var reason: String
	var count: int = 0

	func _init(what: String, at: Vector2i) -> void:
		super()
		reason = what
		cell = at
		reading_distance = READING_DISTANCE
		comes_and_goes = true
		_home = Floors.spot(at, HEIGHT)

	## Once more, at about the same place.
	func add_one() -> void:
		count += 1
		age = minf(age, TURN_SECONDS)
		for child: Node in get_children():
			child.free()
		var text: String = tr(FUSE if reason == FUSE else str(RuleText.LOSS_KEYS[reason]))
		if count > 1:
			text += " x%d" % count
		add_word(text, PLATE, LETTERS, Palette.TEXT, Palette.BACKGROUND_DEEP)


var _shown: Array[FloatingSign] = []


func handle(event: Dictionary) -> void:
	if event["type"] == "day_started":
		_clear()
	if event["type"] == "fuse_blown":
		_say(FUSE, Fields.cell(event))
	if str(event["type"]) not in ["harmed", "lost"]:
		return
	var reason: String = str(event["reason"])
	# What was harmed on the way was told there, not again at the plane.
	var is_told: bool = event["type"] == "lost" and reason in ["broken", "upset"]
	if REASONS.has(reason) and not is_told:
		_say(reason, Fields.cell(event))


func age(delta: float) -> void:
	for words: Words in _shown.duplicate():
		words.age += delta
		var left: float = SECONDS - words.age
		words.share = clampf(minf(words.age, left) / TURN_SECONDS, 0.0, 1.0)
		if left <= 0.0:
			_shown.erase(words)
			words.queue_free()


func shown() -> Array[FloatingSign]:
	return _shown


func _clear() -> void:
	for words: Words in _shown:
		words.queue_free()
	_shown.clear()


func _say(reason: String, cell: Vector2i) -> void:
	for words: Words in _shown:
		var is_near: bool = Vector2(words.cell).distance_to(cell) <= TOGETHER
		if words.reason == reason and is_near:
			words.add_one()
			return
	if _shown.size() >= MOST:
		return
	var words: Words = Words.new(reason, cell)
	words.add_one()
	add_child(words)
	_shown.append(words)
