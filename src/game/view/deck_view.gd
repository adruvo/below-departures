class_name DeckView
extends Node3D
## The upper floor of an airport that has one: a deck of steel bars on beams, open where a slide
## or a lift goes through, with a railing wherever it ends.

const THICKNESS: float = 0.16
const RAIL: String = "deck_rail"
const BEAM: String = "deck_beam"

var _airport: Airport
var _bars: ShaderMaterial = Materials.fresh("deck")
var _fence: Node3D = Node3D.new()


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_bars.set_shader_parameter("steel", look.color("kerb"))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(airport.size)
	var bars: MeshInstance3D = MeshInstance3D.new()
	bars.mesh = plane
	bars.material_override = _bars
	bars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bars.position = Vector3(airport.size.x * 0.5, Floors.HEIGHT, airport.size.y * 0.5)
	add_child(bars)
	add_child(_fence)
	_build_rim()
	refresh()


## The machine or the land changed.
func refresh() -> void:
	var size: Vector2i = _airport.size
	var codes: Image = Image.create_from_data(
		size.x, size.y, false, Image.FORMAT_R8, _airport.sim.deck()
	)
	_bars.set_shader_parameter("ground", ImageTexture.create_from_image(codes))


func show_grid(share: float) -> void:
	_bars.set_shader_parameter("grid", share)


## Railing and beams would only be in the way while the player looks at the lower floor.
func show_fence(on: bool) -> void:
	_fence.visible = on


func _build_rim() -> void:
	var rails: Array[Transform3D] = []
	var beams: Array[Transform3D] = []
	var hall: Rect2i = Rect2i(Vector2i.ZERO, _airport.size)
	for y: int in hall.size.y:
		for x: int in hall.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not _is_deck(cell):
				continue
			for side: int in 4:
				var way: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][side]
				if hall.has_point(cell + way) and not _is_deck(cell + way):
					var edge: Vector3 = Vector3(x + 0.5 + way.x * 0.5, 0.0, y + 0.5 + way.y * 0.5)
					var place: Transform3D = Prop.turned(edge, -90.0 * side)
					beams.append(place.translated(Vector3.UP * (Floors.HEIGHT - THICKNESS)))
					rails.append(place.translated(Vector3.UP * Floors.HEIGHT))
	Prop.many(_fence, BEAM, beams)
	Prop.many(_fence, RAIL, rails)


func _is_deck(cell: Vector2i) -> bool:
	var parcels: Array = Fields.list(_airport.map, "parcels")
	return parcels.any(
		func(parcel: Dictionary) -> bool:
			var area: Rect2 = Fields.area(Fields.list(parcel, "area"))
			return area.has_point(Vector2(Floors.on(1, cell)))
	)
