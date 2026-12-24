class_name EndingScreen
extends NightScreen
## The last page of the campaign, on the evening everybody came home: all airports with their days,
## their bags and their medals, and the one number that nobody upstairs will ever hear.

signal menu_pressed

## Kept with the hints, so that the page comes once.
const SEEN: String = "ending"
const WIDTH: float = 1240.0
const CARD: Vector2 = Vector2(295.0, 236.0)
const PICTURE_HEIGHT: float = 116.0
const COLUMNS: int = 4
const COUNT_SECONDS: float = 2.5


## Whether the great contract of the last airport was just won for the first time.
static func is_due(airport: Airport) -> bool:
	var is_last: bool = airport.id == GameConfig.AIRPORTS[-1] and Session.is_career()
	return is_last and airport.sim.has_star() and not SaveProfile.has_seen_hint(Save.data, SEEN)


static func create() -> EndingScreen:
	var screen: EndingScreen = EndingScreen.new()
	screen.name = "EndingScreen"
	return screen


func _build() -> void:
	SaveProfile.mark_hint(Save.data, SEEN)
	_title("ENDING_TITLE", "ENDING_SMALL")
	Ui.paragraph(_page, "ENDING_TEXT", &"BodyLabel", WIDTH)
	var cards: GridContainer = GridContainer.new()
	cards.columns = COLUMNS
	for gap: StringName in [&"h_separation", &"v_separation"]:
		cards.add_theme_constant_override(gap, 18)
	_page.add_child(cards)
	var bags: int = 0
	var days: int = 0
	for id: String in GameConfig.AIRPORTS:
		_add_card(cards, id)
		bags += SaveProfile.carried(Save.data, id)
		days += SaveProfile.day(Save.data, id) - 1
	_add_total(bags, days)
	var foot: HBoxContainer = Ui.row(_page, 20)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "PAUSE_TO_MENU", &"SmallButton", func() -> void: menu_pressed.emit())
	UiOverlay.focus(Ui.button(foot, "ENDING_STAY", &"PrimaryButton", finish))


func _add_card(parent: Control, id: String) -> void:
	var card: VBoxContainer = Ui.column(parent, 6)
	card.custom_minimum_size = CARD
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(card, texture, PICTURE_HEIGHT)
	picture.custom_minimum_size = Vector2(CARD.x, PICTURE_HEIGHT)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Ui.label(card, "AIRPORT_" + id.to_upper(), &"BodyLabel").clip_text = true
	var numbers: Dictionary = {
		"days": SaveProfile.day(Save.data, id) - 1,
		"bags": Amounts.number(SaveProfile.carried(Save.data, id)),
	}
	Ui.label(card, tr("ENDING_CARD").format(numbers), &"DimLabel", false)
	MedalRows.add_earned(card, SaveProfile.medals(Save.data, id))


## The number runs up once. It is the sum of everything the player ever did.
func _add_total(bags: int, days: int) -> void:
	var line: Label = Ui.label(_page, "", &"PanelTitle", false)
	line.add_theme_color_override("font_color", Palette.ACCENT)
	var show_bags: Callable = func(count: float) -> void:
		line.text = tr("ENDING_TOTAL").format({"bags": Amounts.number(int(count)), "days": days})
	show_bags.call(float(bags))
	if not Juice.reduced_motion:
		var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(show_bags, 0.0, float(bags), COUNT_SECONDS)
