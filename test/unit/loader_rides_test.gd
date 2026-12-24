extends GdUnitTestSuite

## Bags on a loader go up one after the other, and what comes back waits until the belt is free.

const COLUMN: float = 10.0
const DOOR: Vector3 = Vector3(9.0, 6.0, -6.8)
const FRAME: float = 1.0 / 60.0


func test_bags_of_one_beat_go_up_in_a_row() -> void:
	var rides: LoaderRides = _loader()
	for bag: int in 4:
		rides.start(COLUMN, DOOR, 0, Color.WHITE)
	var gone: Array[float] = rides.progress()
	for index: int in range(1, gone.size()):
		assert_float(gone[index - 1] - gone[index]).is_greater_equal(LoaderRides.APART - 0.001)


func test_two_loaders_do_not_wait_for_each_other() -> void:
	var rides: LoaderRides = _loader()
	rides.start(COLUMN, DOOR, 0, Color.WHITE)
	rides.start(COLUMN + 6.0, DOOR + Vector3(6.0, 0.0, 0.0), 0, Color.WHITE)
	assert_array(rides.progress()).is_equal([0.0, 0.0])


func test_what_comes_back_waits_for_the_last_bag() -> void:
	var rides: LoaderRides = _loader()
	rides.start(COLUMN, DOOR, 0, Color.WHITE)
	rides.start(COLUMN, DOOR, 0, Color.WHITE, true)
	while rides.progress().size() > 1:
		assert_float(rides.progress()[1]).is_less(0.0)
		rides.move(FRAME)
	assert_float(rides.progress()[0]).is_less_equal(0.0)


func _loader() -> LoaderRides:
	var rides: LoaderRides = auto_free(LoaderRides.new())
	rides.set_up()
	return rides
