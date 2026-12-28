class_name WaveView
extends Control
## The bags of a hall over the coming day: one column for ten seconds, and a line for what the belt
## behind the hall takes. Pale behind them stands the wave as it was when the page was opened.

const TALL: float = 150.0
const WORD: float = 26.0
const DASH: float = 8.0

var _before: PackedInt32Array
var _now: PackedInt32Array
var _belt: float = 0.0


static func create(before: PackedInt32Array, belt: float) -> WaveView:
	var view: WaveView = WaveView.new()
	view._before = before
	view._now = before
	view._belt = belt
	view.custom_minimum_size = Vector2(320.0, TALL + WORD)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


func show_wave(now: PackedInt32Array) -> void:
	_now = now
	queue_redraw()


func _draw() -> void:
	var count: int = maxi(_before.size(), _now.size())
	if count == 0:
		return
	var most: float = maxf(_belt * 1.2, 1.0)
	for number: int in _before + _now:
		most = maxf(most, number)
	var width: float = size.x / count
	for step: int in count:
		_column(step, width, _of(_before, step) / most, Tokens.KRAFT)
	for step: int in count:
		var bags: float = _of(_now, step)
		var is_over: bool = _belt > 0.0 and bags > _belt
		_column(step, width, bags / most, Palette.negative() if is_over else Tokens.INK, 0.62)
	draw_line(Vector2(0.0, size.y), size, Tokens.INK, 2.0)
	if _belt > 0.0:
		_draw_belt(size.y - _belt / most * TALL)


func _of(wave: PackedInt32Array, step: int) -> float:
	return wave[step] if step < wave.size() else 0


func _column(step: int, width: float, share: float, color: Color, part: float = 1.0) -> void:
	var wide: float = maxf(width * part - 1.0, 1.0)
	var left: float = step * width + (width - wide) * 0.5
	draw_rect(Rect2(left, size.y - share * TALL, wide, share * TALL), color)


func _draw_belt(height: float) -> void:
	draw_dashed_line(Vector2(0.0, height), Vector2(size.x, height), Tokens.INK, 2.0, DASH)
	var font: Font = get_theme_font(&"font", &"PaperSmall")
	var letters: int = get_theme_font_size(&"font_size", &"PaperSmall")
	var at: Vector2 = Vector2(0.0, height - 6.0)
	draw_string(
		font, at, tr("HALL_BELT"), HORIZONTAL_ALIGNMENT_RIGHT, size.x, letters, Tokens.INK
	)
