class_name FitBox
extends Container
## Holds one control and never lets it leave the screen: what is larger than the room for it is
## drawn smaller, as a whole. So every page is complete at every interface size.

## A page keeps this much free around itself.
const PAGE_MARGIN: float = 20.0

## Where the content sits in the room that is left: 0 at the left or top, 1 at the other end.
@export var align: Vector2 = Vector2(0.5, 0.5)
## The content is as wide as the box.
@export var fills_width: bool = false
## The content is as high as the box, for a list that scrolls.
@export var fills_height: bool = false
## The box is as high as its content, for a bar at the edge of the screen.
var takes_height: bool = false


## A box over the whole parent, for a page.
static func page(parent: Node) -> FitBox:
	var box: FitBox = FitBox.new()
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(PAGE_MARGIN)
	)
	return box


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(update_minimum_size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func _get_minimum_size() -> Vector2:
	var content: Control = _content()
	if not takes_height or content == null:
		return Vector2.ZERO
	return Vector2(0.0, content.get_combined_minimum_size().y * _share(content))


func _arrange() -> void:
	var content: Control = _content()
	if content == null:
		return
	var share: float = _share(content)
	var wanted: Vector2 = content.get_combined_minimum_size()
	if fills_width:
		wanted.x = maxf(wanted.x, size.x / share)
	if fills_height:
		wanted.y = maxf(wanted.y, size.y / share)
	fit_child_in_rect(content, Rect2((size - wanted * share) * align, wanted))
	content.scale = Vector2.ONE * share


## How large the content may be drawn, 1 for its natural size.
func _share(content: Control) -> float:
	var wanted: Vector2 = content.get_combined_minimum_size()
	var share: float = 1.0
	if wanted.x > 0.0:
		share = minf(share, size.x / wanted.x)
	if wanted.y > 0.0 and not takes_height:
		share = minf(share, size.y / wanted.y)
	return maxf(share, 0.1)


func _content() -> Control:
	for child: Node in get_children():
		var control: Control = child as Control
		if control != null and control.visible:
			return control
	return null
