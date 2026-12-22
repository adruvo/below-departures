extends GdUnitTestSuite

## Every name the content uses has its picture, its color and its words in both languages.


func after_test() -> void:
	TranslationServer.set_locale("en")
	Palette.color_safe = false


func _translated(key: String) -> void:
	for locale: String in GameConfig.SUPPORTED_LOCALES:
		TranslationServer.set_locale(locale)
		(
			assert_str(tr(key))
			. override_failure_message("no %s text for %s" % [locale, key])
			. is_not_equal(key)
		)


func test_parts_have_prices_pictures_and_words() -> void:
	for kind: String in PartCatalog.kinds():
		assert_int(PartCatalog.index_of(kind)).is_greater_equal(0)
		assert_int(PartCatalog.cost(kind)).is_greater(0)
		assert_object(PartCatalog.thumbnail(kind)).is_not_null()
		_translated(PartCatalog.title(kind))
		_translated(PartCatalog.explanation(kind))


func test_airports_have_names_and_contracts_have_words() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, 1)
		_translated("AIRPORT_" + id.to_upper())
		for contract: Dictionary in Fields.list(airport.map, "contracts"):
			_translated(ContractText.title(str(contract["id"])))
			_translated(ContractText.story(str(contract["id"])))


func test_every_bag_kind_can_be_named_in_a_rule() -> void:
	for kind: String in SimWorld.bag_kinds():
		_translated(RuleText.KIND_KEYS[kind])
	for status: String in RuleText.STATUS_KEYS:
		_translated(RuleText.STATUS_KEYS[status])


func test_flights_have_their_own_symbol_and_no_color_twice_at_the_same_time() -> void:
	for id: String in GameConfig.AIRPORTS:
		for safe: bool in [false, true]:
			Palette.color_safe = safe
			var airport: Airport = Airport.open(id, 1)
			var symbols: Dictionary[int, bool] = {}
			for flight: int in airport.flight_defs.size():
				symbols[airport.flight_symbol(flight)] = true
				assert_object(Symbols.of(airport.flight_symbol(flight)).atlas).is_not_null()
				for other: int in flight:
					if FlightColors.meet(airport.flight_defs[flight], airport.flight_defs[other]):
						(
							assert_object(airport.flight_color(flight))
							. override_failure_message("%s: %d and %d" % [id, flight, other])
							. is_not_equal(airport.flight_color(other))
						)
			assert_int(symbols.size()).is_equal(airport.flight_defs.size())


func test_ink_can_be_read_on_every_flight() -> void:
	assert_object(FlightColors.ink_on(Color("ffc72c"))).is_equal(Palette.ACCENT_TEXT)
	assert_object(FlightColors.ink_on(Color("0072b2"))).is_equal(Palette.TEXT)


func test_content_files_are_objects() -> void:
	assert_dict(ContentFiles.parsed("parts.json")).is_not_empty()
	assert_str(ContentFiles.airport_text("puddleton")).contains("puddleton")
