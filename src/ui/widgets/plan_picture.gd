class_name PlanPicture
extends Control
## A small floor plan of some parts.

const COLORS: Dictionary[String, Color] = {
	"reader": Color("53d6ff"),
	"diverter": Color("ffc72c"),
	"sorter_exit": Color("ffc72c"),
	"lost_found": Color("e5533d"),
	"scanner": Color("8b5cf6"),
	"store": Color("2fb36b"),
	"lift": Color("e07a2f"),
	"spiral": Color("2b9c8f"),
}
const BELT: Color = Color("8a93a3")

var _parts: Array = []


static func create(parts: Array, box: Vector2) -> PlanPicture:
	var picture: PlanPicture = PlanPicture.new()
	picture._parts = parts
	picture.custom_minimum_size = box
	picture.size = box
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _draw() -> void:
	if _parts.is_empty():
		return
	var bounds: Rect2i = CopiedParts.bounds_of(_parts)
	var field: float = minf(size.x / bounds.size.x, size.y / bounds.size.y)
	field = minf(field, 14.0)
	var corner: Vector2 = (size - Vector2(bounds.size) * field) * 0.5
	for part: Dictionary in _parts:
		var at: Vector2 = corner + Vector2(Floors.flat(Fields.cell(part)) - bounds.position) * field
		var color: Color = COLORS.get(str(part["kind"]), BELT)
		draw_rect(Rect2(at, Vector2(field, field)).grow(-field * 0.08), color)
