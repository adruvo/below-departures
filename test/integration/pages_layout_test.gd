extends GdUnitTestSuite

## Every page at every size of the interface and in every language: nothing leaves the picture, no
## word is cut, the way on is there and has the focus.

const CANVASES: Array[Vector2i] = [
	Vector2i(2400, 1350),
	Vector2i(1920, 1080),
	Vector2i(1920, 1200),
	Vector2i(1280, 720),
	Vector2i(1280, 800)
]
const PATIENCE: int = 40
const LICENCES: int = 120
## Some got what they had asked for, some did not.
const EVERYBODY: Array[String] = [
	"pleased_brass_band", "pleased_kids_club", "stone_went_home", "pleased_clockwork"
]

var _canvas: SubViewport
var _port: Port
var _won: Port
## A calendar with letters on the table, and a day on which much went wrong.
var _evening: Port
var _bad: Port
var _state: String


func before() -> void:
	Settings.use_path(create_temp_dir("pages").path_join("settings.cfg"))
	Save.use_path(create_temp_dir("pages_save").path_join("save.json"))
	Settings.set_reduced_motion(true)
	_port = _played("meridian", 3)
	_won = _played("puddleton", 9)
	_evening = _played("alpine_halt", 2)
	_bad = _played("alpine_halt", 4, false)


func after() -> void:
	Tongues.speak("en")
	Settings.set_reduced_motion(false)


## An airport on the evening after some days of the bot.
func _played(id: String, days: int, builds: bool = true) -> Port:
	var airport: Airport = Airport.open(id, 7)
	for day: int in days:
		if builds or day == 0:
			BotPlayer.prepare(airport)
		else:
			for letter: Letter in AirportReader.new(airport).contracts.offers():
				airport.order({"do": "sign_contract", "contract": letter.id})
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	return Port.new(airport)


func _pages() -> Dictionary[String, Callable]:
	return {
		"report": func() -> Page: return ReportPage.create(_port),
		"bad report": func() -> Page: return ReportPage.create(_bad),
		"letters": func() -> Page: return ContractPage.create(_evening),
		"contracts": func() -> Page: return ContractPage.create(_port),
		"signed": func() -> Page: return SignedPage.create(_port),
		"works": func() -> Page: return WorksPage.create(_port),
		"unlock": func() -> Page: return UnlockPage.create(_won),
		"airports": AirportsPage.create,
		"careers": CareersPage.create,
		"daily": func() -> Page: return DailyDesk.open_page(20000, 87),
		"goal": func() -> Page: return GoalPage.create("puddleton", "alpine_halt"),
		"blank page": BlankPage.create,
		"ending": func() -> Page: return EndingPage.create(FinaleGuests.of(EVERYBODY)),
		"lonely ending": func() -> Page: return EndingPage.create(),
		"demo end": DemoEndPage.create,
		"code": func() -> Page: return CodePage.create("airport"),
		"credits": CreditsPage.create,
		"pause": PausePage.create,
		"settings": SettingsPage.create,
		"question":
		func() -> Page: return ConfirmDialog.create("LAND_TITLE", "QUIT_TEXT", "LAND_BUY"),
		"warning":
		func() -> Page: return ConfirmDialog.warn("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM"),
	}


func _blame(what: String) -> void:
	assert_str(what).override_failure_message("%s: %s" % [_state, what]).is_empty()


func _lies_in_a_scroll(item: Control) -> bool:
	var above: Node = item.get_parent()
	while above != _canvas:
		if above is ScrollContainer:
			return true
		above = above.get_parent()
	return false


func _check(page: Page) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(1.0)
	for node: Node in page.find_children("*", "Control", true, false):
		var item: Control = node
		if not item.is_visible_in_tree() or item.size == Vector2.ZERO:
			continue
		var is_read: bool = item is Label or item is Button
		if is_read and not _lies_in_a_scroll(item) and not picture.encloses(_place_of(item)):
			_blame("%s '%s' leaves the picture at %s" % [item.name, _words(item), _place_of(item)])
		if item is Label:
			_check_words(item as Label)
			_check_holder(item as Label)


