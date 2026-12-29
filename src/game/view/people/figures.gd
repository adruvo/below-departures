class_name Figures
extends Node3D
## Draws a crowd, one MultiMesh for each model, and lets its figures walk by a clock of its own. It
## costs time when somebody sets out, sits down or gets up, and nothing for whoever is on the way.

## Seconds that this crowd has lived.
var clock: float = 0.0

var _groups: Array[MultiMesh] = []
var _names: Dictionary[String, int] = {}
var _free: Array[PackedInt32Array] = []
var _material: ShaderMaterial = Materials.fresh("people")
var _wakes: Wakes = Wakes.new()
var _reach: AABB = AABB()


## Everybody stays inside of `reach`: Godot asks for it to leave out what the camera does not see.
static func inside(reach: AABB) -> Figures:
	var figures: Figures = Figures.new()
	figures._reach = reach
	return figures


## Now and then everybody turns their head to `spot`.
func look_at_board(spot: Vector2) -> void:
	_material.set_shader_parameter("board", spot)


## Everybody looks at `spot` and at nothing else. The crowd is seen as far as `radius` from
## `middle`.
func gather(spot: Vector2, middle: Vector2, radius: float) -> void:
	_material.set_shader_parameter("board", spot)
	_material.set_shader_parameter("is_held", 1.0)
	_material.set_shader_parameter("shown", Vector3(middle.x, middle.y, radius))


## Room for `count` more of a model. Returns the number of its group.
func add_model(model: String, count: int) -> int:
	assert(not _names.has(model), "%s has a group" % model)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = ModelLibrary.building(model)
	many.instance_count = count
	many.custom_aabb = _reach
	var free: PackedInt32Array = PackedInt32Array()
	for index: int in count:
		many.set_instance_transform(index, Prop.HIDDEN)
		free.append(count - 1 - index)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _material
	node.custom_aabb = _reach
	add_child(node)
	_names[model] = _groups.size()
	_groups.append(many)
	_free.append(free)
	return _names[model]


## A figure of this model that nobody uses, or null.
func take(model: String) -> Figure:
	var group: int = _names[model]
	if _free[group].is_empty():
		return null
	var figure: Figure = Figure.new()
	figure.group = group
	figure.instance = _free[group][-1]
	_free[group].resize(_free[group].size() - 1)
	return figure


func give_back(figure: Figure) -> void:
	figure.plan += 1
	_groups[figure.group].set_instance_transform(figure.instance, Prop.HIDDEN)
	_free[figure.group].append(figure.instance)
	drop(figure)
	if figure.friend != null:
		give_back(figure.friend)
		figure.friend = null


## Nothing in its hands any more.
func drop(figure: Figure) -> void:
	if figure.held != null:
		give_back(figure.held)
		figure.held = null


## Tells the picture what this figure does now.
func show_figure(figure: Figure) -> void:
	var many: MultiMesh = _groups[figure.group]
	many.set_instance_transform(figure.instance, figure.stand())
	many.set_instance_custom_data(figure.instance, figure.told(figure.pose))
	if figure.held != null:
		many = _groups[figure.held.group]
		many.set_instance_transform(figure.held.instance, figure.stand())
		many.set_instance_custom_data(figure.held.instance, figure.told(figure.pose))
	if figure.friend != null:
		_show_friend(figure)


## Goes along `way`, and calls `then` with the time when it is there.
func walk(
	figure: Figure, way: PackedVector2Array, start: float, then: Callable = Callable()
) -> void:
	figure.plan += 1
	figure.way = way
	_go_on(figure, figure.plan, 0, start, then)


## Calls `what` when `figure` has stayed that long, unless it does something else by then.
func call_later(figure: Figure, seconds: float, what: Callable) -> void:
	figure.plan += 1
	_wakes.call_at(clock + seconds, _wake.bind(figure, figure.plan, what))


func pass_time(seconds: float) -> void:
	clock += seconds
	_wakes.pass_to(clock)
	_material.set_shader_parameter("crowd_clock", clock)


## What comes after a way waits in the list of wakes and not in the figure: it knows the figure, and
## two that hold each other would never go.
func _go_on(figure: Figure, plan: int, index: int, now: float, then: Callable) -> void:
	if plan != figure.plan:
		return
	if index >= figure.way.size():
		if then.is_valid():
			then.call()
		return
	figure.set_out(figure.way[index], now)
	show_figure(figure)
	# The next piece begins when this one ends, not when the frame after it comes.
	var arrives: float = figure.arrives()
	_wakes.call_at(arrives, _go_on.bind(figure, plan, index + 1, arrives, then))


func _wake(figure: Figure, plan: int, what: Callable) -> void:
	if plan == figure.plan:
		what.call()


func _show_friend(figure: Figure) -> void:
	var many: MultiMesh = _groups[figure.friend.group]
	var place: Transform3D = figure.stand(figure.friend_away)
	place.basis = place.basis.scaled(Vector3.ONE * figure.friend.size)
	many.set_instance_transform(figure.friend.instance, place)
	var told: Color = figure.told(figure.friend.pose)
	many.set_instance_custom_data(figure.friend.instance, told)
