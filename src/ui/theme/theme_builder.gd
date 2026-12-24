class_name ThemeBuilder
extends RefCounted
## Builds the theme of the interface in code. tools/build_theme.gd saves the result to
## main_theme.tres, which the project uses as its default theme. Edit here, rebuild, commit both.

const FONT_PATH: String = "res://assets/fonts/Overpass-Variable.ttf"
const MONO_PATH: String = "res://assets/fonts/OverpassMono-Variable.ttf"


static func build() -> Theme:
	var theme: Theme = Theme.new()
	MaterialStyles.add_to(theme)
	theme.default_font = theme.get_font("font", "PaperBody")
	theme.default_font_size = Tokens.TEXT
	theme.set_color("font_color", "Label", Tokens.INK)
	theme.set_constant("separation", "VBoxContainer", Tokens.GAP)
	theme.set_constant("separation", "HBoxContainer", Tokens.GAP)
	_tooltips(theme)
	_sliders(theme)
	_scrolling(theme)
	return theme


static func _tooltips(theme: Theme) -> void:
	theme.set_stylebox("panel", "TooltipPanel", theme.get_stylebox("panel", "CaseTip"))
	theme.set_font("font", "TooltipLabel", theme.get_font("font", "CaseSmall"))
	theme.set_font_size("font_size", "TooltipLabel", Tokens.TEXT_SMALL)
	theme.set_color("font_color", "TooltipLabel", Tokens.CREAM)


static func _sliders(theme: Theme) -> void:
	theme.set_stylebox("slider", "HSlider", _bar(Tokens.PAPER_LINE, 12))
	for state: String in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(state, "HSlider", _bar(Tokens.INK, 12))
	var knob: Texture2D = ThemeIcons.knob(32, Tokens.PAPER_KEY, Tokens.INK)
	theme.set_icon("grabber", "HSlider", knob)
	theme.set_icon("grabber_disabled", "HSlider", knob)
	theme.set_icon("grabber_highlight", "HSlider", ThemeIcons.knob(36, Tokens.GO, Tokens.INK))
	theme.set_stylebox("focus", "HSlider", FocusRing.create(Tokens.RADIUS_TAG))


static func _scrolling(theme: Theme) -> void:
	theme.set_stylebox("scroll", "VScrollBar", _bar(Tokens.PAPER_LOW, 10))
	theme.set_stylebox("grabber", "VScrollBar", _bar(Color("a8976f"), 10))
	for state: String in ["grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", _bar(Tokens.INK_SOFT, 10))


static func _bar(color: Color, height: int) -> StyleBoxFlat:
	var bar: StyleBoxFlat = MaterialStyles.box(color, height / 2)
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		bar.set_content_margin(side, height * 0.5)
	return bar
