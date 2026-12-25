class_name TableSlip
extends PanelContainer
## A small slip beside the letters: what somebody has heard, or what else the evening changes. It
## lies in a corner, is as wide as there is room, and is never cut.

const FACE: float = 72.0
const WIDEST: float = 460.0
const TILT: float = -0.6

var _texts: Array[Label] = []
var _face_width: float = 0.0


static func create(title: String, lines: PackedStringArray, face: Texture2D = null) -> TableSlip:
	var slip: TableSlip = TableSlip.new()
	slip.theme_type_variation = &"PaperPanel"
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.rotation_degrees = TILT
	var row: HBoxContainer = Ui.row(slip, 12)
	if face != null:
		var picture: TextureRect = Ui.picture(row, face, FACE)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slip._face_width = FACE + 12.0
	var column: VBoxContainer = Ui.column(row, 2)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not title.is_empty():
		Ui.label(column, title, &"PaperNote")
	for line: String in lines:
		var label: Label = Ui.paragraph(column, line, &"PaperSmall", 100.0)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		slip._texts.append(label)
	return slip


## As wide as there is room, and as high as its words are then.
func fit(room: float) -> void:
	var edge: float = get_theme_stylebox(&"panel").get_minimum_size().x
	for label: Label in _texts:
		label.custom_minimum_size.x = minf(room, WIDEST) - edge - _face_width
	reset_size()
