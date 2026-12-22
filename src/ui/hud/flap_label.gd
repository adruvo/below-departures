class_name FlapLabel
extends Control
## Letters that turn like the ones on an old departures board. Every letter runs through the
## alphabet until it shows the right one.

signal flapped

const LETTERS: String = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:-./%"
const FLAPS_PER_SECOND: float = 42.0
const GAP: float = 2.0
const RUN: int = 9

var color: Color = Palette.TEXT:
	set(value):
		color = value
		queue_redraw()

var _cells: int
var _size: Vector2
var _target: String = ""
var _shown: PackedInt32Array = PackedInt32Array()
var _clock: float = 0.0
var _font: Font
var _font_size: int


static func create(cells: int, height: float) -> FlapLabel:
	var flaps: FlapLabel = FlapLabel.new()
	flaps._cells = cells
	flaps._size = Vector2(roundf(height * 0.6), height)
	flaps._font_size = int(height * 0.7)
	flaps._shown.resize(cells)
	flaps.custom_minimum_size = Vector2(cells * (flaps._size.x + GAP), height)
	flaps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flaps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return flaps


func _ready() -> void:
	_font = get_theme_font(&"font", &"MonoLabel")
	set_process(false)


func show_text(text: String) -> void:
	var plain: String = _plain(text.to_upper())
	if plain == _target:
		return
	_target = plain
	if Juice.reduced_motion or not is_inside_tree():
		for index: int in _cells:
			_shown[index] = _goal(index)
		queue_redraw()
		return
	for index: int in _cells:
		# Far letters start close enough to be done soon.
		var way: int = posmod(_goal(index) - _shown[index], LETTERS.length())
		if way > RUN:
			_shown[index] = posmod(_goal(index) - RUN + index % 4, LETTERS.length())
	set_process(true)


func shown_text() -> String:
	return _target


func _process(delta: float) -> void:
	_clock += delta * FLAPS_PER_SECOND
	if _clock < 1.0:
		return
	_clock = 0.0
	var done: bool = true
	for index: int in _cells:
		if _shown[index] != _goal(index):
			_shown[index] = (_shown[index] + 1) % LETTERS.length()
			done = false
	flapped.emit()
	queue_redraw()
	if done:
		set_process(false)


func _draw() -> void:
	var ascent: float = _font.get_ascent(_font_size)
	var baseline: float = (_size.y + ascent - _font.get_descent(_font_size)) * 0.5
	for index: int in _cells:
		var box: Rect2 = Rect2(Vector2(index * (_size.x + GAP), 0.0), _size)
		draw_rect(box, Palette.SURFACE_RAISED)
		draw_rect(Rect2(box.position, Vector2(_size.x, _size.y * 0.5)), Color(1.0, 1.0, 1.0, 0.045))
		var letter: String = LETTERS[_shown[index]]
		var width: float = (
			_font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
		)
		var at: Vector2 = Vector2(box.position.x + (_size.x - width) * 0.5, baseline)
		draw_string(_font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, color)
		var middle: float = _size.y * 0.5
		draw_line(
			Vector2(box.position.x, middle),
			Vector2(box.end.x, middle),
			Palette.BACKGROUND_DEEP,
			1.5
		)


func _goal(index: int) -> int:
	return LETTERS.find(_target[index]) if index < _target.length() else 0


## The board has no accents, like the real ones.
static func _plain(text: String) -> String:
	const FROM: String = "ÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽ"
	const TO: String = "AACDEILLNOORSTUYZ"
	var result: String = ""
	for letter: String in text:
		var index: int = FROM.find(letter)
		var plain: String = TO[index] if index >= 0 else letter
		result += plain if LETTERS.contains(plain) else " "
	return result
