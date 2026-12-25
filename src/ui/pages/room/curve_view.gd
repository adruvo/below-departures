class_name CurveView
extends Control
## How many solutions of others lie where, less at the left. The column of the player is dark and
## has a flag: the colour is not the only sign.

const TALL: float = 96.0
const GAP: float = 4.0
const FLAG: float = 18.0

var _curve: BoardCurve


static func create(curve: BoardCurve) -> CurveView:
	var view: CurveView = CurveView.new()
	view._curve = curve
	view.custom_minimum_size = Vector2(220.0, TALL + FLAG)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


func _draw() -> void:
	var count: int = _curve.counts.size()
	if count == 0:
		return
	var most: int = 1
	for number: int in _curve.counts:
		most = maxi(most, number)
	var width: float = minf(size.x / count - GAP, 44.0)
	for column: int in count:
		var is_mine: bool = column == _curve.mine
		var share: float = float(_curve.counts[column]) / most
		var tall: float = maxf(share * TALL, 14.0 if is_mine else 3.0)
		var place: Rect2 = Rect2(column * (width + GAP), size.y - tall, width, tall)
		draw_rect(place, Tokens.INK if is_mine else Tokens.KRAFT)
		if is_mine:
			var top: Vector2 = Vector2(place.get_center().x, place.position.y - 4.0)
			var flag: PackedVector2Array = [
				top, top + Vector2(-8.0, -FLAG + 6.0), top + Vector2(8.0, -FLAG + 6.0)
			]
			draw_colored_polygon(flag, Tokens.INK)
	draw_line(Vector2(0.0, size.y), size, Tokens.INK, 2.0)
