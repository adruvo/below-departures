class_name ToolButton
extends Button
## A square of the build bar: number key and sign, the price on a strip of its own below.

const WIDTH: float = 88.0
## Where many parts or tools without a price share the bar.
const NARROW: float = 68.0
const HEIGHT: float = 104.0
const STRIP: float = 35.0
## Between words and the edge of the button.
const SIDE_MARGIN: float = 5.0

const KEY_HEIGHT: float = 34.0

## Name of the part, "" for a tool.
var kind: String = ""
## Translation keys of its name and of what it does.
var title: String = ""
var text_below: String = ""

var _price: Label
var _key: Control
var _strip: PanelContainer
var _cost: int = 0


static func create(picture: Texture2D, name: String, cost: int, width: float = WIDTH) -> ToolButton:
	var button: ToolButton = ToolButton.new()
	button.theme_type_variation = &"ToolButton"
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, HEIGHT)
	button.title = name
	button._cost = cost
	var image: TextureRect = Ui.picture(button, picture, 0.0)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side: float = 6.0 if cost > 0 else 14.0
	image.offset_left = side
	image.offset_right = -side
	image.offset_top = 22.0 if cost > 0 else 28.0
	image.offset_bottom = -STRIP if cost > 0 else -20.0
	if cost > 0:
		button._add_price(cost)
	return button


## A dear part gets a wider button: its price is never cut. The letters are known from here on.
func _ready() -> void:
	if _strip != null:
		_make_room_for(_strip)


## What chooses it: the name of a key, or the picture of a button.
func show_key(key: String) -> void:
	var label: Label = Label.new()
	label.theme_type_variation = &"TinyLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = key
	label.add_theme_font_override("font", get_theme_font("font", "MonoLabel"))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Palette.BACKGROUND_DEEP)
	_put_key(label)


func show_action(action: StringName) -> void:
	var event: InputEvent = InputGlyphs.action_event(action, InputHints.device)
	if event != null and InputGlyphs.has_picture(event):
		_put_key(PadGlyph.create(event, InputHints.family, KEY_HEIGHT))
	else:
		show_key(InputGlyphs.event_text(event))


func show_purse(money: int) -> void:
	var enough: bool = _cost <= money
	_price.add_theme_color_override("font_color", Palette.TEXT if enough else Palette.negative())
	modulate.a = 1.0 if enough else 0.6


## How many more of a rare machine there are, -1 for as many as one wants.
func show_left(count: int, price: int) -> void:
	if count < 0:
		return
	_price.text = tr("PART_LEFT").format({"count": count})
	if count > 0:
		_price.text += ", " + (tr("PART_PAID") if price == 0 else Amounts.money(price))
	disabled = count == 0


func price_strip() -> Control:
	return _strip


func _put_key(key: Control) -> void:
	if _key != null:
		_key.queue_free()
	_key = key
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_key)
	_key.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 4)
	# A long name makes the button wider, so that it never runs into its neighbor.
	_make_room_for(_key)


func _make_room_for(control: Control) -> void:
	var width: float = control.get_combined_minimum_size().x + SIDE_MARGIN * 2.0
	custom_minimum_size.x = maxf(custom_minimum_size.x, width)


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
	_price = Ui.label(_strip, Amounts.money(cost), &"TinyLabel", false)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
