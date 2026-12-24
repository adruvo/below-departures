class_name ToolTile
extends Button
## A pale tile in the tool case with a picture of a part on it. In the bar it stands for a group,
## in the drawer for one part with its price.

signal held

const IN_BAR: Vector2 = Vector2(86.0, 76.0)
## In the drawer without the lines of its name.
const IN_DRAWER: Vector2 = Vector2(140.0, 118.0)
const PRICE_SIZE: int = 20
const NAME_SIZE: int = Tokens.TEXT_TINY
const NAME_TOP: float = 86.0
const KEY_SIZE: int = Tokens.TEXT_TINY
## Held this long, a tile of the bar opens its drawer.
const HOLD_SECONDS: float = 0.3

var group: PartGroup
var part: PartForSale
## The key that chooses it, "" for none.
var key: String = "":
	set(value):
		if value != key:
			key = value
			queue_redraw()

var _is_in_drawer: bool = false
var _name: TextParagraph
var _down_for: float = 0.0
## The press has opened the drawer already, letting go does nothing more.
var _was_held: bool = false


static func in_bar(new_group: PartGroup) -> ToolTile:
	var tile: ToolTile = ToolTile.new()
	tile.group = new_group
	tile._prepare(IN_BAR)
	return tile


static func in_drawer(new_group: PartGroup, new_part: PartForSale) -> ToolTile:
	var tile: ToolTile = ToolTile.new()
	tile.group = new_group
	tile._is_in_drawer = true
	tile._prepare(IN_DRAWER)
	tile.show_part(new_part)
	return tile


## Godot lets every node run that could, from its first frame on.
func _ready() -> void:
	set_process(false)


func show_part(new_part: PartForSale) -> void:
	part = new_part
	accessibility_name = "%s, %s" % [tr(part.title()), price_text()]
	if part.left >= 0:
		accessibility_name += ", " + tr("PART_LEFT").format({"count": part.left})
	if _is_in_drawer:
		_name = TextParagraph.new()
		_name.width = IN_DRAWER.x - 10.0
		_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.add_string(tr(part.title()), get_theme_font(&"font", &"CardNumber"), NAME_SIZE)
	queue_redraw()


## "$14", or that it came with a building work.
func price_text() -> String:
	return tr("PART_PAID") if part.price == 0 else Amounts.money(part.price)


func name_height() -> float:
	return _name.get_size().y


## All tiles of a drawer are as high as the longest name needs.
func make_room_for(height: float) -> void:
	custom_minimum_size.y = IN_DRAWER.y + height


func was_held() -> bool:
	return _was_held


func _prepare(tile_size: Vector2) -> void:
	theme_type_variation = &"CardButton"
	custom_minimum_size = tile_size
	toggle_mode = true
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _is_in_drawer:
		button_down.connect(_on_down)
		button_up.connect(set_process.bind(false))


func _on_down() -> void:
	_down_for = 0.0
	_was_held = false
	set_process(true)


func _process(delta: float) -> void:
	_down_for += delta
	if _down_for >= HOLD_SECONDS:
		_was_held = true
		set_process(false)
		held.emit()


func _draw() -> void:
	if part == null:
		return
	var box: Vector2 = Vector2(104.0, 72.0) if _is_in_drawer else Vector2(68.0, 58.0)
	var top: float = 12.0 if _is_in_drawer else 13.0
	var picture: Texture2D = PartCatalog.thumbnail(part.kind)
	var share: float = minf(box.x / picture.get_width(), box.y / picture.get_height())
	var drawn: Vector2 = picture.get_size() * share
	var at: Vector2 = Vector2((size.x - drawn.x) * 0.5, top + (box.y - drawn.y) * 0.5)
	var is_dear: bool = _is_in_drawer and not part.is_to_be_had()
	draw_texture_rect(picture, Rect2(at, drawn), false, Color(1, 1, 1, 0.45 if is_dear else 1.0))
	var font: Font = get_theme_font(&"font", &"CardNumber")
	if not key.is_empty():
		var ink: Color = Tokens.GO_INK if button_pressed else Tokens.CARD_INK
		var place: Vector2 = Vector2(8.0, 20.0)
		draw_string(font, place, key, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_SIZE, ink)
	if _is_in_drawer:
		_draw_words(is_dear)
	elif group.parts.size() > 1:
		var tip: Vector2 = Vector2(size.x - 14.0, 9.0)
		var corners: PackedVector2Array = [tip, tip + Vector2(6.0, 6.0), tip + Vector2(-6.0, 6.0)]
		draw_colored_polygon(corners, Color(Tokens.CARD_INK, 0.75))


func _draw_words(is_dear: bool) -> void:
	var font: Font = get_theme_font(&"font", &"CardPrice")
	var ink: Color = Tokens.bad() if is_dear else Tokens.INK
	if button_pressed and not is_dear:
		ink = Tokens.GO_INK
	_name.draw(
		get_canvas_item(), Vector2(5.0, NAME_TOP), Tokens.GO_INK if button_pressed else Tokens.INK
	)
	var at: Vector2 = Vector2(0.0, size.y - 11.0)
	draw_string(font, at, price_text(), HORIZONTAL_ALIGNMENT_CENTER, size.x, PRICE_SIZE, ink)
	if part.left >= 0:
		var count: String = "\u00d7%d" % part.left
		at = Vector2(0.0, 20.0)
		draw_string(font, at, count, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8.0, KEY_SIZE, ink)