## A card is a button and does not grow with what lies on it by itself.
func _check_holder(label: Label) -> void:
	var above: Node = label.get_parent()
	while above != _canvas:
		if above is Button:
			var card: Button = above
			var place: Rect2 = card.get_global_transform().affine_inverse() * _place_of(label)
			if not Rect2(Vector2.ZERO, card.size).grow(1.0).encloses(place):
				_blame("'%s' leaves its card" % _words(label))
		above = above.get_parent()


## The box around it, tilted or not.
func _place_of(item: Control) -> Rect2:
	return item.get_global_transform() * Rect2(Vector2.ZERO, item.size)


func _words(item: Control) -> String:
	return item.atr(str(item.get("text"))).left(40)


func _check_words(label: Label) -> void:
	var text: String = label.atr(label.text)
	var font: Font = label.get_theme_font(&"font")
	var font_size: int = label.get_theme_font_size(&"font_size")
	var pieces: PackedStringArray = [text]
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		# The padding of the longer language hangs whole on the first and the last word. It counts
		# for the lines, a single word is measured without it.
		pieces = text.replace("\n", " ").replace("_", "").split(" ")
	for piece: String in pieces:
		var wide: float = (
			font.get_multiline_string_size(piece, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		)
		if wide > label.size.x + 1.0:
			_blame("'%s' needs %.0f and has %.0f" % [piece.left(60), wide, label.size.x])
	if label.get_visible_line_count() < label.get_line_count():
		_blame("'%s' misses lines" % text.left(60))


func _open(make: Callable) -> Page:
	var page: Page = make.call()
	_canvas.add_child(page)
	for frame: int in PATIENCE:
		if page.is_shown:
			break
		await await_idle_frame()
	page.show_all()
	if page is CreditsPage:
		# Its licences come later.
		for frame: int in LICENCES:
			await await_idle_frame()
	await await_idle_frame()
	await await_idle_frame()
	return page


func _try(name: String, make: Callable, size: Vector2i, language: String) -> void:
	_state = "%s, %s, %s" % [name, size, language]
	_canvas.size = size
	var page: Page = await _open(make)
	if page.first == null or not page.first.is_visible_in_tree():
		_blame("nothing to press")
	_check(page)
	if page is SettingsPage:
		for tab: StringName in SettingsPage.TABS:
			(page as SettingsPage).show_tab(tab)
			await await_idle_frame()
			await await_idle_frame()
			_state = "settings %s, %s, %s" % [tab, size, language]
			_check(page)
	page.free()


func test_every_page_fits_everywhere() -> void:
	_canvas = auto_free(SubViewport.new())
	add_child(_canvas)
	var pages: Dictionary[String, Callable] = _pages()
	for language: String in Tongues.ALL:
		Tongues.speak(language)
		for name: String in pages:
			for size: Vector2i in CANVASES:
				await _try(name, pages[name], size, language)


## The result, the worst cause, the wishes and the way on need no scrolling, whatever went wrong.
func test_a_bad_day_is_read_at_one_look() -> void:
	_canvas = auto_free(SubViewport.new())
	_canvas.size = Vector2i(1280, 800)
	add_child(_canvas)
	var page: ReportPage = await _open(func() -> Page: return ReportPage.create(_bad))
	assert_int(page.rows().size()).is_greater(1)
	assert_float(page.body.get_combined_minimum_size().y).is_less_equal(page.room_for_sheet())
	assert_bool(page.rows()[0].is_visible_in_tree()).is_true()
	assert_bool(page.rows()[1].is_visible_in_tree()).is_false()
	for verdict: WishVerdict in page.verdicts():
		assert_bool(verdict.is_visible_in_tree()).is_true()
	page.more_button().pressed.emit()
	assert_bool(page.rows()[1].is_visible_in_tree()).is_true()
