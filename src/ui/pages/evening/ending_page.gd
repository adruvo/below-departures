class_name EndingPage
extends BoardPage
## The last page of the campaign, on the evening everybody came home: all airports with their days,
## their bags and their medals, who came from there, and the one number that nobody upstairs will
## ever hear.

signal menu_pressed

const WIDTH: float = 1420.0
const PICTURE_HEIGHT: float = 116.0
const COLUMNS: int = 4
const FLAPS: float = 72.0

var _total: FlapText
var _cards: GridContainer
var _bags: String = ""
var _guests: Array[FinaleGuests.Guest] = []


## `guests` are those who stood on the glass that evening.
static func create(guests: Array[FinaleGuests.Guest] = []) -> EndingPage:
	var page: EndingPage = EndingPage.new()
	page.name = "EndingPage"
	page.width = WIDTH
	page.shade = 0.2
	page._guests = guests
	return page


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build]
	for id: String in Catalog.airports():
		steps.append(_add_card.bind(id))
	return steps


func _build() -> void:
	var line: HBoxContainer = Ui.row(head, 30)
	_title("ENDING_TITLE").reparent(line)
	(line.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bags: int = 0
	var days: int = 0
	for id: String in Catalog.airports():
		bags += SaveProfile.carried(Save.data, id)
		days += SaveProfile.day(Save.data, id) - 1
	_bags = Amounts.number(bags)
	_total = FlapText.create(_bags.length(), FLAPS)
	line.add_child(_total)
	Ui.paragraph(body, "ENDING_TEXT", &"PaperStory", 200.0)
	var words: String = tr("ENDING_TOTAL").format({"bags": _bags, "days": days})
	Ui.paragraph(body, words, &"PaperStrong", 200.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	_cards = GridContainer.new()
	_cards.columns = COLUMNS
	for gap: StringName in [&"h_separation", &"v_separation"]:
		_cards.add_theme_constant_override(gap, 18)
	body.add_child(_cards)
	Ui.button(foot, "PAUSE_TO_MENU", &"PlainButton", menu_pressed.emit)
	_push()
	_way_on("ENDING_STAY")


func _on_shown() -> void:
	_total.show_text(_bags)


func _add_card(id: String) -> void:
	var card: VBoxContainer = Ui.column(_cards, 4)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(card, texture, PICTURE_HEIGHT)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Ui.paragraph(card, "AIRPORT_" + id.to_upper(), &"PaperStrong", 120.0)
	var numbers: Dictionary = {
		"days": SaveProfile.day(Save.data, id) - 1,
		"bags": Amounts.number(SaveProfile.carried(Save.data, id)),
	}
	Ui.paragraph(card, tr("ENDING_CARD").format(numbers), &"PaperNote", 120.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	for guest: FinaleGuests.Guest in _guests:
		if guest.airport == id:
			Ui.paragraph(card, guest.came(), &"PaperSmall", 120.0)
	MedalBox.add_earned(card, SaveProfile.medals(Save.data, id))
