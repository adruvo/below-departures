class_name UnlockPage
extends CardsPage
## A stamp buys one of three groups of parts.

signal unlocked

const LOW: float = 900.0

var _port: Port


static func create(port: Port) -> UnlockPage:
	var page: UnlockPage = UnlockPage.new()
	page.name = "UnlockPage"
	page._port = port
	return page


## The card of a group, by its place in the airport file.
func card_of(group: int) -> PartCard:
	for sheet: PartCard in sheets:
		if sheet.button().get_meta(&"group") == group:
			return sheet
	return null


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build]
	for offer: PartOffer in _port.read.contracts.unlocks():
		steps.append(_add_offer.bind(offer))
	return steps


func _build() -> void:
	var is_choice: bool = _port.read.contracts.unlocks().size() > 1
	_title("UNLOCK_TITLE", "UNLOCK_TEXT" if is_choice else "UNLOCK_TEXT_LAST")
	first = Ui.button(foot, "UNLOCK_LATER", &"LooseButton", finish)


func _add_offer(offer: PartOffer) -> void:
	var kind: String = offer.kinds[0]
	var card: PartCard = PartCard.create(
		PartCatalog.thumbnail(kind),
		PartCatalog.title(kind),
		PartCatalog.explanation(kind),
		size.y < LOW
	)
	if not offer.rate.is_empty():
		card.add_note(offer.rate, "held", Tokens.INK_SOFT)
	card.show_button("UNLOCK_TAKE")
	card.button().set_meta(&"group", offer.group)
	card.wanted.connect(_unlock.bind(offer.group))
	if sheets.is_empty():
		first = card.button()
	_add_sheet(card)


func _unlock(group: int) -> void:
	if _port.orders.unlock(group).is_empty():
		Audio.play(&"stamp")
		unlocked.emit()
		finish()
