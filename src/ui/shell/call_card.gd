class_name CallCard
extends PanelContainer
## Somebody is on the telephone, or a page lies there at night: what is said, up to three answers,
## and a bar that shows how long they still wait. The key for trouble goes to the first answer.

const WIDTH: float = 400.0
const BAR: float = 6.0
const FACE: float = 112.0

var _port: Port
var _words: Label
var _face: TextureRect
var _answers: VBoxContainer
var _bar: Control
## Width of the bar as it was drawn last.
var _drawn: int = -1


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"PaperPanel"
	var page: VBoxContainer = Ui.column(self, 10)
	var top: HBoxContainer = Ui.row(page, 10)
	Ui.label(top, "CALL_TITLE", &"PaperNote").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(KeyMark.create(&"show_trouble", true))
	var said: HBoxContainer = Ui.row(page, 12)
	_face = Ui.picture(said, null, FACE)
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_words = Ui.paragraph(said, "", &"PaperLead", WIDTH)
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_bar = Control.new()
	_bar.custom_minimum_size.y = BAR
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	page.add_child(_bar)
	_answers = Ui.column(page, 6)
	visible = false
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.CALLS)


## Null while nobody asks.
func answer_button(place: int) -> Button:
	return _answers.get_child(place) as Button if visible else null


func pick_up() -> void:
	if visible:
		UiOverlay.focus(answer_button(0))


## Once a frame.
func advance() -> void:
	if visible and roundi(_share() * _bar.size.x) != _drawn:
		_bar.queue_redraw()


func _on_changed(what: StringName) -> void:
	if what != AirportReader.CALLS:
		return
	var call: CallNow = _port.read.calls.now
	if call == null:
		visible = false
		return
	_words.text = call.words
	_face.texture = call.face
	_face.visible = call.face != null
	_words.custom_minimum_size.x = WIDTH - (FACE + 12.0 if _face.visible else 0.0)
	_bar.visible = not call.is_page()
	Ui.clear(_answers)
	for answer: AnswerNow in call.answers:
		_add(call, answer)
	reset_size()
	if not visible:
		visible = true
		Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)


func _add(call: CallNow, answer: AnswerNow) -> void:
	var button: Button = Ui.button(_answers, "", &"PlainButton", _give.bind(call.id, answer.id))
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = answer.words
	if answer.price != 0:
		# On a line of its own, or a narrow card breaks it between the sign and the sum.
		button.text = "%s\n%s" % [answer.words, Amounts.signed(-answer.price)]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.x = WIDTH
	button.disabled = not answer.is_affordable


func _give(call: String, answer: String) -> void:
	var refusal: StringName = _port.orders.decide(call, answer)
	if refusal.is_empty():
		Audio.play(&"ui_confirm")
	else:
		Audio.play(&"ui_error")
		Events.toast_requested.emit(Orders.words(refusal))


func _share() -> float:
	var call: CallNow = _port.read.calls.now
	if call == null or call.is_page():
		return 0.0
	return clampf((call.until - _port.read.clock.seconds) / call.patience, 0.0, 1.0)


func _draw_bar() -> void:
	_drawn = roundi(_share() * _bar.size.x)
	_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), Tokens.PAPER_LOW)
	_bar.draw_rect(Rect2(0.0, 0.0, _drawn, BAR), Tokens.INK)
