extends GdUnitTestSuite


func after_test() -> void:
	Juice.reduced_motion = false


func _control() -> Control:
	var control: Control = auto_free(Control.new())
	add_child(control)
	return control


func test_pop_ends_at_full_scale() -> void:
	var control: Control = _control()
	var tween: Tween = Juice.pop(control, 0.05, 0.5)
	assert_vector(control.scale).is_equal(Vector2(0.5, 0.5))
	await tween.finished
	assert_vector(control.scale).is_equal(Vector2.ONE)


func test_punch_returns_to_full_scale() -> void:
	var control: Control = _control()
	var tween: Tween = Juice.punch(control, 0.2, 0.05)
	assert_float(control.scale.x).is_equal_approx(1.2, 0.001)
	await tween.finished
	assert_vector(control.scale).is_equal(Vector2.ONE)


func test_reduced_motion_skips_scale_animation() -> void:
	Juice.reduced_motion = true
	var control: Control = _control()
	Juice.pop(control, 0.05, 0.5)
	assert_vector(control.scale).is_equal(Vector2.ONE)
	Juice.punch(control, 0.5, 0.05)
	assert_vector(control.scale).is_equal(Vector2.ONE)


func test_fades() -> void:
	var control: Control = _control()
	var fade_in: Tween = Juice.fade_in(control, 0.05)
	assert_float(control.modulate.a).is_equal(0.0)
	await fade_in.finished
	assert_float(control.modulate.a).is_equal(1.0)
	await Juice.fade_out(control, 0.05).finished
	assert_float(control.modulate.a).is_equal(0.0)


func test_slide_in_ends_at_rest_position() -> void:
	var control: Control = _control()
	control.position = Vector2(100.0, 50.0)
	var tween: Tween = Juice.slide_in(control, Vector2(-40.0, 0.0), 0.05)
	assert_float(control.modulate.a).is_equal(0.0)
	assert_vector(control.position).is_equal(Vector2(60.0, 50.0))
	await tween.finished
	assert_vector(control.position).is_equal(Vector2(100.0, 50.0))
	assert_float(control.modulate.a).is_equal(1.0)
