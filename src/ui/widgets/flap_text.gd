class_name FlapText
extends Control
## Letters on flaps, like the ones of an old departures board. Only a letter that is new falls, in
## a few steps, each cell a moment after the one before it. A still one costs nothing.

const LETTERS: String = " AÁÄBCČDĎEÉFGHIÍJKLĹĽMNŇOÓÔPQRŔSŠTŤUÚVWXYÝZŽ0123456789:-./%$+"
## From one figure to another only figures come by, so a clock can be read while it falls.
const FIGURES: String = "0123456789"
const SHAPE: float = 0.64
const LETTER_SHARE: float = 0.78
const GAP: float = 2.0

var ink: Color = Tokens.CREAM:
	set(value):
		if value != ink:
			ink = value
			queue_redraw()
## Aligned to the right, for numbers.
var is_right: bool = false
## Its figures are always a time: a leaf may fall over them, but nothing comes by on the way. It
## would never stop to rattle either.
var is_clock: bool = false

var _cells: int = 0
var _cell: Vector2
var _target: String = ""
var _shown: PackedStringArray = PackedStringArray()
## Seconds until each cell is still, 0 for those that are.
var _left: PackedFloat32Array = PackedFloat32Array()
var _is_moving: bool = false


static func create(cells: int, height: float) -> FlapText:
	var flaps: FlapText = FlapText.new()
	flaps._cells = cells
	flaps._cell = Vector2(roundf(height * SHAPE), height)
	flaps._shown.resize(cells)
	flaps._shown.fill(" ")
	flaps._left.resize(cells)
	flaps.custom_minimum_size = Vector2(width_of(cells, height), height)
	flaps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flaps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaps.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	flaps.set_process(false)
	return flaps


static func width_of(cells: int, height: float) -> float:
	return cells * (roundf(height * SHAPE) + GAP) - GAP


func show_text(text: String) -> void:
	var wanted: String = text.to_upper().left(_cells)
	if wanted == _target:
		return
	_target = wanted
	accessibility_name = text
	var can_move: bool = is_visible_in_tree() and not Juice.reduced_motion
	var wait: float = 0.0
	# A clock that runs faster than leaves fall just shows the time.
	can_move = can_move and not (is_clock and _is_moving)
	for index: int in _cells:
		if not can_move:
			_shown[index] = _goal(index)
			_left[index] = 0.0
		elif _shown[index] != _goal(index):
			if is_clock:
				_shown[index] = _goal(index)
				_left[index] = Tokens.FLAP_TIME
			else:
				_left[index] = wait + _steps(_shown[index], _goal(index)) * Tokens.FLAP_TIME
				wait += Tokens.FLAP_STAGGER
			_is_moving = true
	set_process(_is_moving)
	queue_redraw()


func shown_text() -> String:
	return _target


func is_still() -> bool:
	return not _is_moving


## At most a few letters on the way, however far apart they are.
static func _steps(from: String, to: String) -> int:
	var drum: String = _drum(from, to)
	return clampi(posmod(drum.find(to) - drum.find(from), drum.length()), 1, Tokens.FLAP_STEPS)


## What is painted on the leaves between two letters.
static func _drum(from: String, to: String) -> String:
	return FIGURES if FIGURES.contains(to) and (from == " " or FIGURES.contains(from)) else LETTERS


func _process(delta: float) -> void:
	_is_moving = false
	var has_fallen: bool = false
	for index: int in _cells:
		if _left[index] <= 0.0:
			continue
		var before: int = ceili(_left[index] / Tokens.FLAP_TIME)
		_left[index] = maxf(_left[index] - delta, 0.0)
		if _left[index] <= 0.0:
			_shown[index] = _goal(index)
		else:
			_is_moving = true
		has_fallen = has_fallen or ceili(_left[index] / Tokens.FLAP_TIME) != before
	if has_fallen and not is_clock:
		Audio.play(&"flap")
	set_process(_is_moving)
	queue_redraw()


func _draw() -> void:
	var face: Texture2D = ThemeIcons.flap()
	var line: float = 2.0 if _cell.y >= 34.0 else 1.0
	for index: int in _cells:
		draw_texture_rect(face, _box(index), false)
		_draw_hinge(index, line, Tokens.HINGE)
	var font: Font = get_theme_font(&"font", &"FlapText")
	var font_size: int = int(_cell.y * LETTER_SHARE)
	var width: float = font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var rise: float = (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var corner: Vector2 = Vector2((_cell.x - width) * 0.5, _cell.y * 0.5 + rise)
	for index: int in _cells:
		var letter: String = _letter(index)
		if letter != " ":
			var at: Vector2 = _box(index).position + corner
			draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	for index: int in _cells:
		if _left[index] > 0.0:
			_draw_fall(index)
	# Over a letter only a trace of it, or it reads as crossed out.
	for index: int in _cells:
		_draw_hinge(index, 1.0, Color(Tokens.HINGE, 0.45))


func _draw_hinge(index: int, line: float, color: Color) -> void:
	var box: Rect2 = _box(index)
	draw_rect(Rect2(box.position.x, _cell.y * 0.5 - line * 0.5, box.size.x, line), color)


## The leaf that falls: it opens the upper half from above, then lays down the lower one.
func _draw_fall(index: int) -> void:
	if _is_waiting(index):
		return
	var share: float = 1.0 - fposmod(_left[index], Tokens.FLAP_TIME) / Tokens.FLAP_TIME
	var box: Rect2 = _box(index).grow_individual(-1.0, -1.0, -1.0, -1.0)
	var half: float = box.size.y * 0.5
	var middle: float = box.position.y + half
	if share < 0.5:
		var height: float = half * (1.0 - share * 2.0)
		draw_rect(Rect2(box.position.x, middle - height, box.size.x, height), Tokens.CASE_EDGE)
		draw_rect(Rect2(box.position.x, middle, box.size.x, half), Tokens.FLAP_LOW)
	else:
		var covered: float = half * (2.0 - share * 2.0)
		draw_rect(
			Rect2(box.position.x, middle + half - covered, box.size.x, covered), Tokens.FLAP_LOW
		)


## What a cell shows now. On its way it runs through the letters before its goal.
func _letter(index: int) -> String:
	if _left[index] <= 0.0:
		return _shown[index]
	if _is_waiting(index):
		return _shown[index]
	var steps_left: int = ceili(_left[index] / Tokens.FLAP_TIME) - 1
	var drum: String = _drum(_shown[index], _goal(index))
	var goal: int = drum.find(_goal(index))
	return drum[posmod(goal - steps_left, drum.length())] if goal >= 0 else _goal(index)


## The cells before it have begun already.
func _is_waiting(index: int) -> bool:
	return _left[index] > _steps(_shown[index], _goal(index)) * Tokens.FLAP_TIME


func _box(index: int) -> Rect2:
	return Rect2(Vector2(index * (_cell.x + GAP), 0.0), _cell)


func _goal(index: int) -> String:
	if is_right:
		index -= _cells - _target.length()
	return _target[index] if index >= 0 and index < _target.length() else " "
