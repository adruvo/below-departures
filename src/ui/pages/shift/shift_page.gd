class_name ShiftPage
extends BoardPage
## The people on shift. At night two or three of them are chosen for tomorrow; by day the page
## calls one of them, and the next press in the hall says where to.

## Somebody was called and wants to know where to.
signal called(who: String)

## The board is as wide as its cards, and this for its edges.
const EDGES: float = 130.0
const LEAST_WIDTH: float = 780.0

var _port: Port
var _cards: HFlowContainer
var _count: Label


static func create(port: Port) -> ShiftPage:
	var page: ShiftPage = ShiftPage.new()
	page.name = "ShiftPage"
	page._port = port
	var cards: float = port.read.shift.people().size() * (ShiftCard.WIDTH + Tokens.GAP)
	page.width = maxf(cards + EDGES, LEAST_WIDTH)
	return page


## The card of somebody, null when they are not here.
func card_of(id: String) -> ShiftCard:
	for card: ShiftCard in _cards.get_children():
		if card.who.id == id:
			return card
	return null


func _build() -> void:
	var is_day: bool = _port.read.shift.is_day()
	_title("SHIFT_TITLE", "SHIFT_TEXT_DAY" if is_day else "SHIFT_TEXT_NIGHT")
	_cards = Ui.flow(body, Tokens.GAP)
	_count = Ui.label(foot, "", &"PaperNote", false)
	_push()
	_way_on("SHIFT_CLOSE")
	_fill()
	for card: ShiftCard in _cards.get_children():
		if is_day and not card.button.disabled:
			first = card.button
			return


func _fill() -> void:
	Ui.clear(_cards)
	var is_day: bool = _port.read.shift.is_day()
	var on: int = 0
	for who: ColleagueNow in _port.read.shift.people():
		var card: ShiftCard = ShiftCard.create(who, is_day)
		card.pressed.connect(_call.bind(who.id) if is_day else _change.bind(who.id))
		_cards.add_child(card)
		on += int(who.is_on)
	_count.visible = not is_day
	_count.text = tr("SHIFT_COUNT").format({"count": on, "seats": _port.read.shift.seats()})


func _call(id: String) -> void:
	finish()
	called.emit(id)


## Comes tomorrow or stays at home. When all places are taken, whoever was first makes room.
func _change(id: String) -> void:
	var on: PackedStringArray = []
	for who: ColleagueNow in _port.read.shift.people():
		if who.is_on:
			on.append(who.id)
	if on.has(id):
		on.remove_at(on.find(id))
	else:
		on.append(id)
		while on.size() > _port.read.shift.seats():
			on.remove_at(0)
	var refusal: StringName = _port.orders.choose_shift(on)
	Audio.play(&"ui_click" if refusal.is_empty() else &"ui_error")
	_fill()
	UiOverlay.focus(card_of(id).button)
