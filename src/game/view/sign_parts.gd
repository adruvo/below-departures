class_name SignParts
extends RefCounted
## Plates, pictures and words of the signs that float over the machine, in front of everything.

## Rails and other glass come before.
const GROUND_ORDER: int = 1
const PLATE_ORDER: int = 2
const INK_ORDER: int = 3

static var _mesh: QuadMesh


## A square of the size 1 with a paint of its own.
static func shape(parent: Node3D, paint: Material) -> MeshInstance3D:
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2.ONE
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _mesh
	paint.render_priority = PLATE_ORDER
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func plate(parent: Node3D, x: float, size: Vector2, color: Color) -> MeshInstance3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	var node: MeshInstance3D = shape(parent, paint)
	node.scale = Vector3(size.x, size.y, 1.0)
	node.position.x = x
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.no_depth_test = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return node


static func picture(
	parent: Node3D, texture: Texture2D, at: Vector3, height: float, ink: Color
) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = height / texture.get_height()
	sprite.modulate = ink
	sprite.position = at
	sprite.render_priority = INK_ORDER
	sprite.no_depth_test = true
	sprite.shaded = false
	parent.add_child(sprite)
	return sprite


static func words(parent: Node3D, text: String, at: Vector3, height: float, ink: Color) -> Label3D:
	var label: Label3D = Prop.text(parent, text, at, height, ink)
	label.no_depth_test = true
	label.render_priority = INK_ORDER
	# Drawn together with the plates, else a plate can cover it.
	label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	return label
