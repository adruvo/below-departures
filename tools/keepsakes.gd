extends Node
## Photographs the things of the lost-and-found shelf into assets/textures/finds/ and the people who
## sign into assets/textures/people/. Run: tools\build_keepsakes.cmd (needs a window)
##
## For judging a model beside others, in the same light:
##   godot --path . -- --keepsakes=C:/shots/a.png models=keepsakes/cow_bell,finds/cat way=0.3,0.5,1
## `keepsakes/cow_bell:0.26:0.72:0.02` puts one at a place instead of beside the last one.

const PhotoStudio = preload("res://tools/photo_studio.gd")
const MODELS: String = "keepsakes/%s"
const FINDS_DIR: String = "res://assets/textures/finds"
const FIND_SIZE: int = 384
## Names of the models, in the order in which they are found: six at each airport.
const FINDS: PackedStringArray = [
	"sandwich",
	"left_shoe",
	"second_trophy",
	"flamingo_tired",
	"santa_letter",
	"page_one",
	"jar_of_snow",
	"single_ski",
	"cow_bell",
	"slope_map",
	"forty_mittens",
	"page_two",
	"bottle_message",
	"sun_hat_horse",
	"one_ring",
	"late_guide",
	"bucket_sand",
	"page_three",
	"ship_bottle",
	"tuning_fork",
	"diving_helmet",
	"this_side_up",
	"invisible_menu",
	"page_four",
	"shy_lantern",
	"form_one",
	"long_pullover",
	"jar_of_fog",
	"page_six",
	"sideways_hourglass",
	"clapper_board",
	"camel_pass",
	"small_carpet",
	"wise_tooth",
	"key_to_the_moor",
	"page_five",
	"bear_lamp",
	"dog_sock",
	"ice_cube",
	"silence_tape",
	"unsent_postcard",
	"page_seven",
	"clock_no_hands",
	"crown_travel_size",
	"samba_shoes",
	"case_in_case",
	"first_ticket",
	"page_eight",
]
## The way from which a find is seen, where another one shows more of it.
const FROM: Dictionary[String, Vector3] = {
	"left_shoe": Vector3(0.3, 0.55, 1.0),
	"flamingo_tired": Vector3(-0.1, 0.75, 1.0),
	"jar_of_snow": Vector3(0.2, 0.55, 1.0),
	"single_ski": Vector3(0.55, 0.3, 1.0),
	"forty_mittens": Vector3(0.1, 0.55, 1.0),
	"page_one": Vector3(-0.3, 0.3, 1.0),
	"page_two": Vector3(0.3, 0.3, 1.0),
	"santa_letter": Vector3(-0.3, 0.3, 1.0),
	"slope_map": Vector3(0.25, 0.3, 1.0),
}
## The people who sign. Their models are not in the game: art/blender/signers.py writes them.
const PEOPLE_DIR: String = "res://assets/textures/people"
const PEOPLE_FILE: String = "res://out/portraits/signers.glb"
const PEOPLE_SIZE: int = 512
const PEOPLE: PackedStringArray = [
	"maud_finch",
	"edmund_gander",
	"philippa_wren",
	"walter_coombe",
	"ada_klein",
	"reto_aebischer",
	"britt_halvorsen",
	"jonas_rask",
	"margrit_zumstein",
	"bruno",
	"fondue_club",
	"mountain_rescue",
	"miss_okoro",
	"albert_quill",
	"harold",
	"ms_grey",
	"tobias",
	"bo_larkin",
	"ines_vidal",
	"gustav_rehn",
	"mrs_pell",
	"consuelo_prado",
	"dez_hale",
	"marchetti_sisters",
	"flamenco_troupe",
	"silent_retreat",
	"nell_tregenza",
	"benedetto_fusco",
	"mr_smith",
	"marnie_pike",
	"tram_drivers",
	"chess_club",
	"fergus_fen",
	"joan_hardcastle",
	"ewan_reed",
	"ghost_walk",
	"moor_mutual",
	"salma_idris",
	"omar_nasser",
	"layla_karim",
	"rashid_zafar",
	"yusuf_haddad",
	"the_bride",
	"idris_and_sons",
	"sunniva_dahl",
	"elias_lund",
	"runa_berg",
	"cruise_guests",
	"friends_of_the_dark",
	"sigrid_aas",
	"vivienne_achterberg",
	"kit_okonkwo",
	"auric_bell",
	"the_harpist",
	"the_shy_tenor",
]
## Everybody is taken from the same place: a little from above and a little from one side.
const PEOPLE_TURN: float = -78.0
const PEOPLE_AIM: Vector3 = Vector3(0.0, 0.682, 0.0)
const PEOPLE_EYE: Vector3 = Vector3(0.0, 0.8, 1.5)
const USUAL: Vector3 = Vector3(0.35, 0.42, 1.0)
const SHEET: int = 1400
const GAP: float = 0.12

