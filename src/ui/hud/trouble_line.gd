class_name TroubleLine
extends VBoxContainer
## The announcement under the head of the departures board: what goes wrong and, at night, what
## can be done about it. Stays when the board is folded, and goes when the trouble is over.

signal place_wanted(cell: Vector2i)

const WIDTH: float = 500.0
const ICON: float = 30.0

var _text: Label
var _answer: Label
var _show: Button
var _place: Vector2i = Floors.NOWHERE


func _init() -> void:
	add_theme_constant_override("separation", 4)
	var row: HBoxContainer = Ui.row(self, 10)
	Ui.picture(row, Ui.icon("warning"), ICON)
	_text = Ui.paragraph(row, "", &"BodyLabel", WIDTH - ICON - 10.0)
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_answer = Ui.paragraph(self, "", &"DimLabel", WIDTH)
	_show = Ui.button(
		self, "OPENING_SHOW", &"ChipButton", func() -> void: place_wanted.emit(_place)
	)
	_show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_show.focus_mode = Control.FOCUS_NONE
	visible = false


func show_trouble(airport: Airport) -> void:
	var trouble: Dictionary = airport.sim.trouble()
	visible = not airport.sim.is_trouble_over()
	if not visible:
		return
	_text.text = TroubleText.sentence(airport, trouble)
	_answer.text = TroubleText.answer_key(airport, trouble)
	_place = TroubleText.place(airport, trouble)
	_show.visible = _place != Floors.NOWHERE
	# A motor can still be saved when its belt smokes already.
	_answer.visible = not airport.is_day() or trouble["what"] == "motor"


## The button that leads to the place, for tests.
func show_button() -> Button:
	return _show


func text() -> String:
	return _text.text if visible else ""
