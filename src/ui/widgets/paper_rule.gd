class_name PaperRule
extends Control
## A line across a sheet: printed, or dashed where one could tear it.

var _is_dashed: bool = false
var _ink: Color = Tokens.PAPER_LINE


static func create(is_dashed: bool = false, ink: Color = Tokens.PAPER_LINE) -> PaperRule:
	var rule: PaperRule = PaperRule.new()
	rule._is_dashed = is_dashed
	rule._ink = ink
	rule.custom_minimum_size.y = 3.0
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _draw() -> void:
	var from: Vector2 = Vector2(0.0, size.y * 0.5)
	var to: Vector2 = Vector2(size.x, size.y * 0.5)
	if _is_dashed:
		draw_dashed_line(from, to, _ink, 3.0, 8.0)
	else:
		draw_line(from, to, _ink, 2.0)
