class_name TroubleLine
extends VBoxContainer
## The announcement under the head of the departures board: what goes wrong and, at night, what
## can be done about it. Stays when the board is folded, and goes when the trouble is over.

const WIDTH: float = 500.0
const ICON: float = 30.0

var _text: Label
var _answer: Label


func _init() -> void:
	add_theme_constant_override("separation", 4)
	var row: HBoxContainer = Ui.row(self, 10)
	Ui.picture(row, Ui.icon("warning"), ICON)
	_text = Ui.paragraph(row, "", &"BodyLabel", WIDTH - ICON - 10.0)
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_answer = Ui.paragraph(self, "", &"DimLabel", WIDTH)
	visible = false


func show_trouble(airport: Airport) -> void:
	var trouble: Dictionary = airport.sim.trouble()
	visible = not airport.sim.is_trouble_over()
	if not visible:
		return
	_text.text = TroubleText.sentence(airport, trouble)
	_answer.text = TroubleText.answer_key(airport, trouble)
	_answer.visible = not airport.is_day()


func text() -> String:
	return _text.text if visible else ""
