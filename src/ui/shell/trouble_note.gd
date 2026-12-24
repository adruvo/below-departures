class_name TroubleNoteCard
extends Button
## A slip of paper in the corner with the worst thing that goes wrong now. A press goes there.
## There is never more than one.

const WIDTH: float = 392.0
const ICON: float = 34.0

var _port: Port
var _title: Label
var _detail: Label
var _icon: TextureRect
var _key: KeyMark
var _worry: WorryNow


func set_up(port: Port) -> void:
	_port = port
	focus_mode = Control.FOCUS_NONE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"TagButton"
	var slip: PanelContainer = Ui.panel(self, &"TroubleNote")
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.minimum_size_changed.connect(_fit)
	var row: HBoxContainer = Ui.row(slip, 14)
	_icon = Ui.picture(row, Ui.icon("warning"), ICON)
	var words: VBoxContainer = Ui.column(row, 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title = Ui.label(words, "", &"PaperStrong", false)
	_detail = Ui.label(words, "", &"PaperSmall", false)
	_key = KeyMark.create(&"show_trouble", true)
	row.add_child(_key)
	visible = false
	pressed.connect(go_there)
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.WORRIES)


func go_there() -> void:
	if _worry != null and _worry.has_place():
		_port.stage.place_wanted.emit(_worry.cell)


func title_text() -> String:
	return _title.text if visible else ""


func _on_changed(what: StringName) -> void:
	if what != AirportReader.WORRIES:
		return
	var is_new: bool = _worry == null
	_worry = _port.read.worries.worst
	visible = _worry != null
	if _worry == null:
		return
	_write(_title, _worry.title)
	_write(_detail, _worry.detail)
	_detail.visible = not _worry.detail.is_empty()
	_icon.texture = Ui.icon(_worry.icon)
	# The triangle has its own colours, the others are one line.
	_icon.modulate = Color.WHITE if _worry.icon == "warning" else Tokens.ALARM
	_key.visible = _worry.has_place()
	disabled = not _worry.has_place()
	accessibility_name = "%s. %s" % [_worry.title, _worry.detail]
	_fit()
	if is_new and not Juice.reduced_motion:
		Juice.fade_in(self, Tokens.PAPER_TIME)


## As wide as its words, up to WIDTH. Then they break.
func _write(label: Label, text: String) -> void:
	if label.text == text:
		return
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 0.0
	label.text = text
	var most: float = WIDTH - ICON - 100.0
	if label.get_minimum_size().x > most:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = most


func _fit() -> void:
	var slip: Control = get_child(0)
	custom_minimum_size = slip.get_combined_minimum_size()
	reset_size()
	slip.size = size
