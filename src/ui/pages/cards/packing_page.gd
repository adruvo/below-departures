class_name PackingPage
extends CardsPage
## Before the first morning at a new airport: money left at the last one buys up to two things
## that come along.

signal gift_wanted(kind: String)

const LOW: float = 900.0

var _offers: Array[GiftNow] = []
var _small: String


## `small` says what is left and where.
static func create(small: String, offers: Array[GiftNow]) -> PackingPage:
	var page: PackingPage = PackingPage.new()
	page.name = "PackingPage"
	page._small = small
	page._offers = offers
	return page


## The button that takes a thing along, null when it cannot be taken.
func button_of(kind: String) -> Button:
	for button: Button in find_children("*", "Button", true, false):
		if button.get_meta(&"gift", "") == kind and not button.is_queued_for_deletion():
			return button
	return null


## After something was taken.
func show_offers(offers: Array[GiftNow]) -> void:
	_offers = offers
	_clear_sheets()
	_fill()
	_fit()
	UiOverlay.focus(first)


func _build() -> void:
	_title("PACKING_TITLE", "PACKING_TEXT")
	var left: Label = Ui.label(_words, _small, &"CaseMoney", false)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.button(foot, "PACKING_GO", &"GoButton", finish)
	_fill()


func _fill() -> void:
	first = foot.get_child(0)
	var is_first: bool = true
	for gift: GiftNow in _offers:
		var card: PartCard = PartCard.create(gift.picture, gift.title, gift.story, size.y < LOW)
		if not gift.loss.is_empty():
			card.add_note(gift.loss, "warning", Tokens.bad())
		card.show_price(Amounts.money(gift.cost), not gift.is_possible and not gift.is_taken)
		if gift.is_taken:
			card.show_stamp(tr("PACKING_TAKEN"))
		elif gift.is_possible:
			card.show_button("REPORT_TAKE")
			card.button().set_meta(&"gift", gift.kind)
			card.wanted.connect(gift_wanted.emit.bind(gift.kind))
			if is_first:
				first = card.button()
				is_first = false
		_add_sheet(card)
