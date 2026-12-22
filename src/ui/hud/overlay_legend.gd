class_name OverlayLegend
extends PanelContainer
## Explains the colors of the overlay that is on.

const BAR: Vector2 = Vector2(300.0, 16.0)
## The same colors as heat_color in overlay.gdshaderinc, as they look on screen.
const HEAT: Array[Color] = [Color("2f6fb0"), Color("2fc4bb"), Color("ffc02f"), Color("ff3f24")]
const LATE: Color = Color("ff3f24")
const HURRY: Color = Color("ffbb2f")

var _overlay: FlowOverlay
var _heat: VBoxContainer
var _late: VBoxContainer
var _late_text: Label


func set_up(overlay: FlowOverlay) -> void:
	_overlay = overlay
	theme_type_variation = &"BoardPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = Ui.column(self)
	_heat = Ui.column(column, 6)
	Ui.label(_heat, "OVERLAY_HEAT", &"BodyLabel")
	_heat.add_child(_scale())
	var ends: HBoxContainer = Ui.row(_heat)
	Ui.label(ends, "OVERLAY_HEAT_LOW", &"TinyLabel").size_flags_horizontal = SIZE_EXPAND_FILL
	Ui.label(ends, "OVERLAY_HEAT_HIGH", &"TinyLabel")
	_late = Ui.column(column, 6)
	_late_text = Ui.label(_late, "", &"BodyLabel", false)
	_add_dot(LATE, "OVERLAY_LATE_MISSED")
	_add_dot(HURRY, "OVERLAY_LATE_HURRY")
	overlay.changed.connect(_on_changed)
	_on_changed(overlay.mode)


func _process(_delta: float) -> void:
	if _late.is_visible_in_tree():
		_late_text.text = tr("OVERLAY_LATE").format({"count": _overlay.late_count()})


func _on_changed(mode: FlowOverlay.Mode) -> void:
	visible = mode != FlowOverlay.Mode.NONE
	_heat.visible = mode == FlowOverlay.Mode.HEAT
	_late.visible = mode == FlowOverlay.Mode.LATE


func _scale() -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.33, 0.6, 1.0])
	gradient.colors = PackedColorArray(HEAT)
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	var bar: TextureRect = Ui.picture(self, texture, BAR.y)
	remove_child(bar)
	bar.custom_minimum_size = BAR
	bar.stretch_mode = TextureRect.STRETCH_SCALE
	return bar


func _add_dot(color: Color, text: String) -> void:
	var row: HBoxContainer = Ui.row(_late, 10)
	var dot: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(9)
	dot.add_theme_stylebox_override("panel", style)
	dot.custom_minimum_size = Vector2(18.0, 18.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	Ui.label(row, text, &"TinyLabel")
