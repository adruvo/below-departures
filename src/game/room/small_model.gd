class_name SmallModel
extends Node3D
## A board of the Model Room as it lies on the table: its plate, what is fixed on it, and the best
## machine of the player.

## Fields along the longer side of every board, however many it has.
const LENGTH: float = 11.0
const LIFT: float = 0.9
const LIFT_SECONDS: float = 0.16
## Above the table, so that the plate has an edge.
const FOOT: float = 0.42
const GRID: Color = Color("c3b591")

var board: String

var _airport: Airport
var _size: Vector2
var _lift: Tween


static func create(board_id: String, solution: String) -> SmallModel:
	var model: SmallModel = SmallModel.new()
	model.board = board_id
	model._airport = ModelBoard.open(board_id, solution)
	model._size = model._airport.size
	model.scale = Vector3.ONE * LENGTH / maxf(model._size.x, model._size.y)
	return model


func _ready() -> void:
	var airport: Airport = _airport
	var inside: Node3D = Node3D.new()
	inside.position = Vector3(-airport.size.x * 0.5, FOOT, -airport.size.y * 0.5)
	add_child(inside)
	TableView.lay_board(inside, airport)
	inside.add_child(_paper(airport.size))
	var solids: SolidsView = SolidsView.new()
	inside.add_child(solids)
	solids.set_up(airport, AirportLook.of(board), null)
	var machine: MachineView = MachineView.new()
	machine.floors = airport.floors
	inside.add_child(machine)
	machine.rebuild(airport.sim)


## Half of its width and depth on the table.
func half() -> Vector2:
	return _size * 0.5 * scale.x


## The one that is looked at stands a little higher.
func lift_up(is_up: bool) -> void:
	if _lift != null:
		_lift.kill()
	var height: float = LIFT if is_up else 0.0
	if Juice.reduced_motion or not is_inside_tree():
		position.y = height
		return
	_lift = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_lift.tween_property(self, "position:y", height, LIFT_SECONDS)


## Drawing paper with a line for every field.
static func _paper(size: Vector2i) -> MeshInstance3D:
	var cell: Image = Image.create_empty(32, 32, true, Image.FORMAT_RGB8)
	cell.fill(Color.WHITE)
	cell.fill_rect(Rect2i(0, 0, 32, 2), GRID)
	cell.fill_rect(Rect2i(0, 0, 2, 32), GRID)
	cell.generate_mipmaps()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color("efe5cd")
	paint.albedo_texture = ImageTexture.create_from_image(cell)
	paint.uv1_scale = Vector3(size.x, size.y, 1.0)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.roughness = 0.9
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	plane.material = paint
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	return node
