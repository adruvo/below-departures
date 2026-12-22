class_name PowerGauge
extends PanelContainer
## Power of all parts together against what the building gives. Only where that matters.

const BAR: Vector2 = Vector2(150.0, 12.0)
## From this share on the bar warns.
const NEARLY_FULL: float = 0.9

var _bar: ProgressBar = ProgressBar.new()
var _numbers: Label
var _fill: StyleBoxFlat = StyleBoxFlat.new()


func _init() -> void:
	theme_type_variation = &"BoardPanel"
	tooltip_text = "POWER_TIP"
	var row: HBoxContainer = Ui.row(self, 12)
	Ui.picture(row, Ui.icon("power"), 32.0)
	var column: VBoxContainer = Ui.column(row, 4)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_numbers = Ui.label(column, "", &"TinyLabel", false)
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", _fill)
	column.add_child(_bar)


## `power` is what the parts take and what there is, 0 where nobody counts.
func show_power(power: Vector2i) -> void:
	visible = power.y > 0
	if not visible:
		return
	_numbers.text = "%d / %d kW" % [power.x, power.y]
	_bar.max_value = power.y
	_bar.value = power.x
	var is_tight: bool = power.x > power.y * NEARLY_FULL
	_fill.bg_color = Palette.negative() if is_tight else Palette.positive()
