class_name SignLine
extends MeshInstance3D
## A line from the sign under the pointer to the machine it speaks about, with a frame around that.

const COLOR: Color = Color(1.0, 0.78, 0.17, 0.95)
const THICK: float = 0.07
## The machine often stands behind the next sign.
const OVER_SIGNS: int = SignParts.INK_ORDER + 2

var _sign: FloatingSign
var _frame: Marker = Marker.new()


func _init() -> void:
	mesh = BoxMesh.new()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = COLOR
	paint.no_depth_test = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.render_priority = OVER_SIGNS
	_frame.material_override.render_priority = OVER_SIGNS
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _ready() -> void:
	# Not a child of the line: that one is stretched.
	_frame.top_level = true
	add_child(_frame)


## `sign` is null when the pointer rests on none.
func lead(sign: FloatingSign) -> void:
	_sign = sign
	visible = is_instance_valid(sign)
	if visible:
		_frame.show_over(Rect2i(sign.stands_for, Vector2i.ONE), COLOR)
		_stretch()


## Signs slide while the camera moves.
func _process(_delta: float) -> void:
	if not visible:
		return
	if is_instance_valid(_sign) and _sign.visible:
		_stretch()
	else:
		visible = false


func _stretch() -> void:
	var from: Vector3 = Floors.spot(_sign.stands_for, Marker.HEIGHT)
	var way: Vector3 = _sign.global_position - from
	if way.length() < THICK:
		return
	var side: Vector3 = way.cross(Vector3.RIGHT if absf(way.x) < absf(way.z) else Vector3.BACK)
	var turned: Basis = Basis(side.normalized(), way.normalized(), Vector3.ZERO)
	turned.z = turned.x.cross(turned.y)
	basis = Basis(turned.x * THICK, turned.y * way.length(), turned.z * THICK)
	position = from + way * 0.5
