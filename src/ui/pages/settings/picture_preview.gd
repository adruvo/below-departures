class_name PicturePreview
extends Control
## A corner of the hall behind the page, pixel by pixel as the game draws it now. When something
## changes, the new picture is drawn over the old one like a blind.

const WIPE_SECONDS: float = 0.7
const LINE: float = 3.0
const EDGE: float = 6.0
## A node of this group is worth a look: something with edges, light and shadow around it.
const SPOT: StringName = &"worth_a_look"
const LENS: float = 24.0
## From here it is seen, and this far below its top.
const AWAY: float = 16.0
const BELOW: float = 1.9

var _screen: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
## What it looked like before the last change.
var _before: ImageTexture
## 0 shows only the old picture, 1 only the new one.
var _way: float = 1.0
var _wipe: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_screen.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_screen.audio_listener_enable_3d = false
	add_child(_screen)
	_screen.add_child(_camera)
	_camera.fov = LENS


func _ready() -> void:
	var main: Viewport = get_tree().root
	_screen.world_3d = main.world_3d
	PictureLevels.dress(_screen, Settings.data.picture)
	resized.connect(_fit)
	main.size_changed.connect(_fit)
	_fit()


## There is a hall to look at.
func has_hall() -> bool:
	return get_tree().root.get_camera_3d() != null


## Call it before the setting changes.
func keep_old() -> void:
	if not has_hall() or DisplayServer.get_name() == "headless":
		return
	_before = ImageTexture.create_from_image(_screen.get_texture().get_image())


func show_new() -> void:
	PictureLevels.dress(_screen, Settings.data.picture)
	if _wipe != null:
		_wipe.kill()
	_way = 1.0
	if _before == null or Juice.reduced_motion:
		return
	_way = 0.0
	_wipe = create_tween()
	_wipe.tween_property(self, "_way", 1.0, WIPE_SECONDS).set_trans(Tween.TRANS_SINE)


func _process(_delta: float) -> void:
	var seen: Camera3D = get_tree().root.get_camera_3d()
	if seen == null:
		return
	var spot: Node3D = get_tree().get_first_node_in_group(SPOT) as Node3D
	var at: Transform3D = seen.global_transform
	if spot != null:
		at.origin = spot.global_position + Vector3.DOWN * BELOW + at.basis.z.normalized() * AWAY
	_camera.global_transform = at
	_camera.near = seen.near
	_camera.far = seen.far
	queue_redraw()


func _draw() -> void:
	var whole: Rect2 = Rect2(Vector2.ZERO, size)
	draw_texture_rect(_screen.get_texture(), whole, false)
	if _way < 1.0 and _before != null:
		var edge: float = roundf(size.x * _way)
		var share: float = _way * _before.get_width()
		draw_texture_rect_region(
			_before,
			Rect2(edge, 0.0, size.x - edge, size.y),
			Rect2(share, 0.0, _before.get_width() - share, _before.get_height())
		)
		draw_rect(Rect2(edge, 0.0, LINE, size.y), Tokens.PAPER_KEY)
	# A photograph has a white edge.
	draw_rect(whole.grow(-EDGE * 0.5), Tokens.PAPER_KEY, false, EDGE)


func _fit() -> void:
	var pixels: Vector2 = size * get_viewport().get_screen_transform().get_scale()
	_screen.size = Vector2i(pixels.max(Vector2.ONE * 2.0))
