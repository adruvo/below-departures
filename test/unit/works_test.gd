extends GdUnitTestSuite

## Building works, the colours of the house, and what comes along from the last airport.

const NOTHING: String = '{"card":"","signed":[],"refused":[]}'

var _content: Control
var _layer: Node


func before() -> void:
	Settings.use_path(create_temp_dir("works").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)


func after() -> void:
	Settings.set_reduced_motion(false)
	TranslationServer.set_locale("en")


func before_test() -> void:
	Save.use_path(create_temp_dir("works").path_join("save.json"))
	_content = auto_free(Control.new())
	_layer = auto_free(Node.new())
	add_child(_content)
	add_child(_layer)


func test_every_work_has_its_words_its_picture_and_fits_on_its_card() -> void:
	for id: String in Catalog.airports():
		var airport: Airport = Airport.open(id, 1)
		for locale: String in ["en", "sk"]:
			TranslationServer.set_locale(locale)
			var page: WorksPage = await _show_works(airport)
			for card: Node in page.find_children("*", "WorkCard", true, false):
				var shown: WorkCard = card
				var held: Control = shown.get_child(0)
				assert_float(held.get_combined_minimum_size().y).is_less_equal(shown.size.y)
			assert_float(page.board.get_rect().end.y).is_less_equal(page.size.y)
			page.free()
		for work: Dictionary in WorkCatalog.of(airport):
			var title: String = WorkCatalog.title(str(work["id"]))
			assert_str(tr(title)).is_not_equal(title)


func test_a_work_is_chosen_and_paid_and_the_airline_calls() -> void:
	var airport: Airport = _rich("puddleton")
	var page: WorksPage = await _show_works(airport)
	var built: Array[bool] = []
	page.built.connect(built.append.bind(true))
	page.button_of("used_tower").pressed.emit()
	assert_bool(airport.sim.has_work("used_tower")).is_false()
	page.build_button().pressed.emit()
	assert_bool(airport.sim.has_work("used_tower")).is_true()
	assert_array(built).is_equal([true])
	assert_array(Fields.list(airport.sim.books(), "offers")).contains(["air_show"])
	assert_str(WorkCatalog.waiting_airline(airport, "used_tower")).is_equal("Grey Goose Air")


## The page comes by itself on one evening. Whoever has no money yet chooses, and the till shows it.
func test_the_town_comes_once_with_its_plans() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	assert_bool(AirportReader.new(airport).till.has_works).is_false()
	var saved: String = airport.sim.save_text()
	var played: PackedStringArray = [NOTHING, NOTHING, NOTHING, NOTHING]
	saved = saved.replace('"played":[]', '"played":[%s]' % ",".join(played))
	airport = Airport.open("puddleton", 1, saved)
	var port: Port = Port.new(airport)
	assert_bool(port.read.till.has_works and port.read.evening.is_works_evening()).is_true()
	var page: WorksPage = await _show_works(airport)
	page.button_of("milk_cart").pressed.emit()
	assert_str(page.build_button().text).is_equal(tr("WORKS_SAVE_FOR"))
	page.build_button().pressed.emit()
	port.read.look_at_all()
	assert_str(port.read.till.saving_id).is_equal("milk_cart")
	assert_bool(port.read.evening.is_works_evening()).is_false()
	var tag: PurseTag = auto_free(PurseTag.new())
	add_child(tag)
	tag.set_up(port)
	assert_str(tag.saving_text()).contains(Amounts.money(3500))


## "Its contract is on your desk": then it lies there.
func test_an_airline_that_calls_lies_on_the_desk() -> void:
	var airport: Airport = _rich("puddleton")
	var page: WorksPage = await _show_works(airport)
	page.button_of("used_tower").pressed.emit()
	page.build_button().pressed.emit()
	assert_bool(page.has_called).is_true()
	var offers: Array[Letter] = AirportReader.new(airport).contracts.offers()
	assert_bool(offers.any(func(offer: Letter) -> bool: return offer.id == "air_show")).is_true()


func test_the_second_of_two_works_takes_stamps() -> void:
	var airport: Airport = _rich("costa_mirage")
	var page: WorksPage = await _show_works(airport)
	assert_object(page.button_of("new_gate")).is_not_null()
	page.button_of("express_cart").pressed.emit()
	assert_array(WorkCatalog.rivals(airport, WorkCatalog.find(airport, "express_cart"))).is_equal(
		[tr("WORK_NEW_GATE")]
	)
	page.build_button().pressed.emit()
	assert_bool(airport.sim.has_work("express_cart")).is_true()
	assert_str(airport.order({"do": "build", "work": "new_gate"})).is_equal("chosen")
	page.button_of("new_gate").pressed.emit()
	assert_bool(page.build_button().disabled).is_true()
	assert_bool(page._why.visible).is_true()
	assert_str(page._why.text).is_equal("ERROR_CHOSEN")
	assert_int(airport.sim.stamps_for("new_gate")).is_equal(2)
	assert_int(airport.sim.stamps_for("water_slide")).is_equal(0)
	assert_object(page.button_of("water_slide")).is_not_null()


