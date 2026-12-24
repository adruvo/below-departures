class_name CareersScreen
extends NightScreen
## Three careers side by side, so that nobody has to start over for somebody else in the house.

const CARD: Vector2 = Vector2(400.0, 400.0)
const PICTURE_HEIGHT: float = 170.0


static func create() -> CareersScreen:
	var screen: CareersScreen = CareersScreen.new()
	screen.name = "CareersScreen"
	return screen


func _build() -> void:
	_title("CAREERS_TITLE", "CAREERS_SMALL")
	var cards: HBoxContainer = Ui.row(_page, 20)
	for slot: int in SaveProfile.CAREERS:
		_add_career(cards, slot)
	var foot: HBoxContainer = Ui.row(_page)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "COMMON_BACK", &"SmallButton", finish)


func _add_career(parent: Control, slot: int) -> void:
	var column: VBoxContainer = Ui.column(parent, 10)
	var card: ChoiceCard = ChoiceCard.create(column, CARD)
	card.set_meta(&"slot", slot)
	card.pressed.connect(_play.bind(slot))
	var career: Dictionary = SaveProfile.career_in(Save.data, slot)
	var id: String = SaveProfile.current(career)
	var is_empty: bool = not Edition.airports().has(id)
	var number: Dictionary = {"number": slot + 1}
	Ui.label(card.body, tr("CAREERS_NUMBER").format(number), &"SectionLabel", false)
	if is_empty:
		Ui.paragraph(card.body, "CAREERS_EMPTY", &"PanelTitle", CARD.x - 60.0)
	else:
		_describe(card.body, career, id)
	var start_over: Button = Ui.button(column, "CAREERS_CLEAR", &"SmallButton", _ask.bind(slot))
	start_over.set_meta(&"clears", slot)
	start_over.disabled = is_empty
	if slot == SaveProfile.slot(Save.data):
		UiOverlay.focus(card)


func _describe(parent: Control, career: Dictionary, id: String) -> void:
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(parent, texture, PICTURE_HEIGHT)
	picture.size_flags_horizontal = Control.SIZE_FILL
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Ui.paragraph(parent, "AIRPORT_" + id.to_upper(), &"PanelTitle", CARD.x - 60.0)
	var finished: int = 0
	for airport: String in GameConfig.AIRPORTS:
		finished += 1 if SaveProfile.is_finished(career, airport) else 0
	var words: Dictionary = {
		"day": SaveProfile.day(career, id), "count": finished, "all": GameConfig.AIRPORTS.size()
	}
	Ui.label(parent, tr("CAREERS_STATE").format(words), &"DimLabel", false)


func _play(slot: int) -> void:
	SaveProfile.switch_career(Save.data, slot)
	Session.play_career()
	Save.save_game()
	SceneRouter.go_to_game()


func _ask(slot: int) -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"NEW_GAME_TITLE", "NEW_GAME_TEXT", "NEW_GAME_CONFIRM"
	)
	UiOverlay.open(self, dialog, get_parent())
	dialog.finished.connect(
		func(confirmed: bool) -> void:
			if confirmed:
				SaveProfile.clear_career(Save.data, slot)
				Save.clear_worlds(slot)
				Save.save_game()
			Ui.clear(_page)
			_build()
	)
