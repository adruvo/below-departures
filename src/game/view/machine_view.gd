class_name MachineView
extends Node3D
## Everything the player built, one MultiMesh per model and square of the floor, and the motion of
## its belts and arms.

const CUSTOM_OFFSET: int = 12
const CUSTOM_EVENT: int = 2
const STRIDE: int = 16
const TRAVEL_WIDTH: int = 256
## Numbers per line in the buffer of the belts, see sim::snapshot.
const LINE_VALUES: int = 3
## Models whose arm or lamp reacts, by the kind of motion (sim::event::MotionKind).
const READ: int = 1
const PUSHED: int = 2
const SCAN_STARTED: int = 4
const SCAN_ALARM: int = 6
const OPENED: int = 8
const RELEASED: int = 10
const LOADED: int = 11
const LIFTED: int = 13
const WAY_FULL: int = 16
const WAY_CLEAR: int = 17
const BAR_UP: int = 18
const BAR_DOWN: int = 19
const WRAPPING: int = 21
const BOX_CLOSING: int = 23
const REACTIONS: PackedInt32Array = [
	READ, PUSHED, SCAN_STARTED, SCAN_ALARM, OPENED, RELEASED, LOADED, LIFTED, WRAPPING, BOX_CLOSING
]

## How far the pointer of a sign turns that sees a full way ahead, and the pole of a bar that opens:
## see picture::models, and how fast.
const ASIDE: float = 0.75
const TURNS: Dictionary[int, float] = {
	WAY_FULL: ASIDE, WAY_CLEAR: 0.0, BAR_UP: ASIDE, BAR_DOWN: 0.0
}
const TURN_SPEED: float = 3.0

## How many floors the airport has.
var floors: int = 1

var _meshes: Array[Mesh] = []
var _tall: int = -1
## One per model and square. They stay, a smaller machine leaves some of them empty.
var _groups: Array[MultiMesh] = []
var _nodes: Array[MultiMeshInstance3D] = []
## What each of them shows. To ask a MultiMesh for a number of its buffer, or to set a single one,
## makes Godot fetch all of it from the graphics card and wait until that has time.
var _numbers: Array[PackedFloat32Array] = []
## Cell to (group, instance) for models that react.
var _places: Dictionary[Vector2i, Vector2i] = {}
var _events: Dictionary[Vector2i, float] = {}
## Pointers and poles on their way to where they shall stand.
var _turning: Dictionary[Vector2i, float] = {}
var _travel_texture: ImageTexture


func _ready() -> void:
	_tall = SimWorld.model_names().find("tower")
	for model: String in SimWorld.model_names():
		_meshes.append(ModelLibrary.mesh(ModelLibrary.MACHINES, model))


func _process(delta: float) -> void:
	if not _turning.is_empty():
		turn_pointers(delta)


## Sets every part again. Called after each change of the machine.
func rebuild(sim: SimWorld) -> void:
	sim.build_models()
	_places.clear()
	_turning.clear()
	var group: int = 0
	for model: int in _meshes.size():
		var buffer: PackedFloat32Array = sim.model_buffer(model)
		var cells: PackedInt32Array = sim.model_cells(model)
		var first: int = 0
		for count: int in sim.model_chunks(model):
			var here: PackedFloat32Array = buffer.slice(first * STRIDE, (first + count) * STRIDE)
			var place: PackedInt32Array = cells.slice(first * 2, (first + count) * 2)
			_fill(group, _meshes[model], here, place)
			_nodes[group].material_override = (
				Materials.tall_machine(floors) if model == _tall else Materials.machine(floors)
			)
			first += count
			group += 1
	for index: int in range(group, _groups.size()):
		_groups[index].instance_count = 0
		_numbers[index] = PackedFloat32Array()
	move_belts(sim)


## Tells the shader how far each belt ran and which ones are jammed.
func move_belts(sim: SimWorld) -> void:
	var travel: PackedFloat32Array = sim.belt_buffer()
	var height: int = maxi(ceili(travel.size() / float(LINE_VALUES) / TRAVEL_WIDTH), 1)
	travel.resize(TRAVEL_WIDTH * height * LINE_VALUES)
	var image: Image = Image.create_from_data(
		TRAVEL_WIDTH, height, false, Image.FORMAT_RGBF, travel.to_byte_array()
	)
	if _travel_texture == null or _travel_texture.get_height() != height:
		_travel_texture = ImageTexture.create_from_image(image)
		RenderingServer.global_shader_parameter_set(&"belt_travel", _travel_texture)
	else:
		_travel_texture.update(image)


## Lets arms swing and lamps flash inside `window`. Nobody sees the others, and the buffer of every
## one that changes has to go to the graphics card.
func react(motions: PackedInt32Array, view_time: float, window: Rect2) -> void:
	var changed: Dictionary[int, bool] = {}
	for index: int in range(0, motions.size(), 3):
		var what: int = motions[index + 2]
		var cell: Vector2i = Vector2i(motions[index], motions[index + 1])
		if TURNS.has(what):
			_turning[cell] = TURNS[what]
		if not REACTIONS.has(what):
			continue
		if not _places.has(cell) or not window.has_point(Vector2(Floors.flat(cell))):
			continue
		_events[cell] = view_time
		var place: Vector2i = _places[cell]
		_numbers[place.x][place.y * STRIDE + CUSTOM_OFFSET + CUSTOM_EVENT] = view_time
		changed[place.x] = true
	for group: int in changed:
		_groups[group].buffer = _numbers[group]


## Pointers turn to where their sign sends bags now, poles stand up or lie down. Only a few of them
## do so at the same time.
func turn_pointers(delta: float) -> void:
	var changed: Dictionary[int, bool] = {}
	for cell: Vector2i in _turning.keys():
		if not _places.has(cell):
			_turning.erase(cell)
			continue
		var place: Vector2i = _places[cell]
		var at: int = place.y * STRIDE + CUSTOM_OFFSET
		var line: float = floorf(maxf(_numbers[place.x][at], 0.0))
		var share: float = maxf(_numbers[place.x][at], 0.0) - line
		share = move_toward(share, _turning[cell], TURN_SPEED * delta)
		_numbers[place.x][at] = line + share
		changed[place.x] = true
		if is_equal_approx(share, _turning[cell]):
			_turning.erase(cell)
	for group: int in changed:
		_groups[group].buffer = _numbers[group]


func _fill(group: int, mesh: Mesh, buffer: PackedFloat32Array, cells: PackedInt32Array) -> void:
	if group == _groups.size():
		_groups.append(_new_group())
		_numbers.append(buffer)
	var count: int = int(cells.size() / 2.0)
	# Models that never react have another value there, and all instances are of one model.
	if buffer[CUSTOM_OFFSET + CUSTOM_EVENT] < -2.0:
		for instance: int in count:
			var cell: Vector2i = Vector2i(cells[instance * 2], cells[instance * 2 + 1])
			_places[cell] = Vector2i(group, instance)
			if _events.has(cell):
				buffer[instance * STRIDE + CUSTOM_OFFSET + CUSTOM_EVENT] = _events[cell]
	_groups[group].instance_count = 0
	_groups[group].mesh = mesh
	_groups[group].instance_count = count
	_groups[group].buffer = buffer
	_numbers[group] = buffer


func _new_group() -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	add_child(node)
	_nodes.append(node)
	return multimesh
