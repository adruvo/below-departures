class_name ColorButton
extends Button
## Colours of the house: a round patch, a name and what the painter wants for them.

const PATCH: float = 26.0
const LEFT: float = 14.0

var work: WorkNow


static func create(new_work: WorkNow) -> ColorButton:
	var button: ColorButton = ColorButton.new()
	button.work = new_work
	button.theme_type_variation = &"PatchButton"
	button.toggle_mode = true
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = new_work.title
	if not new_work.is_built:
		button.text += "  " + Amounts.money(new_work.cost)
	button.set_meta(&"work", new_work.id)
	button.set_pressed_no_signal(new_work.is_painted)
	return button


func _draw() -> void:
	var middle: Vector2 = Vector2(LEFT + PATCH * 0.5, size.y * 0.5)
	draw_circle(middle, PATCH * 0.5, work.color, true, -1.0, true)
	draw_circle(middle, PATCH * 0.5, Color(Tokens.INK, 0.4), false, 1.5, true)
	if work.is_painted:
		var tick: Rect2 = Rect2(middle - Vector2.ONE * 9.0, Vector2.ONE * 18.0)
		draw_texture_rect(Ui.icon("check"), tick, false, FlightColors.ink_on(work.color))