## "1" for all pictures, or the file of a sheet.
var argument: String = ""

var _studio: PhotoStudio = PhotoStudio.new()


func _ready() -> void:
	get_tree().current_scene.queue_free()
	add_child(_studio)
	if argument == "1":
		await _photograph_finds()
		await _photograph_people()
	else:
		await _take_sheet()
	get_tree().quit()


func _photograph_finds() -> void:
	DirAccess.make_dir_recursive_absolute(FINDS_DIR)
	for find: String in FINDS:
		_studio.clear()
		_studio.put(ModelLibrary.building(MODELS % find))
		var way: Vector3 = FROM.get(find, USUAL)
		var picture: Image = await _studio.take_all(way, FIND_SIZE)
		picture.save_png(FINDS_DIR.path_join(find + ".png"))
	print("%d finds" % FINDS.size())


func _photograph_people() -> void:
	var people: Dictionary[String, Mesh] = _read_people()
	if people.is_empty():
		print("No people: run art/blender/signers.py first")
		return
	DirAccess.make_dir_recursive_absolute(PEOPLE_DIR)
	for id: String in PEOPLE:
		_studio.clear()
		_studio.put(people[id], Vector3.ZERO, PEOPLE_TURN)
		var eye: Vector3 = PhotoStudio.PLACE + PEOPLE_EYE
		var aim: Vector3 = PhotoStudio.PLACE + PEOPLE_AIM
		var picture: Image = await _studio.take(eye, aim, PEOPLE_SIZE * 3)
		picture.resize(PEOPLE_SIZE, PEOPLE_SIZE, Image.INTERPOLATE_LANCZOS)
		picture.save_png(PEOPLE_DIR.path_join(id + ".png"))
	print("%d people" % PEOPLE.size())


func _read_people() -> Dictionary[String, Mesh]:
	var people: Dictionary[String, Mesh] = {}
	var state: GLTFState = GLTFState.new()
	var file: GLTFDocument = GLTFDocument.new()
	if file.append_from_file(ProjectSettings.globalize_path(PEOPLE_FILE), state) != OK:
		return people
	var root: Node = file.generate_scene(state)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		people[String(node.name)] = (node as MeshInstance3D).mesh
	root.free()
	return people


func _take_sheet() -> void:
	var options: Dictionary[String, String] = {"models": "", "way": "0.32,0.42,1", "turn": "0"}
	for told: String in OS.get_cmdline_user_args():
		options[told.get_slice("=", 0)] = told.get_slice("=", 1)
	var at: float = 0.0
	for model: String in options["models"].split(","):
		var place: PackedStringArray = model.split(":")
		var mesh: Mesh = ModelLibrary.building(place[0])
		if place.size() == 4:
			var told: Vector3 = Vector3(
				place[1].to_float(), place[2].to_float(), place[3].to_float()
			)
			_studio.put(mesh, told)
			continue
		var box: AABB = mesh.get_aabb()
		_studio.put(mesh, Vector3(at - box.position.x, 0.0, 0.0), options["turn"].to_float())
		at += box.size.x + GAP
	var way: PackedFloat64Array = options["way"].split_floats(",")
	var picture: Image = await _studio.take_all(Vector3(way[0], way[1], way[2]), SHEET)
	var ground: Image = Image.create_empty(SHEET, SHEET, false, Image.FORMAT_RGBA8)
	ground.fill(Color("8d8a82"))
	ground.blend_rect(picture, Rect2i(0, 0, SHEET, SHEET), Vector2i.ZERO)
	(
		ground
		. get_region(picture.get_used_rect().grow(20).intersection(Rect2i(0, 0, SHEET, SHEET)))
		. save_png(argument)
	)
