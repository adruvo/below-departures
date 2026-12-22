extends GdUnitTestSuite
## What went wrong with a bag is said where it happened, once.

const HARMED: Dictionary = {"type": "harmed", "reason": "broken", "cell": [3.0, 4.0]}


func _view() -> MishapView:
	var view: MishapView = auto_free(MishapView.new())
	add_child(view)
	return view


func test_says_what_happened_until_it_was_read() -> void:
	var view: MishapView = _view()
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	view.handle(HARMED)
	assert_int(view.shown_count()).is_equal(1)
	view.follow(camera, 30.0, MishapView.SECONDS * 0.5)
	assert_int(view.shown_count()).is_equal(1)
	view.follow(camera, 30.0, MishapView.SECONDS)
	assert_int(view.shown_count()).is_equal(0)


func test_does_not_repeat_itself_at_one_place() -> void:
	var view: MishapView = _view()
	view.handle(HARMED)
	view.handle(HARMED)
	view.handle({"type": "lost", "reason": "too_wide", "cell": [8.0, 4.0]})
	assert_int(view.shown_count()).is_equal(2)
	view.clear()
	assert_int(view.shown_count()).is_equal(0)


func test_a_plain_loss_or_one_already_told_is_not_shouted() -> void:
	var view: MishapView = _view()
	view.handle({"type": "lost", "reason": "late", "cell": [8.0, 0.0]})
	view.handle({"type": "lost", "reason": "broken", "cell": [8.0, 0.0]})
	view.handle({"type": "delivered", "cell": [8.0, 0.0]})
	assert_int(view.shown_count()).is_equal(0)