func test_a_landmark_is_looked_at_before_it_is_paid() -> void:
	var page: WorksPage = await _show_works(_rich("puddleton"))
	var looks: Array[String] = []
	page.look_wanted.connect(looks.append)
	page.button_of("duck_pond").pressed.emit()
	page.see_button().pressed.emit()
	assert_bool(page.is_looking()).is_true()
	assert_bool(page.board.visible).is_false()
	page._leave()
	assert_bool(page.is_looking()).is_false()
	assert_array(looks).is_equal(["duck_pond", ""])


func test_a_machine_that_came_as_a_work_is_paid() -> void:
	var airport: Airport = _rich("puddleton")
	airport.order({"do": "build", "work": "milk_cart"})
	assert_int(PartCatalog.price(airport, "cart_start")).is_equal(0)
	assert_int(PartCatalog.price(airport, "belt")).is_equal(PartCatalog.cost("belt"))


func test_the_boiler_house_takes_the_pipes_away() -> void:
	var airport: Airport = _rich("meridian")
	var ducts: DuctView = auto_free(DuctView.new())
	add_child(ducts)
	ducts.set_up(ViewStage.of(airport))
	var before: int = Land.low(airport).size()
	assert_str(airport.order({"do": "build", "work": "boiler_house"})).is_empty()
	assert_int(Land.low(airport).size()).is_equal(before - 1)
	ducts.refresh_books()
	assert_int(ducts._count).is_equal(before - 1)
	assert_str(airport.order({"do": "build", "work": "underpass"})).is_equal("chosen")


func test_colours_that_are_paid_can_be_changed() -> void:
	var airport: Airport = _rich("puddleton")
	airport.order({"do": "build", "work": "livery_meadow"})
	var page: WorksPage = await _show_works(airport)
	assert_int(Fields.whole(airport.sim.books(), "livery")).is_equal(1)
	for work: WorkNow in Port.new(airport).read.works.liveries():
		if work.livery == 0:
			page.button_of(work.id).pressed.emit()
	assert_int(Fields.whole(airport.sim.books(), "livery")).is_equal(0)
	assert_str(airport.order({"do": "paint", "livery": 2})).is_equal("not_offered")


func test_money_of_the_last_airport_buys_two_things_for_the_next() -> void:
	var last: Airport = _rich("puddleton")
	var next: Airport = Airport.open("alpine_halt", 1)
	var unpacking: Unpacking = Unpacking.new(next, last)
	assert_bool(unpacking.has_choice()).is_true()
	var money: int = Fields.whole(last.sim.books(), "money")
	var page: PackingPage = unpacking.page()
	await _show(page)
	page.button_of("work").pressed.emit()
	assert_bool(next.sim.has_work("big_eye")).is_true()
	assert_object(page.button_of("work")).is_null()
	page.button_of("stamp").pressed.emit()
	assert_bool(unpacking.has_choice()).is_false()
	var farewell: Dictionary = Fields.group(last.map, "farewell")
	var paid: int = Fields.whole(farewell, "work") + Fields.whole(farewell, "stamp")
	assert_int(Fields.whole(last.sim.books(), "money")).is_equal(money - paid)
	assert_int(Fields.whole(next.sim.books(), "stamps")).is_equal(1)


func test_nothing_comes_along_from_an_airport_without_a_goal() -> void:
	var last: Airport = Airport.open("puddleton", 1)
	assert_bool(Unpacking.new(Airport.open("alpine_halt", 1), last).has_choice()).is_false()


func test_a_career_remembers_every_airport() -> void:
	var first: Airport = _rich("puddleton")
	assert_object(Career.before(first)).is_null()
	Career.keep(first)
	var second: Airport = Airport.open("alpine_halt", 1)
	assert_str(Career.before(second).id).is_equal("puddleton")
	Career.keep(second)
	assert_str(Career.open_current().id).is_equal("alpine_halt")


func _show(page: Page) -> void:
	UiOverlay.open(_content, page, _layer)
	while not page.is_shown:
		await get_tree().process_frame


func _show_works(airport: Airport) -> WorksPage:
	var page: WorksPage = WorksPage.create(Port.new(airport))
	await _show(page)
	return page


## An airport that has reached its goal and has more money than it needs.
func _rich(id: String) -> Airport:
	var saved: String = Airport.open(id, 1).sim.save_text()
	saved = RegEx.create_from_string('"money":\\d+').sub(saved, '"money":90000')
	# The evening of the building works lies behind.
	var played: PackedStringArray = []
	played.resize(6)
	played.fill(NOTHING)
	saved = saved.replace('"played":[]', '"played":[%s]' % ",".join(played))
	return Airport.open(id, 1, saved.replace('"finished":false', '"finished":true'))


## The cards of the great question are seen whole, however small the picture and large the words.
func test_the_cards_fit_on_a_small_page() -> void:
	var canvas: SubViewport = auto_free(SubViewport.new())
	canvas.size = Vector2i(1280, 800)
	add_child(canvas)
	var page: WorksPage = WorksPage.create(Port.new(Airport.open("meridian", 1)))
	canvas.add_child(page)
	for frame: int in 20:
		await get_tree().process_frame
	assert_float(page._cards.size.y).is_less(page._scroll.size.y)
