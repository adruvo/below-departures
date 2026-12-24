extends GdUnitTestSuite

## Every airport has a look, and a look names only models and shader values that exist.

## Works that are to be seen elsewhere: on belts, between the machines, at a gate.
const WITHOUT_LANDMARK: PackedStringArray = ["livery", "machine", "stand"]
const LISTS: PackedStringArray = ["walls", "leftovers", "decor", "trees"]
const SINGLE: PackedStringArray = [
	"wall_plain", "wall_lamp", "pillar", "lamp", "front", "bench", "plant"
]
const DRESSED: Dictionary[String, String] = {
	"floor": "pit_floor", "land": "apron", "sky": "sky", "surround": "surround"
}
## Read by the scripts, not by the shader.
const FOR_SCRIPTS: PackedStringArray = ["depth", "lane_letters", "yard"]
## Half the depth of a check-in hall: both lines, and the people in them with their bags.
const HALL_HALF: float = 1.45


func test_every_airport_has_a_look_of_its_own() -> void:
	var seen: Array[String] = []
	for id: String in GameConfig.AIRPORTS:
		var look: AirportLook = AirportLook.of(id)
		assert_bool(look.walls.is_empty()).is_false()
		assert_array(seen).not_contains([look.walls[0]])
		seen.append(look.walls[0])


func test_all_models_exist() -> void:
	for id: String in _looks():
		var look: AirportLook = AirportLook.of(id)
		var data: Dictionary = ContentFiles.parsed("looks/%s.json" % id)
		var models: Array = []
		for list: String in LISTS:
			models.append_array(Fields.list(data, list))
		for key: String in SINGLE:
			models.append(look.word(key))
		for thing: Dictionary in look.things_outside():
			models.append(thing["model"])
		for island: Dictionary in look.islands():
			for thing: Dictionary in Fields.list(island, "things"):
				models.append(thing["model"])
		for thing: Dictionary in look.hall():
			models.append(thing["model"])
		if look.has_group("concourse"):
			for list: String in ["things", "once"]:
				for thing: Dictionary in Fields.list(look.group("concourse"), list):
					models.append(thing["model"])
		for model: String in models:
			if not model.is_empty():
				assert_object(ModelLibrary.building(model)).is_not_null()


func test_things_stand_on_their_island() -> void:
	for id: String in _looks():
		for island: Dictionary in AirportLook.of(id).islands():
			var floor_of_it: Rect2 = Rect2(Vector2.ZERO, Vector2(Fields.cell(island, "size")))
			for thing: Dictionary in Fields.list(island, "things"):
				var pair: Array = Fields.list(thing, "at")
				var x: float = pair[0]
				var z: float = pair[1]
				assert_bool(floor_of_it.has_point(Vector2(x, z))).is_true()


func test_every_landmark_has_a_picture() -> void:
	for id: String in GameConfig.AIRPORTS:
		var works: Array = AirportLook.of(id).works()
		assert_array(works).is_not_empty()
		var map: Dictionary = ContentFiles.parsed("airports/%s.json" % id)
		if map.has("works"):
			for work: Dictionary in Fields.list(map, "works"):
				if not WITHOUT_LANDMARK.has(str(Fields.group(work, "gives")["what"])):
					assert_array(works).contains([work["id"]])


func test_a_landmark_takes_the_place_of_an_earlier_one() -> void:
	for id: String in _looks():
		var look: AirportLook = AirportLook.of(id)
		var earlier: Array = []
		for work: String in look.works():
			for thing: Dictionary in look.work(work):
				if thing.has("instead_of"):
					assert_array(earlier).contains([thing["instead_of"]])
			earlier.append(work)


