extends GdUnitTestSuite

## The gauge is there where power is short, and only there.


func before_test() -> void:
	TranslationServer.set_locale("en")


func _gauge_of(id: String) -> PowerGauge:
	var airport: Airport = Airport.open(id, 1)
	var gauge: PowerGauge = PowerGauge.new()
	add_child(gauge)
	auto_free(gauge)
	gauge.show_fuse(airport.sim.fuse(), airport.is_day())
	return gauge


func test_only_the_cold_airport_counts_power() -> void:
	assert_bool(_gauge_of("puddleton").visible).is_false()
	assert_bool(_gauge_of("aurora_north").visible).is_true()


func test_it_says_what_is_used_and_what_there_is() -> void:
	var gauge: PowerGauge = _gauge_of("aurora_north")
	var label: Label = gauge.find_children("*", "Label", true, false)[0]
	var fuse: Dictionary = {"limit": 1200, "draw": 300, "peak": 1400, "heat": 0, "dark": 0.0}
	gauge.show_fuse(fuse, true)
	assert_str(label.text).is_equal("300 / 1200 kW")
	gauge.show_fuse(fuse, false)
	assert_str(label.text).is_equal("Yesterday up to 1400 / 1200 kW")
	fuse["dark"] = 7.2
	gauge.show_fuse(fuse, true)
	assert_str(label.text).is_equal("Dark for 8 s")


func test_the_clock_never_covers_it() -> void:
	var airport: Airport = Airport.open("aurora_north", 1)
	var sheet: Control = auto_free(Control.new())
	add_child(sheet)
	sheet.size = Vector2(1920.0, 1080.0)
	var hud: Hud = Hud.new()
	sheet.add_child(hud)
	var tool: BuildTool = BuildTool.new(airport)
	hud.set_up(airport, tool)
	var overlay: FlowOverlay = auto_free(FlowOverlay.new())
	UiLink.set_up_panels(hud, airport, tool, overlay)
	airport.order({"do": "open_day"})
	hud.refresh()
	var books: Dictionary = airport.sim.books()
	books["money"] = 123456
	hud.purse.show_books(books, 15)
	hud.clock.show_time(airport, Pace.new(), 14)
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(hud.power.get_global_rect().intersects(hud.clock.get_global_rect())).is_false()
