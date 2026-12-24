extends GdUnitTestSuite

## A new airport is an entry in content/index.json and files of its own.


func test_every_airport_has_all_its_files() -> void:
	assert_int(Catalog.airports().size()).is_greater_equal(8)
	for id: String in Catalog.airports():
		for path: String in ["content/airports/%s.json", "content/looks/%s.json"]:
			assert_bool(FileAccess.file_exists("res://" + path % id)).is_true()
		var picture: String = "res://assets/textures/airports/%s.png" % id
		assert_bool(ResourceLoader.exists(picture)).override_failure_message(picture).is_true()
		var key: String = "AIRPORT_" + id.to_upper()
		assert_str(tr(key)).override_failure_message(key).is_not_equal(key)


func test_no_file_waits_for_an_entry() -> void:
	for file: String in DirAccess.get_files_at("res://content/airports"):
		assert_bool(Catalog.airports().has(file.get_basename())).is_true()


## An update may put an airport before one that somebody plays already.
func test_an_airport_that_was_begun_stays_open() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.is_open(data, "fogmoor")).is_false()
	SaveProfile.store_airport(data, "fogmoor", 3, false, [0, 0, 0])
	assert_bool(SaveProfile.is_open(data, "fogmoor")).is_true()
	assert_bool(SaveProfile.is_open(data, "atlantis")).is_false()


func test_nobody_can_change_the_catalog_by_its_lists() -> void:
	var kinds: PackedStringArray = PartCatalog.kinds()
	kinds.append("cart_end")
	assert_bool(PartCatalog.kinds().has("cart_end")).is_false()
	var airports: PackedStringArray = Catalog.airports()
	airports.append("atlantis")
	assert_bool(Catalog.airports().has("atlantis")).is_false()


func test_every_part_of_the_build_bar_can_be_laid_and_bought() -> void:
	for kind: String in PartCatalog.kinds():
		assert_int(PartCatalog.index_of(kind)).is_greater_equal(0)
		assert_int(PartCatalog.cost(kind)).is_greater(0)
		assert_str(PartCatalog.sold_as(kind)).is_equal(kind)
	assert_str(PartCatalog.sold_as("cart_end")).is_equal("cart_start")
	assert_str(PartCatalog.sold_as("chute")).is_empty()
	assert_int(PartCatalog.lay_of("belt")).is_equal(PartCatalog.Lay.DRAG)
	assert_int(PartCatalog.lay_of("")).is_equal(PartCatalog.Lay.CLICK)
	assert_bool(PartCatalog.has_trait("diverter", PartCatalog.RULE)).is_true()
	assert_bool(PartCatalog.has_trait("chute", PartCatalog.RULE)).is_false()
