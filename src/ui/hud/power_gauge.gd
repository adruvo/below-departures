class_name PowerGauge
extends PanelContainer
## What the machine draws right now against what the building gives, and how hot the fuse is. Only
## where power is short.

const BAR: Vector2 = Vector2(150.0, 12.0)
const FUSE_BAR: Vector2 = Vector2(150.0, 6.0)
## From this heat on, in thousandths, the fuse warns.
const HOT: int = 500

var _bar: ProgressBar = ProgressBar.new()
var _fuse_bar: ProgressBar = ProgressBar.new()
var _numbers: Label
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _fuse_fill: StyleBoxFlat = StyleBoxFlat.new()
var _groove: StyleBoxFlat = StyleBoxFlat.new()


func _init() -> void:
	theme_type_variation = &"BoardPanel"
	tooltip_text = "POWER_TIP"
	var row: HBoxContainer = Ui.row(self, 12)
	Ui.picture(row, Ui.icon("power"), 32.0)
	var column: VBoxContainer = Ui.column(row, 4)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_groove.bg_color = Palette.OUTLINE
	_groove.set_corner_radius_all(3)
	_numbers = Ui.label(column, "", &"TinyLabel", false)
	_add_bar(column, _bar, BAR, _fill)
	_add_bar(column, _fuse_bar, FUSE_BAR, _fuse_fill)
	_fuse_bar.max_value = 1000.0


## `fuse` comes from the sim. At night it says how much the last day took at most.
func show_fuse(fuse: Dictionary, is_day: bool) -> void:
	var limit: int = Fields.whole(fuse, "limit")
	visible = limit > 0
	if not visible:
		return
	var draw: int = Fields.whole(fuse, "draw" if is_day else "peak")
	var dark: float = Fields.number(fuse, "dark")
	var heat: int = Fields.whole(fuse, "heat")
	_numbers.text = _words(draw, limit, dark, is_day)
	_bar.max_value = limit
	_bar.value = draw
	_fill.bg_color = Palette.negative() if draw > limit else Palette.positive()
	_fuse_bar.visible = is_day
	_fuse_bar.value = 1000 if dark > 0.0 else heat
	_fuse_fill.bg_color = Palette.negative() if dark > 0.0 or heat > HOT else Palette.ACCENT


func _words(draw: int, limit: int, dark: float, is_day: bool) -> String:
	if is_day and dark > 0.0:
		return tr("POWER_DARK").format({"seconds": ceili(dark)})
	var word: String = "POWER_NOW" if is_day or draw == 0 else "POWER_PEAK"
	return tr(word).format({"draw": draw, "limit": limit})


func _add_bar(parent: Node, bar: ProgressBar, size: Vector2, fill: StyleBoxFlat) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size = size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", _groove)
	parent.add_child(bar)
