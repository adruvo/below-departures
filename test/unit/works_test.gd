extends GdUnitTestSuite

## Building works, the colours of the house, and what comes along from the last airport.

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
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, 1)
		for locale: String in ["en", "sk"]:
			TranslationServer.set_locale(locale)
			var screen: WorksScreen = _show_works(airport)
			for frame: int in 3:
				await get_tree().process_frame
			for card: ChoiceCard in screen.find_children("*", "ChoiceCard", true, false):
				var frame_box: Control = card.body.get_parent()
				assert_float(frame_box.get_combined_minimum_size().y).is_less_equal(card.size.y)
			assert_float(screen._panel.size.y).is_less_equal(1080.0)
			assert_float(screen._panel.size.x).is_less_equal(1920.0)
			screen.free()
		for work: Dictionary in WorkCatalog.of(airport):
			var title: String = WorkCatalog.title(str(work["id"]))
			assert_str(tr(title)).is_not_equal(title)


func test_a_work_is_paid_after_a_question_and_the_airline_calls() -> void:
	var airport: Airport = _rich("puddleton")
	var screen: WorksScreen = _show_works(airport)
	var built: Array[bool] = []
	screen.built.connect(built.append.bind(true))
	_card(screen, &"work", "used_tower").pressed.emit()
	var dialog: ConfirmDialog = _layer.get_child(-1)
	assert_bool(airport.sim.has_work("used_tower")).is_false()
	dialog.finished.emit(true)
	assert_bool(airport.sim.has_work("used_tower")).is_true()
	assert_array(built).is_equal([true])
	assert_array(Fields.list(airport.sim.books(), "offers")).contains(["air_show"])
	assert_str(WorkCatalog.waiting_airline(airport, "used_tower")).is_equal("Grey Goose Air")


func test_the_second_of_two_works_takes_stamps() -> void:
	var airport: Airport = _rich("costa_mirage")
	var screen: WorksScreen = _show_works(airport)
	assert_object(_card(screen, &"work", "new_gate")).is_not_null()
	_card(screen, &"work", "express_cart").pressed.emit()
	var dialog: ConfirmDialog = _layer.get_child(-1)
	assert_array(WorkCatalog.rivals(airport, WorkCatalog.find(airport, "express_cart"))).is_equal(
		[tr("WORK_NEW_GATE")]
	)
	dialog.finished.emit(true)
	assert_bool(airport.sim.has_work("express_cart")).is_true()
	assert_str(airport.order({"do": "build", "work": "new_gate"})).is_equal("chosen")
	await get_tree().process_frame
	assert_object(_card(screen, &"work", "new_gate")).is_not_null()
	assert_int(airport.sim.stamps_for("new_gate")).is_equal(2)
	assert_int(airport.sim.stamps_for("water_slide")).is_equal(0)
	assert_object(_card(screen, &"work", "water_slide")).is_not_null()


func test_a_machine_that_came_as_a_work_is_paid() -> void:
	var airport: Airport = _rich("puddleton")
	airport.order({"do": "build", "work": "milk_cart"})
	assert_int(PartCatalog.price(airport, "cart_start")).is_equal(0)
	assert_int(PartCatalog.price(airport, "belt")).is_equal(PartCatalog.cost("belt"))


func test_the_boiler_house_takes_the_pipes_away() -> void:
	var airport: Airport = _rich("meridian")
	var ducts: DuctView = auto_free(DuctView.new())
	add_child(ducts)
	ducts.set_up(airport)
	var before: int = airport.low_ground().size()
	assert_str(airport.order({"do": "build", "work": "boiler_house"})).is_empty()
	assert_int(airport.low_ground().size()).is_equal(before - 1)
	ducts.refresh()
	assert_int(ducts._count).is_equal(before - 1)
	assert_str(airport.order({"do": "build", "work": "underpass"})).is_equal("chosen")


func test_colours_that_are_paid_can_be_changed() -> void:
	var airport: Airport = _rich("puddleton")
	airport.order({"do": "build", "work": "livery_meadow"})
	var screen: WorksScreen = _show_works(airport)
	assert_int(Fields.whole(airport.sim.books(), "livery")).is_equal(1)
	screen._paint(0)
	assert_int(Fields.whole(airport.sim.books(), "livery")).is_equal(0)
	assert_str(airport.order({"do": "paint", "livery": 2})).is_equal("not_offered")


func test_money_of_the_last_airport_buys_two_things_for_the_next() -> void:
	var last: Airport = _rich("puddleton")
	var next: Airport = Airport.open("alpine_halt", 1)
	assert_bool(PackingScreen.has_choice(next, last)).is_true()
	var money: int = Fields.whole(last.sim.books(), "money")
	var screen: PackingScreen = PackingScreen.create(next, last)
	UiOverlay.open(_content, screen, _layer)
	_card(screen, &"gift", "work").pressed.emit()
	assert_bool(next.sim.has_work("big_eye")).is_true()
	assert_bool(_card(screen, &"gift", "work").disabled).is_true()
	_card(screen, &"gift", "stamp").pressed.emit()
	assert_bool(PackingScreen.has_choice(next, last)).is_false()
	var farewell: Dictionary = Fields.group(last.map, "farewell")
	var paid: int = Fields.whole(farewell, "work") + Fields.whole(farewell, "stamp")
	assert_int(Fields.whole(last.sim.books(), "money")).is_equal(money - paid)
	assert_int(Fields.whole(next.sim.books(), "stamps")).is_equal(1)


func test_nothing_comes_along_from_an_airport_without_a_goal() -> void:
	var last: Airport = Airport.open("puddleton", 1)
	assert_bool(PackingScreen.has_choice(Airport.open("alpine_halt", 1), last)).is_false()


func test_a_career_remembers_every_airport() -> void:
	var first: Airport = _rich("puddleton")
	assert_object(Career.before(first)).is_null()
	Career.keep(first)
	var second: Airport = Airport.open("alpine_halt", 1)
	assert_str(Career.before(second).id).is_equal("puddleton")
	Career.keep(second)
	assert_str(Career.open_current().id).is_equal("alpine_halt")


func _show_works(airport: Airport) -> WorksScreen:
	var screen: WorksScreen = WorksScreen.create(airport)
	UiOverlay.open(_content, screen, _layer)
	return screen


func _card(screen: NightScreen, key: StringName, id: String) -> ChoiceCard:
	for card: ChoiceCard in screen.find_children("*", "ChoiceCard", true, false):
		if card.get_meta(key) == id and not card.is_queued_for_deletion():
			return card
	return null


## An airport that has reached its goal and has more money than it needs.
func _rich(id: String) -> Airport:
	var saved: String = Airport.open(id, 1).sim.save_text()
	saved = RegEx.create_from_string('"money":\\d+').sub(saved, '"money":90000')
	return Airport.open(id, 1, saved.replace('"finished":false', '"finished":true'))
