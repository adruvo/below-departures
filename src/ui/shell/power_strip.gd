class_name PowerStrip
extends PanelContainer
## What the machine draws right now against what the building gives, and how hot the fuse is. Only
## where power is short.

const BAR: Vector2 = Vector2(120.0, 10.0)
## From this share on the fuse warns.
const HOT: float = 0.5

var _port: Port
var _words: Label
var _bar: Control = Control.new()


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"CaseBar"
	tooltip_text = "POWER_TIP"
	var row: HBoxContainer = Ui.row(self, 10)
	Ui.picture(row, Ui.icon("power"), 24.0)
	_bar.custom_minimum_size = BAR
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	row.add_child(_bar)
	_words = Ui.label(row, "", &"CaseSmall", false)
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.POWER)


func words() -> String:
	return _words.text


func _on_changed(what: StringName) -> void:
	if what != AirportReader.POWER:
		return
	var power: PowerNow = _port.read.power
	visible = power.limit > 0
	if not visible:
		return
	var is_day: bool = _port.read.clock.is_day
	var numbers: Dictionary = {"draw": power.draw, "limit": power.limit}
	var text: String = tr("POWER_NOW" if is_day or power.draw == 0 else "POWER_PEAK")
	if power.dark > 0.0:
		text = tr("POWER_DARK").format({"seconds": ceili(power.dark)})
	text = text.format(numbers)
	if _words.text != text:
		_words.text = text
		_words.modulate = Tokens.bad_light() if _is_bad() else Color.WHITE
	_bar.queue_redraw()


func _is_bad() -> bool:
	var power: PowerNow = _port.read.power
	return power.dark > 0.0 or power.draw > power.limit


## The draw as a bar, and the heat of the fuse as a thin line under it.
func _draw_bar() -> void:
	var power: PowerNow = _port.read.power
	_bar.draw_style_box(MaterialStyles.box(Tokens.CASE_EDGE, 5), Rect2(Vector2.ZERO, BAR))
	var share: float = clampf(float(power.draw) / power.limit, 0.0, 1.0)
	var ink: Color = Tokens.bad_light() if _is_bad() else Tokens.good_light()
	if share > 0.0:
		var filled: Vector2 = Vector2(maxf(BAR.x * share, BAR.y), BAR.y)
		_bar.draw_style_box(MaterialStyles.box(ink, 5), Rect2(Vector2.ZERO, filled))
	if power.heat > 0.0 and _port.read.clock.is_day:
		var hot: Color = Tokens.bad_light() if power.heat > HOT else Tokens.CREAM_DIM
		_bar.draw_rect(Rect2(0.0, BAR.y + 3.0, BAR.x * minf(power.heat, 1.0), 3.0), hot)
