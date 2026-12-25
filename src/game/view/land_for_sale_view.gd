class_name LandForSaleView
extends Node3D
## Pieces of land the player may still buy: barriers around each, its price on the ground, and what
## the last owner left behind.

## Heaps of leftovers on land for sale: so far from each other and from the rim, so many things in
## one.
const HEAP_GAP: float = 6.0
const HEAP_AWAY: float = 2.2
const HEAP: int = 3
const HEAP_REACH: float = 0.85


func refresh(airport: Airport, look: AirportLook) -> void:
	Ui.clear(self)
	var parcels: Array = airport.map["parcels"]
	var owned: PackedByteArray = airport.sim.owned_parcels()
	for index: int in parcels.size():
		if owned[index] == 0:
			var parcel: Dictionary = parcels[index]
			_fence(parcel, look)


## Only the land on the floor that the player looks at.
func show_floor(floor: int) -> void:
	for parcel: Node3D in get_children():
		parcel.visible = parcel.position.y == Floors.HEIGHT * floor


## The menu has nothing to sell.
func show_prices(on: bool) -> void:
	for price: Node in find_children("*", "Label3D", true, false):
		(price as Label3D).visible = on


## Barriers along the open sides of land that is for sale, and a sign with its price.
func _fence(parcel: Dictionary, look: AirportLook) -> void:
	var place_of: Rect2 = Fields.area(Fields.list(parcel, "area"))
	var home: Node3D = Node3D.new()
	home.position.y = Floors.level(Vector2i(place_of.position))
	add_child(home)
	var area: Rect2 = Floors.flat_area(place_of)
	var places: Array[Transform3D] = []
	for step: int in int(area.size.x / 2.0):
		places.append(
			Prop.turned(
				Vector3(area.position.x + 1.0 + step * 2.0, 0.0, area.position.y + 0.35), 90.0
			)
		)
	for step: int in int(area.size.y / 2.0):
		places.append(
			Prop.turned(
				Vector3(area.position.x + 0.35, 0.0, area.position.y + 1.0 + step * 2.0), 0.0
			)
		)
	Prop.many(home, "barrier", places)
	var middle: Vector2 = area.get_center()
	var price: Label3D = Prop.text(
		home, Amounts.money(Fields.whole(parcel, "cost")), Vector3(middle.x, 0.03, middle.y), 2.0
	)
	# Whatever stands around on it, the price can be read.
	price.no_depth_test = true
	price.modulate = Color(Palette.ACCENT, 0.85)
	price.rotation_degrees.x = -90.0
	_scatter_leftovers(home, area, look)


## What the last owner left behind is stacked along the rim of the land. The middle is bare: there
## is room to buy, and nothing in it that anybody has to clear away.
func _scatter_leftovers(home: Node3D, area: Rect2, look: AirportLook) -> void:
	var places: Array[Array] = []
	for model: String in look.leftovers:
		var none: Array[Transform3D] = []
		places.append(none)
	var rim: Rect2 = area.grow(-HEAP_AWAY)
	var length: float = (rim.size.x + rim.size.y) * 2.0
	for heap: int in int(length / HEAP_GAP):
		# Steps that never look even.
		var along: float = (heap + 0.6 * fposmod(heap * 0.7549, 1.0)) * HEAP_GAP
		var middle: Vector2 = on_rim(rim, along)
		for part: int in HEAP:
			var turn: float = heap * 71.0 + part * 360.0 / HEAP
			var at: Vector2 = middle + Vector2.from_angle(deg_to_rad(turn)) * HEAP_REACH
			var kind: int = (heap * 3 + part) % places.size()
			places[kind].append(Prop.turned(Vector3(at.x, 0.0, at.y), turn + part * 31.0))
	for kind: int in places.size():
		var mine: Array[Transform3D] = places[kind]
		if not mine.is_empty():
			Prop.many(home, look.leftovers[kind], mine)


## The spot after `along` fields on the way around an area.
static func on_rim(rim: Rect2, along: float) -> Vector2:
	var left: float = along
	var corner: Vector2 = rim.position
	for side: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var length: float = absf(side.dot(rim.size))
		if left <= length:
			return corner + side * left
		left -= length
		corner += side * length
	return rim.position
