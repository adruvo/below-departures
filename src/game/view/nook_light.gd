class_name NookLight
extends ViewLayer
## At night the crew sits together somewhere, and there it is light: one or two islands of the
## furniture that a look calls `cosy` get a warm pool of their own. See hall_shine in
## pit_light.gdshaderinc.

const PARAMETERS: Array[StringName] = [&"nook_a", &"nook_b"]
## How far the light reaches, in sizes of the island, and how strong it is beside a lamp.
const REACH: float = 0.75
const STRENGTH: float = 0.62

var _decor: DecorView


func set_up(stage: ViewStage) -> void:
	_decor = stage.decor
	_decor.furnished.connect(rebuild)
	rebuild()


func rebuild() -> void:
	var nooks: Array[Rect2i] = _decor.nooks()
	for index: int in PARAMETERS.size():
		var light: Vector4 = Vector4(0.0, 0.0, 1.0, 0.0)
		if index < nooks.size():
			var middle: Vector2 = Rect2(nooks[index]).get_center()
			var reach: float = nooks[index].size.length() * 0.5 / REACH
			light = Vector4(middle.x, middle.y, reach, STRENGTH)
		RenderingServer.global_shader_parameter_set(PARAMETERS[index], light)
