extends GdUnitTestSuite
## Floors must agree with the simulation about where the upper floor is.


func test_a_cell_upstairs_lies_above_the_same_field() -> void:
	var below: Vector2i = Vector2i(4, 7)
	var above: Vector2i = Floors.on(1, below)
	assert_int(Floors.of(below)).is_equal(0)
	assert_int(Floors.of(above)).is_equal(1)
	assert_vector(Floors.flat(above)).is_equal(below)
	assert_vector(Floors.on(0, below)).is_equal(below)
	assert_vector(Floors.spot(above)).is_equal(Floors.spot(below) + Vector3.UP * Floors.HEIGHT)


func test_an_area_upstairs_is_seen_from_above() -> void:
	var area: Rect2 = Rect2(3.0, Floors.ROW + 2.0, 5.0, 4.0)
	assert_bool(Floors.flat_area(area) == Rect2(3.0, 2.0, 5.0, 4.0)).is_true()


func test_the_simulation_puts_parts_at_the_same_height() -> void:
	var airport: Airport = Airport.open("old_harbour", 1)
	var cell: Vector2i = airport.source_cell(0)
	assert_int(Floors.of(cell)).is_equal(1)
	airport.sim.build_models()
	var highest: float = 0.0
	for model: int in SimWorld.model_names().size():
		var buffer: PackedFloat32Array = airport.sim.model_buffer(model)
		for index: int in range(7, buffer.size(), MachineView.STRIDE):
			highest = maxf(highest, buffer[index])
	assert_float(highest).is_equal_approx(Floors.HEIGHT, 0.001)
