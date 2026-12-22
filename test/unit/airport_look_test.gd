extends GdUnitTestSuite
## Every airport has a look, and a look names only models and shader values that exist.

const LISTS: PackedStringArray = ["walls", "leftovers", "decor", "trees"]
const SINGLE: PackedStringArray = [
	"wall_plain", "wall_lamp", "pillar", "lamp", "front", "bench", "plant"
]
const DRESSED: Dictionary[String, String] = {
	"floor": "pit_floor", "land": "apron", "sky": "sky", "surround": "surround"
}
## Read by the scripts, not by the shader.
const FOR_SCRIPTS: PackedStringArray = ["depth", "lane_letters", "yard"]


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
		for thing: Dictionary in look.scenery():
			models.append(thing["model"])
		for island: Dictionary in look.islands():
			for thing: Dictionary in Fields.list(island, "things"):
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


func _looks() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(ContentFiles.ROOT.path_join("looks")):
		ids.append(file.get_basename())
	return ids
