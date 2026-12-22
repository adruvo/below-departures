class_name ToolButton
extends Button
## A square of the build bar: picture, number key, price.

const SIZE: float = 92.0

var _price: Label
var _cost: int = 0


static func create(picture: Texture2D, tip: String, key: String, cost: int) -> ToolButton:
	var button: ToolButton = ToolButton.new()
	button.theme_type_variation = &"ToolButton"
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(SIZE, SIZE)
	var image: TextureRect = Ui.picture(button, picture, 0.0)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.offset_top = 6.0 if cost > 0 else 20.0
	image.offset_bottom = -24.0 if cost > 0 else -12.0
	image.offset_left = 4.0 if cost > 0 else 18.0
	image.offset_right = -image.offset_left
	button.tooltip_text = tip
	button._cost = cost
	button._add_corner(key, Control.PRESET_TOP_LEFT, &"TinyLabel")
	button._price = button._add_corner(
		Ui.money(cost) if cost > 0 else "", Control.PRESET_CENTER_BOTTOM, &"TinyLabel"
	)
	return button


func show_purse(money: int) -> void:
	var enough: bool = _cost <= money
	_price.add_theme_color_override("font_color", Palette.TEXT if enough else Palette.negative())
	modulate.a = 1.0 if enough else 0.6


func _add_corner(text: String, preset: Control.LayoutPreset, look: StringName) -> Label:
	var label: Label = Ui.label(self, text, look, false)
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 4)
	return label
