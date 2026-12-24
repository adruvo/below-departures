class_name CareersPage
extends BoardPage
## Three careers, so that nobody has to start over for somebody else in the house.

signal career_chosen(slot: int)

const WIDTH: float = 980.0
const PICTURE: Vector2 = Vector2(200.0, 112.0)

var _list: VBoxContainer


static func create() -> CareersPage:
	var page: CareersPage = CareersPage.new()
	page.name = "CareersPage"
	page.width = WIDTH
	return page


func _build() -> void:
	_title("CAREERS_TITLE", "CAREERS_SMALL")
	_list = Ui.column(body, 0)
	_fill()
	Ui.button(foot, "COMMON_BACK", &"PlainButton", finish)


func _fill() -> void:
	Ui.clear(_list)
	for slot: int in SaveProfile.CAREERS:
		_add_career(slot)
	if is_shown:
		UiOverlay.focus(first)


func _add_career(slot: int) -> void:
	var career: Dictionary = SaveProfile.career_in(Save.data, slot)
	var id: String = SaveProfile.current(career)
	var is_empty: bool = not Edition.airports().has(id)
	var row: HBoxContainer = Ui.row(Ui.panel(_list, &"PaperRow"), 20)
	row.custom_minimum_size.y = PICTURE.y + 12.0
	var picture: Control = Control.new()
	if not is_empty:
		var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
		var shown: TextureRect = Ui.picture(row, texture, PICTURE.y)
		shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		shown.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.queue_free()
		picture = shown
	else:
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.draw.connect(_draw_empty.bind(picture))
		row.add_child(picture)
	picture.custom_minimum_size = PICTURE
	var words: VBoxContainer = Ui.column(row, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.label(words, tr("CAREERS_NUMBER").format({"number": slot + 1}), &"PaperNote", false)
	Ui.paragraph(
		words, "CAREERS_EMPTY" if is_empty else "AIRPORT_" + id.to_upper(), &"PaperLead", 160.0
	)
	if not is_empty:
		Ui.paragraph(words, _state_of(career, id), &"PaperSmall", 160.0).auto_translate_mode = (
			Node.AUTO_TRANSLATE_MODE_DISABLED
		)
		var clear: Button = Ui.button(row, "CAREERS_CLEAR", &"PlainSmall", _ask.bind(slot))
		clear.set_meta(&"clears", slot)
		clear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var is_mine: bool = slot == SaveProfile.slot(Save.data)
	var look: StringName = &"GoButton" if is_mine else &"PlainButton"
	var text: String = "MENU_PLAY" if is_empty else "MENU_CONTINUE"
	var play: Button = Ui.button(row, text, look, career_chosen.emit.bind(slot))
	play.set_meta(&"slot", slot)
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_mine:
		first = play


## A place where a picture will hang one day.
static func _draw_empty(picture: Control) -> void:
	var frame: Rect2 = Rect2(Vector2.ZERO, picture.size).grow(-2.0)
	var corners: PackedVector2Array = [
		frame.position,
		Vector2(frame.end.x, frame.position.y),
		frame.end,
		Vector2(frame.position.x, frame.end.y)
	]
	for index: int in 4:
		picture.draw_dashed_line(
			corners[index], corners[(index + 1) % 4], Tokens.PAPER_LINE, 3.0, 9.0
		)


static func _state_of(career: Dictionary, id: String) -> String:
	var finished: int = 0
	for airport: String in GameConfig.AIRPORTS:
		finished += 1 if SaveProfile.is_finished(career, airport) else 0
	var words: Dictionary = {
		"day": SaveProfile.day(career, id), "count": finished, "all": GameConfig.AIRPORTS.size()
	}
	return TranslationServer.translate("CAREERS_STATE").format(words)


func _ask(slot: int) -> void:
	var dialog: ConfirmDialog = ConfirmDialog.warn(
		"NEW_GAME_TITLE", "NEW_GAME_TEXT", "NEW_GAME_CONFIRM"
	)
	UiOverlay.open(self, dialog, get_parent())
	dialog.finished.connect(
		func(confirmed: bool) -> void:
			if confirmed:
				SaveProfile.clear_career(Save.data, slot)
				Save.clear_worlds(slot)
				Save.save_game()
			_fill()
	)
