class_name DemoEndScreen
extends NightScreen
## The last page of the demo. It thanks, says that nothing is lost, and shows the way to the shop.

const WIDTH: float = 760.0
const PICTURE: Vector2 = Vector2(180.0, 112.0)
## Airports in the row of postcards. The last one stays a surprise.
const SHOWN: int = 7


static func create() -> DemoEndScreen:
	var screen: DemoEndScreen = DemoEndScreen.new()
	screen.name = "DemoEndScreen"
	return screen


func _build() -> void:
	_title("DEMO_TITLE", "DEMO_SMALL")
	Ui.paragraph(_page, "DEMO_TEXT", &"BodyLabel", WIDTH)
	var cards: HBoxContainer = Ui.row(_page, 12)
	for id: String in GameConfig.AIRPORTS.slice(Edition.DEMO_AIRPORTS, SHOWN):
		var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
		var picture: TextureRect = Ui.picture(cards, texture, PICTURE.y)
		picture.custom_minimum_size = PICTURE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Ui.paragraph(_page, "DEMO_SAVE", &"DimLabel", WIDTH)
	var foot: HBoxContainer = Ui.row(_page, 20)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var menu: Button = Ui.button(foot, "PAUSE_TO_MENU", &"SmallButton", finish)
	var shop: Button = Ui.button(foot, "DEMO_SHOP", &"PrimaryButton", _open_shop)
	UiOverlay.focus(shop if shop.visible else menu)


func _open_shop() -> void:
	if not Platform.backend.open_store_page():
		Events.toast_requested.emit("DEMO_NO_SHOP")
