extends GdUnitTestSuite

## Whatever loop the solver bot builds can be drawn by a player: a rectangle, and a drag over its
## edge for every bend.

const RingDrags := preload("res://tools/ring_drags.gd")
const STEPS: Dictionary[String, Vector2i] = {
	"east": Vector2i.RIGHT, "south": Vector2i.DOWN, "west": Vector2i.LEFT, "north": Vector2i.UP
}


## The loops of a plan, each as steps from field to field.
func _loops_of(parts: Array) -> Array[Dictionary]:
	var steps: Dictionary[Vector2i, Vector2i] = {}
	for part: Dictionary in parts:
		if part["kind"] in ["sorter_track", "sorter_exit"]:
			steps[Fields.cell(part)] = Fields.cell(part) + STEPS[str(part["dir"])]
	var loops: Array[Dictionary] = []
	while not steps.is_empty():
		var loop: Dictionary[Vector2i, Vector2i] = {}
		var cell: Vector2i = steps.keys()[0]
		while steps.has(cell):
			loop[cell] = steps[cell]
			steps.erase(cell)
			cell = loop[cell]
		loops.append(loop)
	return loops


func test_the_loops_of_the_bot_can_be_drawn() -> void:
	var drawn: int = 0
	for id: String in Catalog.airports():
		var whole: Dictionary = SolverBot.plan(Airport.open(id, 1).sim)
		var plan: Dictionary = Fields.group(whole, "machine")
		var loops: Array[Dictionary] = _loops_of(Fields.list(plan, "place"))
		drawn += loops.size()
		for loop: Dictionary[Vector2i, Vector2i] in loops:
			_assert_can_be_drawn(id, Fields.list(whole, "parcels"), loop)
	assert_int(drawn).is_greater(0)


func _assert_can_be_drawn(id: String, land: Array, loop: Dictionary[Vector2i, Vector2i]) -> void:
	var airport: Airport = Airport.open(id, 1)
	for parcel: int in land:
		airport.order({"do": "buy_parcel", "parcel": parcel})
	var tool: BuildTool = auto_free(BuildTool.new(airport))
	tool.refused.connect(func(problem: String) -> void: assert_str(problem).is_empty())
	tool.take_part("sorter_track")
	if not RingDrags.is_clockwise(loop):
		tool.flip()
	var drags: Array[Rect2i] = RingDrags.of(loop)
	assert_array(drags).is_not_empty()
	for area: Rect2i in drags:
		tool.point_at(area.position)
		tool.press()
		tool.point_at(area.end - Vector2i.ONE)
		tool.release()
	for cell: Vector2i in loop:
		var part: Dictionary = airport.sim.part_at(cell)
		assert_that(STEPS.get(part.get("dir"))).is_equal(loop[cell] - cell)
