extends GdUnitTestSuite

## Overlays, their legend, the signs over the machine and the hint card.

var _airport: Airport


func before_test() -> void:
	_airport = Airport.open("puddleton", 3)


func _overlay() -> FlowOverlay:
	var overlay: FlowOverlay = FlowOverlay.new()
	add_child(overlay)
	auto_free(overlay)
	overlay.set_up(_airport)
	return overlay


func test_one_overlay_at_a_time() -> void:
	var overlay: FlowOverlay = _overlay()
	overlay.toggle(FlowOverlay.Mode.HEAT)
	assert_int(overlay.mode).is_equal(FlowOverlay.Mode.HEAT)
	overlay.toggle(FlowOverlay.Mode.LATE)
	assert_int(overlay.mode).is_equal(FlowOverlay.Mode.LATE)
	overlay.toggle(FlowOverlay.Mode.LATE)
	assert_int(overlay.mode).is_equal(FlowOverlay.Mode.NONE)


func test_the_legend_is_there_with_its_overlay() -> void:
	var overlay: FlowOverlay = _overlay()
	var legend: OverlayLegend = OverlayLegend.new()
	add_child(legend)
	auto_free(legend)
	legend.set_up(_airport, overlay)
	assert_bool(legend.visible).is_false()
	overlay.toggle(FlowOverlay.Mode.HEAT)
	assert_bool(legend.visible).is_true()
	overlay.toggle(FlowOverlay.Mode.HEAT)
	assert_bool(legend.visible).is_false()


func test_bags_are_late_once_their_door_is_shut() -> void:
	assert_array(_airport.sim.damages()).is_empty()
	_airport.order({"do": "edit", "remove": [[12, 5]], "place": []})
	_airport.order({"do": "open_day"})
	_airport.run(86 * 20)
	var damage: Dictionary = _airport.sim.damages()[0]
	assert_int(Fields.whole(damage, "bags")).is_greater(0)
	assert_str(str(damage["cause"])).is_equal("dead_end")
	assert_vector(CauseText.place(damage)).is_equal(Vector2i(11, 5))


func test_neighbours_with_the_same_rule_share_a_sign() -> void:
	var signs: SignView = SignView.new()
	add_child(signs)
	auto_free(signs)
	signs.set_up(_airport)
	var rule: Dictionary = {"by": "flight", "flights": [0]}
	var other: Dictionary = {"by": "flight", "flights": [1]}
	_airport.order(
		{"do": "edit", "place": [_diverter(4, rule), _diverter(6, rule), _diverter(12, rule)]}
	)
	signs.rebuild()
	assert_int(_signs_in(signs)).is_equal(2)
	_airport.order({"do": "edit", "place": [_diverter(6, other)]})
	signs.rebuild()
	assert_int(_signs_in(signs)).is_equal(3)


func test_a_hint_that_waits_for_nothing_leaves() -> void:
	var card: HintCard = HintCard.new()
	add_child(card)
	auto_free(card)
	var gone: Array[bool] = []
	card.dismissed.connect(func() -> void: gone.append(true))
	card.show_hint("HINT_WATCH")
	card._process(HintCard.LIFETIME + 1.0)
	assert_array(gone).is_empty()
	card.show_hint("HINT_DONE", null, false)
	card._process(HintCard.LIFETIME - 1.0)
	assert_array(gone).is_empty()
	card._process(2.0)
	assert_array(gone).is_not_empty()


func test_a_walker_follows_its_way() -> void:
	var figures: Figures = auto_free(Figures.inside(AABB(Vector3.ZERO, Vector3.ONE * 9.0)))
	figures.add_model("passenger_0", 1)
	var walker: Figure = figures.take("passenger_0")
	walker.level = -1.0
	var there: Array[bool] = []
	var way: PackedVector2Array = PackedVector2Array([Vector2(3.0, 0.0), Vector2(3.0, 2.0)])
	figures.walk(walker, way, 0.0, func() -> void: there.append(true))
	var frames: int = 0
	while there.is_empty() and frames < 1000:
		figures.pass_time(0.05)
		frames += 1
	assert_vector(walker.at(figures.clock)).is_equal_approx(Vector2(3.0, 2.0), Vector2.ONE * 0.01)
	assert_float(frames * 0.05).is_equal_approx(5.0 / Figure.SPEED, 0.11)
	assert_float(walker.stand().origin.y).is_equal(-1.0)


func test_land_for_sale_becomes_own_land() -> void:
	assert_int(_airport.own_land().size()).is_equal(1)
	assert_int(_airport.parcel_for_sale(Vector2i(30, 5))).is_equal(1)
	assert_int(_airport.parcel_for_sale(Vector2i(5, 5))).is_equal(-1)
	assert_str(_airport.order({"do": "buy_parcel", "parcel": 1})).is_empty()
	assert_int(_airport.own_land().size()).is_equal(2)
	assert_int(_airport.parcel_for_sale(Vector2i(30, 5))).is_equal(-1)


func _diverter(y: int, rule: Dictionary) -> Dictionary:
	return {"kind": "diverter", "cell": [y + 5, 10], "dir": "east", "config": {"rule": rule}}


func _signs_in(view: SignView) -> int:
	var is_sign: Callable = func(node: Node) -> bool:
		return node is RuleSign and not node.is_queued_for_deletion()
	return view.get_children().filter(is_sign).size()
