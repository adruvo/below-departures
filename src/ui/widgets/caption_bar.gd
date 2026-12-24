class_name CaptionBar
extends FitBox
## Sounds that matter, in words, for whoever does not hear them. The newest line is the lowest one.
## An arrow shows the way when the sound comes from outside the picture.

const SECONDS: float = 4.0
const MOST: int = 3
## Kept free below for the tools of the airport.
const BOTTOM: float = 190.0
const FADE_SECONDS: float = 0.3
## Written with the letters of the game, in eighths of a turn from the right.
const ARROWS: PackedStringArray = ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]


class Line:
	extends PanelContainer
	var words: String
	var left: float
	var label: Label
	var arrow: Label

	func _init() -> void:
		theme_type_variation = &"CaptionPanel"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var row: HBoxContainer = Ui.row(self, 14)
		arrow = Ui.label(row, "", &"BodyLabel", false)
		label = Ui.label(row, "", &"BodyLabel", false)

	func say(line: String, where: Vector2) -> void:
		words = line
		left = SECONDS
		modulate.a = 1.0
		label.text = line
		arrow.text = CaptionBar.arrow_to(where)
		arrow.visible = not arrow.text.is_empty()


var _lines: VBoxContainer


func _ready() -> void:
	align = Vector2(0.5, 1.0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_bottom = -BOTTOM
	_lines = Ui.column(self, 4)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Audio.captioned.connect(show_line)


func _process(delta: float) -> void:
	# A menu belongs to whoever reads it.
	_lines.visible = not get_tree().paused
	for line: Line in _shown():
		line.left -= delta
		line.modulate.a = clampf(line.left / FADE_SECONDS, 0.0, 1.0)
		if line.left <= 0.0:
			_remove(line)


## The same words again only stay longer.
func show_line(words: String, where: Vector2) -> void:
	if not Settings.data.captions:
		return
	var shown: Array[Line] = _shown()
	for line: Line in shown:
		if line.words == words:
			line.say(words, where)
			return
	if shown.size() >= MOST:
		_remove(shown[0])
	var fresh: Line = Line.new()
	_lines.add_child(fresh)
	fresh.say(words, where)


func texts() -> PackedStringArray:
	var words: PackedStringArray = PackedStringArray()
	for line: Line in _shown():
		words.append(line.words)
	return words


## "" for what is in the picture.
static func arrow_to(where: Vector2) -> String:
	if absf(where.x) <= 1.0 and absf(where.y) <= 1.0:
		return ""
	return ARROWS[posmod(roundi(where.angle() / (PI / 4.0)), ARROWS.size())]


func _shown() -> Array[Line]:
	var lines: Array[Line] = []
	lines.assign(_lines.get_children())
	return lines


func _remove(line: Line) -> void:
	_lines.remove_child(line)
	line.queue_free()
