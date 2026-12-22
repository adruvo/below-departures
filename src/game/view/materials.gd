class_name Materials
extends RefCounted
## The few materials of the game. All models share them; what differs is in the vertices.

const SYMBOLS: Texture2D = preload("res://assets/textures/symbols.png")

static var _shared: Dictionary[String, ShaderMaterial] = {}


static func bag() -> ShaderMaterial:
	return _named("bag", true)


static func machine() -> ShaderMaterial:
	return _named("machine", true)


static func prop() -> ShaderMaterial:
	return _named("prop", false)


## A material of its own from src/game/view/shaders.
static func fresh(shader: String) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	var code: Shader = load("res://src/game/view/shaders/%s.gdshader" % shader)
	material.shader = code
	return material


static func _named(shader: String, with_symbols: bool) -> ShaderMaterial:
	if not _shared.has(shader):
		_shared[shader] = fresh(shader)
		if with_symbols:
			_shared[shader].set_shader_parameter("symbols", SYMBOLS)
	return _shared[shader]
