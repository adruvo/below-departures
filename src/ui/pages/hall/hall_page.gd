class_name HallPage
extends BoardPage
## What stands in front of the desks of one hall. The wave below changes with every press, so nobody
## has to open the doors to see what it does.

const EDGES: float = 130.0
const LEAST_WIDTH: float = 780.0

var _port: Port
var _hall: int
var _wave: WaveView
var _cards: HFlowContainer
var _count: Label


static func create(port: Port, hall: int) -> HallPage:
	var page: HallPage = HallPage.new()
	page.name = "HallPage"
	page._port = port
	page._hall = hall
	var cards: float = port.read.halls.pieces(hall).size() * (PieceCard.WIDTH + Tokens.GAP)
	page.width = maxf(cards + EDGES, LEAST_WIDTH)
	return page


func card_of(id: StringName) -> PieceCard:
	for card: PieceCard in _cards.get_children():
		if card.piece.id == id:
			return card
	return null


func _build() -> void:
	var halls: HallBook = _port.read.halls
	_title(halls.title(_hall), "HALL_TEXT")
	Ui.label(body, "HALL_WAVE", &"PaperNote")
	_wave = WaveView.create(halls.wave(_hall), halls.belt_takes(_hall))
	body.add_child(_wave)
	_cards = Ui.flow(body, Tokens.GAP)
	_count = Ui.label(foot, "", &"PaperNote", false)
	_push()
	_way_on("HALL_CLOSE")
	_fill()


func _fill() -> void:
	Ui.clear(_cards)
	var halls: HallBook = _port.read.halls
	var free: int = halls.free_plots(_hall)
	for piece: PieceNow in halls.pieces(_hall):
		var card: PieceCard = PieceCard.create(piece, halls.flights(_hall), free > 0)
		card.wanted.connect(_change.bind(piece))
		_cards.add_child(card)
	_count.text = tr("HALL_PLOTS").format({"count": free, "all": HallBook.PLOTS})
	_wave.show_wave(halls.wave(_hall))


func _change(is_up: bool, flight: String, piece: PieceNow) -> void:
	var stalls: Array = _port.read.halls.with(_hall, piece, is_up, flight)
	var refusal: StringName = _port.orders.set_upstairs(stalls)
	Audio.play(&"ui_click" if refusal.is_empty() else &"ui_error")
	if not refusal.is_empty():
		Events.toast_requested.emit("ERROR_" + refusal.to_upper())
	_fill()
	UiOverlay.focus(card_of(piece.id).buttons[0])
