class_name Materials
extends RefCounted
## The few materials of the game. All models share them; what differs is in the vertices.

const SYMBOLS: Texture2D = preload("res://assets/textures/symbols.png")

static var _shared: Dictionary[String, ShaderMaterial] = {}


static func bag(floors: int = 1) -> ShaderMaterial:
	return _named("bag" + _variant(floors), true)


static func machine(floors: int = 1) -> ShaderMaterial:
	return _named("machine" + _variant(floors), true)


## For towers, which are higher than the deck of an airport with two floors.
static func tall_machine(floors: int = 1) -> ShaderMaterial:
	return _named("machine_tall", true) if floors > 1 else machine()


static func tray(floors: int = 1) -> ShaderMaterial:
	return _named("tray" + _variant(floors), false)


static func prop() -> ShaderMaterial:
	return _named("prop", false)


## A material of its own from src/game/view/shaders.
static func fresh(shader: String) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	var code: Shader = load("res://src/game/view/shaders/%s.gdshader" % shader)
	material.shader = code
	return material


static func _variant(floors: int) -> String:
	return "_two_floors" if floors > 1 else ""


static func _named(shader: String, with_symbols: bool) -> ShaderMaterial:
	if not _shared.has(shader):
		_shared[shader] = fresh(shader)
		if with_symbols:
			_shared[shader].set_shader_parameter("symbols", SYMBOLS)
	return _shared[shader]
