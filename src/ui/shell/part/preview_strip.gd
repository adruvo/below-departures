class_name PreviewStrip
extends PanelContainer
## What the rule would have done with the last bags: a sentence, and a bar for each bag. Those that
## leave stand up in the colour of their flight, the others lie low.

const BAR_HEIGHT: float = 22.0
const LOW: float = 9.0
const GAP: float = 6.0
const MOST: int = 20

var _port: Port
var _sentence: RichTextLabel = RichTextLabel.new()
var _bars: Control = Control.new()
var _shown: RulePreview


func _init(port: Port) -> void:
	_port = port
	theme_type_variation = &"PaperInset"
	var column: VBoxContainer = Ui.column(self, 8)
	_sentence.fit_content = true
	_sentence.bbcode_enabled = true
	_sentence.scroll_active = false
	_sentence.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sentence.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_sentence)
	_bars.custom_minimum_size.y = BAR_HEIGHT
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_bars.visible = false
	column.add_child(_bars)


func _ready() -> void:
	for look: Array in [["normal_font", &"PaperBody"], ["bold_font", &"PaperStrong"]]:
		var type: StringName = look[1]
		_sentence.add_theme_font_override(str(look[0]), get_theme_font(&"font", type))
	for size_name: String in ["normal_font_size", "bold_font_size"]:
		_sentence.add_theme_font_size_override(size_name, Tokens.TEXT)
	_sentence.add_theme_color_override("default_color", Tokens.INK)
	# Room for a second line from the start: the buttons below stay where they are.
	var font: Font = get_theme_font(&"font", &"PaperBody")
	_sentence.custom_minimum_size.y = 2.0 * font.get_height(Tokens.TEXT)


func show_preview(preview: RulePreview, is_blank: bool) -> void:
	if preview.reads_like(_shown):
		return
	_shown = preview
	_bars.visible = preview.count() > 0
	_sentence.text = _words(preview, is_blank)
	_bars.queue_redraw()


func text() -> String:
	return _sentence.get_parsed_text()


func _words(preview: RulePreview, is_blank: bool) -> String:
	if preview.count() > 0:
		return Counted.text("PREVIEW_BAGS", preview.leaving).format(
			{"count": preview.count(), "leaving": preview.leaving}
		)
	if preview.of_day > 0 and not is_blank:
		var key: String = "PREVIEW_TODAY" if _port.read.clock.is_day else "PREVIEW_TOMORROW"
		return tr(key).format({"leaving": preview.day, "count": preview.of_day})
	return tr("PREVIEW_NONE")


func _draw_bars() -> void:
	var width: float = (_bars.size.x + GAP) / MOST - GAP
	for index: int in _shown.count():
		var leaves: bool = _shown.leaves[index] > 0
		var height: float = BAR_HEIGHT if leaves else LOW
		var flight: FlightNow = _port.read.board.flight_of(_shown.flights[index])
		var color: Color = Tokens.PAPER_LINE
		if leaves:
			color = flight.color if flight != null else Tokens.INK_SOFT
		var place: Rect2 = Rect2(index * (width + GAP), BAR_HEIGHT - height, width, height)
		_bars.draw_style_box(MaterialStyles.box(color, 4), place)
