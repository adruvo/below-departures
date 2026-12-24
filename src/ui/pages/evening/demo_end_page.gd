class_name DemoEndPage
extends BoardPage
## The last page of the demo. It thanks, says that nothing is lost, and shows the way to the shop.

const WIDTH: float = 980.0
const PICTURE_HEIGHT: float = 104.0
## Airports in the row of postcards. The last one stays a surprise.
const SHOWN: int = 7

var _cards: HBoxContainer


static func create() -> DemoEndPage:
	var page: DemoEndPage = DemoEndPage.new()
	page.name = "DemoEndPage"
	page.width = WIDTH
	return page


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build]
	for id: String in GameConfig.AIRPORTS.slice(Edition.DEMO_AIRPORTS, SHOWN):
		steps.append(_add_picture.bind(id))
	return steps


func _add_picture(id: String) -> void:
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(_cards, texture, PICTURE_HEIGHT)
	picture.custom_minimum_size.x = 90.0
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


func _build() -> void:
	_title("DEMO_TITLE", "DEMO_SMALL")
	Ui.paragraph(body, "DEMO_TEXT", &"PaperStory", 200.0)
	_cards = Ui.row(body, 10)
	Ui.paragraph(body, "DEMO_SAVE", &"PaperBody", 200.0)
	first = Ui.button(foot, "PAUSE_TO_MENU", &"PlainButton", finish)
	_push()
	_way_on("DEMO_SHOP", _open_shop)


func _open_shop() -> void:
	if not Platform.backend.open_store_page():
		Events.toast_requested.emit("DEMO_NO_SHOP")
