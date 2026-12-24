extends GdUnitTestSuite
## Work that is spread over pictures: one errand each, in order.

var _done: Array[String] = []


func before_test() -> void:
	_done.clear()


func _errands() -> Errands:
	var errands: Errands = auto_free(Errands.new())
	add_child(errands)
	return errands


func _note(what: String) -> void:
	_done.append(what)


func test_one_errand_is_run_in_each_picture() -> void:
	var errands: Errands = _errands()
	errands.set_process(false)
	errands.add(_note.bind("rebuild"))
	errands.add(_note.bind("page"))
	errands._process(0.0)
	assert_array(_done).is_empty()
	await get_tree().process_frame
	errands._process(0.0)
	assert_array(_done).is_equal(["rebuild"])
	assert_bool(errands.is_done()).is_false()
	errands._process(0.0)
	assert_array(_done).is_equal(["rebuild", "page"])
	assert_bool(errands.is_done()).is_true()
