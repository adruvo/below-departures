extends GdUnitTestSuite

## The room upstairs of Fogmoor by hand: from the plate or the opening of a hall to every piece.

const HALL: int = 0

static var _saved: String = ""

var _hand: PlayerHand


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("hall_page"))
	_hand = PlayerHand.new(self)


func after_test() -> void:
	PlayerHand.put_back()


## The evening on which every piece is for sale.
func _sit_down() -> void:
	if _saved.is_empty():
		var airport: Airport = PlayerHand.night_of("fogmoor", 1)
		var evening: int = 1
		while airport.sim.pieces().size() < Fields.group(airport.map, "upstairs").size():
			evening += 1
			PlayerHand.play_on(airport, evening)
		_saved = airport.sim.save_text()
	await _hand.sit_down(Airport.open("fogmoor", 1, _saved))


func _standing() -> Array:
	return _hand.game.airport.sim.books().get("upstairs", [])


## The bot has furnished the hall. An empty one says what can be done.
func _clear() -> void:
	_hand.game.orders.set_upstairs([])
	_hand.game.view.halls.refresh()
	await _hand.frames(1)


func test_a_click_on_the_plate_opens_the_page() -> void:
	await _sit_down()
	var cell: Vector2i = _hand.game.airport.source_cell(HALL)
	await _hand.look_at(cell)
	var plate: Vector2 = Vector2.ZERO
	for x: int in range(0, 1900, 20):
		for y: int in range(0, 1000, 20):
			if _hand.game.view.halls.hall_at(Vector2(x, y)) == HALL:
				plate = Vector2(x, y)
	assert_vector(plate).is_not_equal(Vector2.ZERO)
	await _hand.click(plate)
	assert_object(await _hand.page()).is_instanceof(HallPage)


func test_every_piece_is_put_up_and_away_by_mouse() -> void:
	await _sit_down()
	await _clear()
	await _hand.click_field(_hand.game.airport.source_cell(HALL))
	var page: HallPage = await _hand.page() as HallPage
	assert_object(page).is_not_null()
	if page == null:
		return
	for piece: PieceNow in _hand.game.reader.halls.pieces(HALL):
		await _hand.click_on(page.card_of(piece.id).buttons[0])
		assert_int(_standing().size()).override_failure_message(str(piece.id)).is_equal(1)
		await _hand.click_on(page.card_of(piece.id).buttons[0])
		assert_int(_standing().size()).override_failure_message(str(piece.id)).is_equal(0)


## Whoever pays for a tea stall sees one, on a side of its own, and sees it go.
func test_what_is_put_up_stands_in_the_hall() -> void:
	await _sit_down()
	await _clear()
	var upstairs: UpstairsView
	for node: Node in _hand.game.view.find_children("*", "UpstairsView", true, false):
		upstairs = node
	assert_array(Array(upstairs.shown())).is_empty()
	var kinds: Array = _hand.game.airport.sim.pieces().keys()
	for kind: String in kinds:
		var model: Mesh = ModelLibrary.building(UpstairsView.MODELS % kind)
		assert_object(model).override_failure_message(kind).is_not_null()
	var stalls: Array = []
	for kind: String in kinds.slice(0, 2):
		stalls.append({"hall": HALL, "piece": kind})
	assert_str(_hand.game.orders.set_upstairs(stalls)).is_empty()
	await _hand.frames(1)
	assert_int(upstairs.shown().size()).is_equal(2)
	var places: Array = upstairs.get_children().map(
		func(node: Node3D) -> Vector3: return node.position
	)
	assert_float((places[0] as Vector3).distance_to(places[1])).is_greater(3.0)
	await _clear()
	assert_array(Array(upstairs.shown())).is_empty()


func test_every_piece_is_put_up_and_away_by_pad() -> void:
	await _sit_down()
	await _clear()
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	await _hand.look_at(_hand.game.airport.source_cell(HALL))
	await _hand.pad(JOY_BUTTON_A)
	var page: HallPage = await _hand.page() as HallPage
	assert_object(page).is_not_null()
	if page == null:
		return
	for piece: PieceNow in _hand.game.reader.halls.pieces(HALL):
		await _hand.pad_to(page.card_of(piece.id).buttons[0])
		await _hand.pad(JOY_BUTTON_A)
		assert_int(_standing().size()).override_failure_message(str(piece.id)).is_equal(1)
		await _hand.pad_to(page.card_of(piece.id).buttons[0])
		await _hand.pad(JOY_BUTTON_A)
		assert_int(_standing().size()).override_failure_message(str(piece.id)).is_equal(0)


## The words on the plate are as wide as the plate, not twice.
func test_the_strip_of_a_plate_shows_its_words_whole() -> void:
	await _sit_down()
	await _clear()
	var letters: Array[Node] = _hand.game.view.halls.find_children("*", "Label3D", true, false)
	for label: Label3D in letters:
		var stretched: Vector3 = label.global_basis.get_scale()
		assert_float(stretched.x).is_equal_approx(stretched.y, 0.01)
