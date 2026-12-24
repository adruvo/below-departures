extends GdUnitTestSuite

## The shelf of the lost-and-found office and what the small stories put on the floor: every model
## and every picture is there and has the size that others count on.

const Keepsakes = preload("res://tools/keepsakes.gd")
const STORIES: PackedStringArray = [
	"shelf",
	"ribbon",
	"quill_trolley",
	"violin_case",
	"crate_eleven",
	"tape_post",
	"tape_span",
	"glass_field",
]
## Room of a place on the shelf, the front to +z. On top nothing is in the way.
const PLACE: Vector3 = Vector3(0.48, 0.45, 0.36)
const TALL: PackedStringArray = ["single_ski", "second_trophy", "cow_bell"]


func test_every_find_stands_on_the_ground_and_fits_the_shelf() -> void:
	assert_int(Keepsakes.FINDS.size()).is_equal(12)
	for find: String in Keepsakes.FINDS:
		var box: AABB = ModelLibrary.building(Keepsakes.MODELS % find).get_aabb()
		assert_float(box.position.y).override_failure_message(find).is_between(-0.012, 0.012)
		assert_float(box.size.x).override_failure_message(find).is_less(PLACE.x)
		assert_float(box.size.z).override_failure_message(find).is_less(PLACE.z)
		if not find in TALL:
			assert_float(box.size.y).override_failure_message(find).is_less(PLACE.y)


func test_what_the_stories_need_is_there() -> void:
	for model: String in STORIES:
		var mesh: Mesh = ModelLibrary.building(Keepsakes.MODELS % model)
		assert_object(mesh).override_failure_message(model).is_not_null()


func test_glass_and_tape_are_one_field_long() -> void:
	var glass: AABB = ModelLibrary.building(Keepsakes.MODELS % "glass_field").get_aabb()
	assert_vector(glass.size).is_equal_approx(Vector3(1.0, glass.size.y, 1.0), Vector3.ONE * 0.002)
	# Belts run half a field above the floor, on feet.
	assert_float(glass.size.y).is_less(0.05)
	var tape: AABB = ModelLibrary.building(Keepsakes.MODELS % "tape_span").get_aabb()
	assert_float(tape.size.x).is_equal_approx(1.0, 0.002)


func test_the_case_of_mr_quill_takes_the_room_of_a_trolley() -> void:
	var quill: Vector3 = ModelLibrary.building(Keepsakes.MODELS % "quill_trolley").get_aabb().size
	var usual: Vector3 = ModelLibrary.mesh(ModelLibrary.BAGS, "trolley").get_aabb().size
	assert_float(quill.x).is_equal_approx(usual.x, 0.05)
	assert_float(quill.z).is_equal_approx(usual.z, 0.05)


func test_every_find_has_its_picture() -> void:
	for find: String in Keepsakes.FINDS:
		_expect_picture(Keepsakes.FINDS_DIR, find, Keepsakes.FIND_SIZE)


func test_everybody_who_signs_has_a_face() -> void:
	assert_int(Keepsakes.PEOPLE.size()).is_equal(17)
	for id: String in Keepsakes.PEOPLE:
		_expect_picture(Keepsakes.PEOPLE_DIR, id, Keepsakes.PEOPLE_SIZE)


func _expect_picture(folder: String, name: String, side: int) -> void:
	var path: String = folder.path_join(name + ".png")
	assert_bool(ResourceLoader.exists(path)).override_failure_message(path).is_true()
	var texture: Texture2D = load(path)
	assert_vector(texture.get_size()).is_equal(Vector2.ONE * side)
