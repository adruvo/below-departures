class_name FloorMarksView
extends Node3D
## What the floor of the pit tells before a machine stands on it: `marks` in the look of the
## airport names worn ways, zones painted for sorting, storage or early bags, and light that falls
## in from above. They mean nothing to the rules; machines and furniture stand on them.

enum Kind { WAY, ZONE, SKYLIGHT }

const ABOVE: float = 0.006
## Letters lie over the zone they name.
const WORDS_ABOVE: float = 0.01
const NAME_HEIGHT: float = 0.95
const LETTER_HEIGHT: float = 3.0
## Of the width of a zone its name takes no more than this.
const NAME_SHARE: float = 0.62
const MARGIN: float = 0.7

var _marks: Dictionary = {}
## Names of zones, with the key of the text and the room there is.
var _names: Dictionary[MeshInstance3D, Dictionary] = {}
## Letters by what they say and how high they are. Cutting them out takes long.
var _letters: Dictionary[String, TextMesh] = {}
var _material: ShaderMaterial
var _paint: ShaderMaterial


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_names.keys().map(_spell)


func set_up(look: AirportLook) -> void:
	if not look.has_group("marks"):
		return
	_marks = look.group("marks")
	_material = Materials.fresh("floor_mark")
	_paint = Materials.fresh("floor_mark")
	_paint.set_shader_parameter("is_words", true)
	for material: ShaderMaterial in [_material, _paint]:
		material.set_shader_parameter("ink", look.color("ink", "marks"))
		material.set_shader_parameter("gain", look.number("gain", "marks", 1.5))
		material.set_shader_parameter("daylight", look.color("noon", "light"))
		material.set_shader_parameter("nightlight", look.color("lamp", "light"))


## Paints everything whose middle lies on land of the player. `is_own` answers that for a field.
func refresh(is_own: Callable) -> void:
	for child: Node in get_children():
		child.queue_free()
	_names.clear()
	if _marks.is_empty():
		return
	var places: Array[Transform3D] = []
	var kinds: Array[Color] = []
	for way: Array in Fields.list(_marks, "ways"):
		var from: Vector2 = Fields.area(way).position
		var to: Vector2 = Fields.area(way).size
		if is_own.call((from + to) * 0.5):
			var wide: float = way[4]
			var size: Vector2 = Vector2(from.distance_to(to), wide)
			places.append(_place((from + to) * 0.5, size, -(to - from).angle()))
			kinds.append(Color(Kind.WAY, size.x, size.y, 0.0))
	for zone: Dictionary in Fields.list(_marks, "zones"):
		var area: Rect2 = Fields.area(Fields.list(zone, "area"))
		if is_own.call(area.get_center()):
			places.append(_place(area.get_center(), area.size, 0.0))
			kinds.append(Color(Kind.ZONE, area.size.x, area.size.y, 0.0))
			_name(area, zone)
	for light: Array in Fields.list(_marks, "skylights"):
		var area: Rect2 = Fields.area(light)
		if is_own.call(area.get_center()):
			var skew: float = light[4]
			places.append(_place(area.get_center(), area.size, 0.0))
			kinds.append(Color(Kind.SKYLIGHT, area.size.x, area.size.y, skew))
	_lay(places, kinds)


func _place(middle: Vector2, size: Vector2, turn: float) -> Transform3D:
	var basis: Basis = Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(size.x, 1.0, size.y))
	return Transform3D(basis, Vector3(middle.x, ABOVE, middle.y))


func _lay(places: Array[Transform3D], kinds: Array[Color]) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
		multimesh.set_instance_custom_data(index, kinds[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A large letter in the north west corner of the zone and its name along the north side.
func _name(area: Rect2, zone: Dictionary) -> void:
	var corner: Vector2 = area.position + Vector2.ONE * MARGIN
	var indent: float = 0.0
	if zone.has("letter"):
		var letter: MeshInstance3D = _write(str(zone["letter"]), LETTER_HEIGHT)
		var wide: float = letter.mesh.get_aabb().size.x
		letter.position = Vector3(corner.x, WORDS_ABOVE, corner.y + LETTER_HEIGHT * 0.5)
		indent = wide + 0.4
	var words: MeshInstance3D = _write("", NAME_HEIGHT)
	var most: float = maxf(area.size.x * NAME_SHARE, area.size.x - indent - MARGIN * 2.0)
	_names[words] = {"key": zone["name"], "most": most, "corner": corner + Vector2(indent, 0.0)}
	_spell(words)


## Writes a name in the language of today, smaller when there is no room for it.
func _spell(words: MeshInstance3D) -> void:
	var line: Dictionary = _names[words]
	words.mesh = _cut_out(tr(str(line["key"])).to_upper(), NAME_HEIGHT)
	var share: float = minf(1.0, Fields.number(line, "most") / words.mesh.get_aabb().size.x)
	var corner: Vector2 = line["corner"]
	words.scale = Vector3(share, share, 1.0)
	words.position = Vector3(corner.x, WORDS_ABOVE, corner.y + NAME_HEIGHT * share * 0.5)


func _write(words: String, height: float) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _cut_out(words, height)
	node.material_override = _paint
	node.rotation_degrees.x = -90.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _cut_out(words: String, height: float) -> TextMesh:
	var key: String = "%s %.2f" % [words, height]
	if not _letters.has(key):
		var mesh: TextMesh = TextMesh.new()
		mesh.text = words
		mesh.font = Prop.get_font()
		mesh.font_size = 128
		# Capital letters are seven tenths of the size of a font.
		mesh.pixel_size = height / 128.0 / 0.7
		mesh.depth = 0.0
		mesh.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_letters[key] = mesh
	return _letters[key]
