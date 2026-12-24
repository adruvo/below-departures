class_name PlacePin
extends Control
## A red pin over the place in the hall that the page talks about, with the number of its bags.

const BOX: Vector2 = Vector2(96.0, 38.0)
const TAIL: float = 13.0

var _stage: Stage
var _bags: int = 0


static func create(stage: Stage) -> PlacePin:
	var pin: PlacePin = PlacePin.new()
	pin._stage = stage
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.size = BOX
	pin.visible = false
	return pin


func show_over(cell: Vector2i, bags: int) -> void:
	_bags = bags
	_stage.marked = cell
	visible = true
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		position = (_stage.marked_at - Vector2(BOX.x * 0.5, BOX.y + TAIL)).round()


func _exit_tree() -> void:
	_stage.marked = Floors.NOWHERE


func _draw() -> void:
	draw_style_box(MaterialStyles.box(Tokens.ALARM, 8), Rect2(Vector2.ZERO, BOX))
	var middle: float = BOX.x * 0.5
	var tail: PackedVector2Array = [
		Vector2(middle - TAIL, BOX.y - 1.0),
		Vector2(middle + TAIL, BOX.y - 1.0),
		Vector2(middle, BOX.y + TAIL)
	]
	draw_colored_polygon(tail, Tokens.ALARM)
	var font: Font = get_theme_font(&"font", &"PinText")
	var words: String = Amounts.number(_bags)
	var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.TEXT).x
	var left: float = (BOX.x - width - 32.0) * 0.5
	draw_texture_rect(Ui.icon("jam"), Rect2(left, 7.0, 24.0, 24.0), false)
	draw_string(font, Vector2(left + 32.0, 27.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.TEXT)
