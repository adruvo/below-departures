class_name BlueprintPicture
extends Control
## A thing on squared blue paper, as an architect would show it before it stands.

const GRID: float = 40.0
const LINE: Color = Color(1.0, 1.0, 1.0, 0.09)
const EDGE: float = 14.0

var _picture: Texture2D


static func create(picture: Texture2D, height: float) -> BlueprintPicture:
	var made: BlueprintPicture = BlueprintPicture.new()
	made._picture = picture
	made.custom_minimum_size.y = height
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.clip_contents = true
	return made


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Tokens.BLUEPRINT)
	var x: float = GRID * 0.5
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), LINE, 1.0)
		x += GRID
	var y: float = GRID * 0.5
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), LINE, 1.0)
		y += GRID
	var room: Vector2 = size - Vector2(EDGE, EDGE) * 2.0
	var full: Vector2 = _picture.get_size()
	var share: float = minf(room.x / full.x, room.y / full.y)
	draw_texture_rect(_picture, Rect2((size - full * share) * 0.5, full * share), false)
