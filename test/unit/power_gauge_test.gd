extends GdUnitTestSuite

## The gauge is there where power is short, and only there.


func _gauge_of(id: String) -> PowerGauge:
	var airport: Airport = Airport.open(id, 1)
	var gauge: PowerGauge = PowerGauge.new()
	add_child(gauge)
	auto_free(gauge)
	gauge.show_power(airport.sim.power())
	return gauge


func test_only_the_cold_airport_counts_power() -> void:
	assert_bool(_gauge_of("puddleton").visible).is_false()
	assert_bool(_gauge_of("aurora_north").visible).is_true()


func test_it_says_what_is_used_and_what_there_is() -> void:
	var gauge: PowerGauge = _gauge_of("aurora_north")
	gauge.show_power(Vector2i(300, 2200))
	var label: Label = gauge.find_children("*", "Label", true, false)[0]
	assert_str(label.text).is_equal("300 / 2200 kW")


func test_the_clock_never_covers_it() -> void:
	var airport: Airport = Airport.open("aurora_north", 1)
	var sheet: Control = auto_free(Control.new())
	add_child(sheet)
	sheet.size = Vector2(1920.0, 1080.0)
	var hud: Hud = Hud.new()
	sheet.add_child(hud)
	var overlay: FlowOverlay = auto_free(FlowOverlay.new())
	hud.set_up(airport, BuildTool.new(airport), overlay)
	airport.order({"do": "open_day"})
	hud.refresh()
	var books: Dictionary = airport.sim.books()
	books["money"] = 123456
	hud.purse.show_books(books, 15)
	hud.clock.show_time(airport, Pace.new(), 14)
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(hud.power.get_global_rect().intersects(hud.clock.get_global_rect())).is_false()
