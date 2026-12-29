class_name WishBoard
extends PanelContainer
## The wishes of today: how many bags did as they were asked, and the first that did not. At night
## it says what was wished for tomorrow. A press goes to the place, if there is one.

const WIDTH: float = 330.0
const ICON: float = 24.0


## One wish. It is written again only when something about it is another.
class Line:
	extends Button
	var wish: WishNow
	var _title: Label
	var _count: Label
	var _slip: Label
	var _icon: TextureRect
	var _row: HBoxContainer

	func _init() -> void:
		theme_type_variation = &"CaseButton"
		focus_mode = Control.FOCUS_NONE
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_row = Ui.row(self, 10)
		_icon = Ui.picture(_row, Ui.icon("wish"), ICON)
		_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words: VBoxContainer = Ui.column(_row, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var top: HBoxContainer = Ui.row(words, 10)
		_title = Ui.label(top, "", &"CaseStrong", false)
		_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_count = Ui.label(top, "", &"CaseSmall", false)
		_slip = Ui.paragraph(words, "", &"CaseSmall", WIDTH - ICON - 10.0)
		_slip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_row.minimum_size_changed.connect(_fit)

	func say(new_wish: WishNow) -> void:
		wish = new_wish
		var is_broken: bool = wish.state == WishNow.State.BROKEN
		var ink: Color = Tokens.bad_light() if is_broken else Tokens.CREAM
		_title.text = wish.title
		_count.text = wish.count
		_slip.text = wish.slip
		_slip.visible = not wish.slip.is_empty()
		_icon.modulate = ink
		_slip.add_theme_color_override("font_color", ink)
		tooltip_text = wish.rule
		accessibility_name = "%s, %s. %s" % [wish.title, wish.count, wish.slip]
		disabled = not wish.has_place()
		_fit()

	func _fit() -> void:
		custom_minimum_size = Vector2(WIDTH, _row.get_combined_minimum_size().y)
		_row.size = custom_minimum_size


var _port: Port
var _lines: VBoxContainer


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"CasePanel"
	_lines = Ui.column(self, 8)
	visible = false
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.WISHES)


func lines() -> Array[Line]:
	var found: Array[Line] = []
	found.assign(_lines.get_children())
	return found


func _on_changed(what: StringName) -> void:
	if what != AirportReader.WISHES:
		return
	var wishes: Array[WishNow] = _port.read.evening.wishes
	visible = not wishes.is_empty()
	while _lines.get_child_count() > wishes.size():
		var last: Node = _lines.get_child(-1)
		_lines.remove_child(last)
		last.queue_free()
	while _lines.get_child_count() < wishes.size():
		var line: Line = Line.new()
		line.pressed.connect(func() -> void: _port.stage.place_wanted.emit(line.wish.cell))
		_lines.add_child(line)
	for place: int in wishes.size():
		(_lines.get_child(place) as Line).say(wishes[place])
	reset_size()
