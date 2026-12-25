extends GdUnitTestSuite

## The order of a tower as a panel gets it and as the rules take it.


func before_test() -> void:
	TranslationServer.set_locale("en")


func after() -> void:
	TranslationServer.set_locale("en")


func test_a_lead_keeps_the_order_and_an_order_keeps_the_lead() -> void:
	var config: Dictionary = TowerOrder.of(TowerOrder.LAST, "box").to_config(12)
	assert_int(TowerOrder.lead_of(config)).is_equal(12)
	var order: TowerOrder = TowerOrder.read(config)
	assert_str(order.by).is_equal(TowerOrder.LAST)
	assert_str(order.kind).is_equal("box")
	assert_str(order.short()).is_equal("Last: Box")
	assert_dict(TowerOrder.read(config).to_config(4)).is_equal(
		{"order": {"lead": 4, "order": {"last": "box"}}}
	)


func test_whoever_has_no_order_says_nothing() -> void:
	for config: Dictionary in [{}, {"lead": 8}, {"rule": {"by": "none"}}]:
		assert_str(TowerOrder.read(config).short()).is_empty()
	assert_dict(TowerOrder.of(TowerOrder.ANY, "box").to_config(8)).is_equal({"lead": 8})
