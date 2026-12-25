class_name TroubleNoteCard
extends Button
## A slip of paper in the corner with the worst thing that goes wrong now. A press goes there.
## There is never more than one.

const WIDTH: float = 396.0
const ICON: float = 34.0
## Widest line of words, and the same where there is little room. Then the icon goes as well.
const WORDS: float = 262.0
const SHORT_WORDS: float = 214.0

var _port: Port
var _title: Label
var _detail: Label
var _slip: PanelContainer
var _icon: TextureRect
var _key: KeyMark
var _worry: WorryNow
var _is_short: bool = false
var _is_aside: bool = false
## How often somebody went there at night.
var _visits: int = 0


func set_up(port: Port) -> void:
	_port = port
	focus_mode = Control.FOCUS_NONE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"TagButton"
	_slip = Ui.panel(self, &"TroubleNote")
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.minimum_size_changed.connect(_fit)
	var row: HBoxContainer = Ui.row(_slip, 14)
	_icon = Ui.picture(row, Ui.icon("warning"), ICON)
	var words: VBoxContainer = Ui.column(row, 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title = Ui.label(words, "", &"PaperStrong", false)
	_detail = Ui.label(words, "", &"PaperSmall", false)
	for label: Label in [_title, _detail]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 3
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_key = KeyMark.create(&"show_trouble", true)
	row.add_child(_key)
	visible = false
	pressed.connect(go_there)
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.WORRIES)


func go_there() -> void:
	for worry: WorryNow in _in_order():
		if worry.has_place():
			_port.stage.place_wanted.emit(worry.cell)
			return
	_port.hand.answered.emit(tr("WORRY_NOWHERE"), false)


## The worst first. At night, when there is no slip, the key leads from one to the next.
func _in_order() -> Array[WorryNow]:
	var all: Array[WorryNow] = []
	if _worry != null and _port.read.clock.is_day:
		all.append(_worry)
	elif not _port.read.clock.is_day:
		_visits += 1
	var list: Array[WorryNow] = _port.read.worries.list
	for index: int in list.size():
		all.append(list[(index + maxi(_visits - 1, 0)) % list.size()])
	return all


func set_short(is_short: bool) -> void:
	if is_short == _is_short:
		return
	_is_short = is_short
	_icon.visible = not is_short
	_on_changed(AirportReader.WORRIES)


## Makes room for something that was opened over it.
func set_aside(is_aside: bool) -> void:
	_is_aside = is_aside
	visible = _is_wanted() and not is_aside


func _is_wanted() -> bool:
	# The night has a board of its own for what comes tomorrow.
	return _worry != null and _port.read.clock.is_day


func title_text() -> String:
	return _title.text if visible else ""


func _on_changed(what: StringName) -> void:
	if what == AirportReader.CALLS and _worry != null:
		_show_key()
	if what != AirportReader.WORRIES:
		return
	var is_new: bool = not visible
	_worry = _port.read.worries.worst
	visible = _is_wanted() and not _is_aside
	if not _is_wanted():
		return
	var is_long: bool = _write(_title, _worry.title)
	_write(_detail, _worry.detail)
	_detail.visible = not _worry.detail.is_empty() and not (_is_short and is_long)
	_icon.texture = Ui.icon(_worry.icon)
	_icon.modulate = NewsSlip.tint(_worry.icon)
	# Only trouble has a red edge.
	_slip.theme_type_variation = &"PaperSlip" if _worry.icon == "tag" else &"TroubleNote"
	_show_key()
	disabled = not _worry.has_place()
	accessibility_name = "%s. %s" % [_worry.title, _worry.detail]
	_fit()
	if is_new and visible and not Juice.reduced_motion:
		Juice.fade_in(self, Tokens.PAPER_TIME)


## While somebody rings, the key goes to the telephone.
func _show_key() -> void:
	_key.visible = _worry.has_place() and _port.read.calls.now == null


## As wide as its words, up to WIDTH. Then they break, which is what it returns.
func _write(label: Label, text: String) -> bool:
	label.text = text
	var font: Font = label.get_theme_font(&"font")
	var font_size: int = label.get_theme_font_size(&"font_size")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var most: float = SHORT_WORDS if _is_short else WORDS
	label.custom_minimum_size.x = minf(ceilf(width) + 1.0, most)
	return width >= most


func _fit() -> void:
	var slip: Control = get_child(0)
	custom_minimum_size = slip.get_combined_minimum_size()
	reset_size()
	slip.size = size
