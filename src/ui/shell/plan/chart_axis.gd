class_name ChartAxis
extends Control
## The hours over the rows of the gate plan, and where a moment lies between them.

const LEFT: float = 130.0
const RIGHT: float = 16.0
const HEIGHT: float = 34.0
const LEAST_SPACE: float = 76.0

## Seconds since the airport opened, and the same on the clock.
var hours: Dictionary[float, String] = {}


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func x_of(seconds: float, width: float) -> float:
	var first: float = hours.keys()[0]
	var last: float = hours.keys()[-1]
	return LEFT + (seconds - first) / (last - first) * (width - LEFT - RIGHT)


func _draw() -> void:
	var font: Font = get_theme_font(&"font", &"PaperNumber")
	var last: float = hours.keys()[-1]
	var step: int = 1
	var space: float = (size.x - LEFT) / hours.size()
	while space * step < LEAST_SPACE:
		step += 1
	for index: int in range(0, hours.size(), step):
		var seconds: float = hours.keys()[index]
		var x: float = x_of(seconds, size.x)
		draw_line(Vector2(x, 0.0), Vector2(x, HEIGHT + 12.0), Tokens.PAPER_LINE, 2.0)
		if seconds < last:
			draw_string(
				font,
				Vector2(x + 9.0, 20.0),
				hours[seconds],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				Tokens.TEXT_SMALL,
				Tokens.INK_SOFT
			)