func test_landmarks_leave_the_lines_at_the_desks_free() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, 1)
		var look: AirportLook = AirportLook.of(id)
		var halls: Array[Rect2] = []
		for source: int in airport.source_count():
			if airport.outwards(source) == Vector2.LEFT:
				var z: float = Floors.flat(airport.source_cell(source)).y + 0.5
				halls.append(
					Rect2(TerminalView.FRONT, z - HALL_HALF, -TerminalView.FRONT, 2.0 * HALL_HALF)
				)
		for work: String in look.works():
			for thing: Dictionary in look.work(work):
				var area: Rect2 = SceneryView.area_of(thing, airport.size.x)
				for hall: Rect2 in halls:
					(
						assert_bool(area.intersects(hall))
						. override_failure_message(
							"%s of %s stands in a line" % [thing["model"], id]
						)
						. is_false()
					)


func test_furniture_is_part_of_the_walls() -> void:
	for id: String in _looks():
		var look: AirportLook = AirportLook.of(id)
		for wall: String in look.walls_with_furniture:
			assert_array(look.walls).contains([wall])
		assert_array(look.walls_with_furniture).not_contains([look.word("wall_plain")])


func test_shaders_know_every_value() -> void:
	for id: String in _looks():
		var data: Dictionary = ContentFiles.parsed("looks/%s.json" % id)
		for group: String in DRESSED:
			var known: Array[String] = []
			for uniform: Dictionary in (
				Materials.fresh(DRESSED[group]).shader.get_shader_uniform_list()
			):
				known.append(str(uniform["name"]))
			# Without a surround the airport stands in its own land.
			if not data.has(group):
				continue
			for key: String in Fields.group(data, group):
				if not FOR_SCRIPTS.has(key):
					assert_array(known).contains([key])


func test_zones_have_a_name_in_every_language() -> void:
	for id: String in _looks():
		var look: AirportLook = AirportLook.of(id)
		if not look.has_group("marks"):
			continue
		for zone: Dictionary in Fields.list(look.group("marks"), "zones"):
			var key: String = str(zone["name"])
			for language: String in ["en", "sk"]:
				var words: Translation = TranslationServer.get_translation_object(language)
				assert_str(String(words.get_message(key))).is_not_empty()


## In the first four halls the west half is kept for landmarks that can be bought.
func test_things_of_the_departures_hall_stand_in_it() -> void:
	for id: String in GameConfig.AIRPORTS:
		for thing: Dictionary in AirportLook.of(id).hall():
			var x: float = Fields.list(thing, "at")[0]
			assert_float(x).is_between(TerminalView.FRONT, 0.0)
			if GameConfig.AIRPORTS.find(id) < 4:
				assert_float(x).is_greater(TerminalView.FRONT * 0.5)


func _looks() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(ContentFiles.ROOT.path_join("looks")):
		ids.append(file.get_basename())
	return ids


## Snow and sand lie against whatever stands there, and plants grow into each other.
func test_yards_have_room_for_everything_in_them() -> void:
	for id: String in GameConfig.AIRPORTS:
		var look: AirportLook = AirportLook.of(id)
		var works: PackedStringArray = PackedStringArray(look.works())
		for thing: Dictionary in look.things_in_court():
			if thing.has("until"):
				assert_array(Array(works)).contains([str(thing["until"])])
		var before: Array = CourtView.things_beside(look, PackedStringArray()).filter(_is_built)
		for first: int in before.size():
			for second: int in range(first + 1, before.size()):
				var one: Dictionary = before[first]
				var other: Dictionary = before[second]
				var meets: bool = CourtView.ground_of(one).intersects(CourtView.ground_of(other))
				(
					assert_bool(meets)
					. override_failure_message("%s: %s meets %s" % [id, one, other])
					. is_false()
				)
		for thing: Dictionary in CourtView.things_beside(look, works):
			assert_bool(thing.has("until")).is_false()


func _is_built(thing: Dictionary) -> bool:
	return thing.has("until") or str(thing["model"]).begins_with("yards/")


## Building happens at night: somewhere there is light and company.
func test_every_airport_has_one_or_two_cosy_islands() -> void:
	for id: String in GameConfig.AIRPORTS:
		var cosy: Array = AirportLook.of(id).islands().filter(
			func(island: Dictionary) -> bool: return island.has("cosy")
		)
		assert_int(cosy.size()).override_failure_message(id).is_between(1, 2)
