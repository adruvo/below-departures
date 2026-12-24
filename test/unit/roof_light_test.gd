extends GdUnitTestSuite

## The light of the hall by day: every airport has a roof of its own, and no bag gets darker by it.


func test_every_airport_has_a_roof_of_its_own() -> void:
	var seen: Array[String] = []
	for id: String in GameConfig.AIRPORTS:
		var windows: String = str(AirportLook.of(id).group("roof")["windows"])
		assert_bool(ResourceLoader.exists(RoofLight.PICTURES % windows)).is_true()
		assert_array(seen).not_contains([windows])
		seen.append(windows)


func test_bags_never_get_less_than_the_open_light() -> void:
	for id: String in GameConfig.AIRPORTS:
		var look: AirportLook = AirportLook.of(id)
		assert_float(look.number("bags", "roof", 0.0)).is_greater_equal(1.0)
		assert_float(look.number("bags_in_sun", "roof", 0.0)).is_greater_equal(0.0)


func test_the_map_knows_machines_and_the_open_yard() -> void:
	var airport: Airport = Airport.open("dune_gate", 1)
	var hall: Image = RoofLight.hall_of(airport)
	var free: PackedByteArray = airport.sim.free_ground()
	var ground: PackedByteArray = airport.sim.ground()
	var court: Rect2 = airport.court()
	assert_bool(court.has_area()).is_true()
	for y: int in airport.size.y:
		for x: int in airport.size.x:
			var index: int = y * airport.size.x + x
			var texel: Color = hall.get_pixel(x, y)
			assert_bool(texel.g > 0.5).is_equal(not court.has_point(Vector2(x, y)))
			assert_bool(texel.r > 0.5).is_equal(
				free[index] == 0 and ground[index] == RoofLight.USABLE
			)
