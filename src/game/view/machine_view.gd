class_name MachineView
extends Node3D
## Everything the player built, one MultiMesh per model, and the motion of its belts and arms.

const CUSTOM_OFFSET: int = 12
const CUSTOM_EVENT: int = 2
const STRIDE: int = 16
const TRAVEL_WIDTH: int = 256
## Models whose arm or lamp reacts, by the kind of motion (sim::event::MotionKind).
const READ: int = 1
const PUSHED: int = 2
const SCAN_STARTED: int = 4
const SCAN_ALARM: int = 6
const OPENED: int = 8
const RELEASED: int = 10
const LOADED: int = 11
const REACTIONS: PackedInt32Array = [
	READ, PUSHED, SCAN_STARTED, SCAN_ALARM, OPENED, RELEASED, LOADED
]

var _groups: Array[MultiMesh] = []
## Cell to (group, instance) for models that react.
var _places: Dictionary[Vector2i, Vector2i] = {}
var _events: Dictionary[Vector2i, float] = {}
var _travel_texture: ImageTexture


func _ready() -> void:
	for model: String in SimWorld.model_names():
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
		_groups.append(multimesh)
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.material_override = Materials.machine()
		add_child(node)


## Sets every part again. Called after each change of the machine.
func rebuild(sim: SimWorld) -> void:
	sim.build_models()
	_places.clear()
	for group: int in _groups.size():
		var buffer: PackedFloat32Array = sim.model_buffer(group)
		var cells: PackedInt32Array = sim.model_cells(group)
		var count: int = int(cells.size() / 2.0)
		for instance: int in count:
			var cell: Vector2i = Vector2i(cells[instance * 2], cells[instance * 2 + 1])
			if buffer[instance * STRIDE + CUSTOM_OFFSET + CUSTOM_EVENT] < -2.0:
				_places[cell] = Vector2i(group, instance)
				if _events.has(cell):
					buffer[instance * STRIDE + CUSTOM_OFFSET + CUSTOM_EVENT] = _events[cell]
		_groups[group].instance_count = count
		if count > 0:
			_groups[group].buffer = buffer
	move_belts(sim)


## Tells the shader how far each belt ran.
func move_belts(sim: SimWorld) -> void:
	var travel: PackedFloat32Array = sim.belt_buffer()
	var height: int = maxi(ceili(travel.size() / 2.0 / TRAVEL_WIDTH), 1)
	travel.resize(TRAVEL_WIDTH * height * 2)
	var image: Image = Image.create_from_data(
		TRAVEL_WIDTH, height, false, Image.FORMAT_RGF, travel.to_byte_array()
	)
	if _travel_texture == null or _travel_texture.get_height() != height:
		_travel_texture = ImageTexture.create_from_image(image)
		RenderingServer.global_shader_parameter_set(&"belt_travel", _travel_texture)
	else:
		_travel_texture.update(image)


## Lets arms swing and lamps flash.
func react(motions: PackedInt32Array, view_time: float) -> void:
	for index: int in range(0, motions.size(), 3):
		if not REACTIONS.has(motions[index + 2]):
			continue
		var cell: Vector2i = Vector2i(motions[index], motions[index + 1])
		if not _places.has(cell):
			continue
		_events[cell] = view_time
		var place: Vector2i = _places[cell]
		var data: Color = _groups[place.x].get_instance_custom_data(place.y)
		data.b = view_time
		_groups[place.x].set_instance_custom_data(place.y, data)
