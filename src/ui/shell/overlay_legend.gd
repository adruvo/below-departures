class_name OverlayLegend
extends PanelContainer
## Explains the colours of the overlay that is on, on the dark case: it reports, it asks nothing.

const BAR: Vector2 = Vector2(300.0, 14.0)
## The same colors as heat_color in overlay.gdshaderinc, as they look on screen.
const HEAT: Array[Color] = [Color("2f6fb0"), Color("2fc4bb"), Color("ffc02f"), Color("ff3f24")]
const LATE: Color = Palette.ALARM
const MOST_REASONS: int = 3
const REASON_WIDTH: float = 300.0
const LOOK_SECONDS: float = 0.5
const HURRY: Color = Color("f2cda8")

var _port: Port
var _reasons: VBoxContainer
var _until_look: float = 0.0
var _heat: VBoxContainer
var _late: VBoxContainer
var _late_text: Label
var _shown: Array[LateReason] = []


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"CasePanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = Ui.column(self)
	_heat = Ui.column(column, 7)
	Ui.label(_heat, "OVERLAY_HEAT", &"CaseStrong")
	_heat.add_child(_scale())
	var ends: HBoxContainer = Ui.row(_heat)
	Ui.label(ends, "OVERLAY_HEAT_LOW", &"CaseNote").size_flags_horizontal = SIZE_EXPAND_FILL
	Ui.label(ends, "OVERLAY_HEAT_HIGH", &"CaseNote")
	_late = Ui.column(column, 7)
	_late_text = Ui.label(_late, "", &"CaseStrong", false)
	_add_dot(LATE, "OVERLAY_LATE_MISSED")
	_add_dot(HURRY, "OVERLAY_LATE_HURRY")
	_reasons = Ui.column(_late, 4)
	port.stage.changed.connect(_show_overlay)
	_show_overlay()


func _process(delta: float) -> void:
	_until_look -= delta
	if _late.is_visible_in_tree() and _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		_show_reasons()


func _show_overlay() -> void:
	visible = not _port.stage.overlay.is_empty()
	_heat.visible = _port.stage.overlay == Stage.HEAT
	_late.visible = _port.stage.overlay == Stage.LATE
	_until_look = 0.0


## The same number as on the board: bags that a plane left behind and those still on the belts.
func _show_reasons() -> void:
	var reasons: Array[LateReason] = _port.read.worries.late_reasons()
	if LateReason.read_the_same(reasons, _shown):
		return
	_shown = reasons
	var count: int = 0
	Ui.clear(_reasons)
	for reason: LateReason in reasons:
		count += reason.bags
	_late_text.text = tr("OVERLAY_LATE").format({"count": count})
	for reason: LateReason in reasons.slice(0, MOST_REASONS):
		var row: HBoxContainer = Ui.row(_reasons, 10)
		var bags: Label = Ui.label(row, str(reason.bags), &"CaseNumber", false)
		bags.custom_minimum_size.x = 44.0
		var words: Label = Ui.paragraph(row, reason.title, &"CaseSmall", REASON_WIDTH)
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _scale() -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.33, 0.6, 1.0])
	gradient.colors = PackedColorArray(HEAT)
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	var bar: TextureRect = TextureRect.new()
	bar.texture = texture
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.custom_minimum_size = BAR
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func _add_dot(color: Color, text: String) -> void:
	var row: HBoxContainer = Ui.row(_late, 10)
	var dot: Panel = Panel.new()
	dot.add_theme_stylebox_override("panel", MaterialStyles.box(color, 9))
	dot.custom_minimum_size = Vector2(18.0, 18.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	Ui.label(row, text, &"CaseNote")
