class_name ToolButton
extends Button
## A square of the build bar: number key and picture, the price on a strip of its own below.

const WIDTH: float = 88.0
## Where many parts or tools without a price share the bar.
const NARROW: float = 68.0
const HEIGHT: float = 104.0
const STRIP: float = 30.0

var _price: Label
var _strip: PanelContainer
var _cost: int = 0


static func create(
	picture: Texture2D, tip: String, key: String, cost: int, width: float = WIDTH
) -> ToolButton:
	var button: ToolButton = ToolButton.new()
	button.theme_type_variation = &"ToolButton"
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, HEIGHT)
	button.tooltip_text = tip
	button._cost = cost
	var image: TextureRect = Ui.picture(button, picture, 0.0)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side: float = 4.0 if cost > 0 else 14.0
	image.offset_left = side
	image.offset_right = -side
	image.offset_top = 6.0 if cost > 0 else 28.0
	image.offset_bottom = -STRIP if cost > 0 else -20.0
	if cost > 0:
		button._add_price(cost)
	button._add_key(key)
	return button


func show_purse(money: int) -> void:
	var enough: bool = _cost <= money
	_price.add_theme_color_override("font_color", Palette.TEXT if enough else Palette.negative())
	modulate.a = 1.0 if enough else 0.6


## How many more of a rare machine there are, -1 for as many as one wants.
func show_left(count: int) -> void:
	if count < 0:
		return
	_price.text = tr("PART_LEFT").format({"count": count})
	disabled = count == 0


func price_strip() -> Control:
	return _strip


func _add_key(text: String) -> void:
	var label: Label = Ui.label(self, text, &"TinyLabel", false)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 4)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Palette.BACKGROUND_DEEP)


func _add_price(cost: int) -> void:
	_strip = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.BACKGROUND_DEEP
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_strip.add_theme_stylebox_override("panel", style)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_strip.offset_top = -STRIP
	_strip.offset_left = 3.0
	_strip.offset_right = -3.0
	_strip.offset_bottom = -3.0
	_price = Ui.label(_strip, Ui.money(cost), &"TinyLabel", false)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
