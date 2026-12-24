class_name ThemeBuilder
extends RefCounted
## Builds the UI theme in code. tools/build_theme.gd saves the result to main_theme.tres,
## which the project uses as its default theme. Edit here, rebuild, commit both.

const FONT_PATH: String = "res://assets/fonts/Overpass-Variable.ttf"
const MONO_PATH: String = "res://assets/fonts/OverpassMono-Variable.ttf"
const FONT_SIZE: int = 30
const FONT_SIZE_SMALL: int = 26
const FONT_SIZE_BUTTON: int = 32
const FONT_SIZE_HEADER: int = 60
const FONT_SIZE_TITLE: int = 120
const RADIUS: int = 6


static func build() -> Theme:
	var theme: Theme = Theme.new()
	var regular: Font = _font(400)
	var medium: Font = _font(550)
	var bold: Font = _font(750)
	theme.default_font = regular
	theme.default_font_size = FONT_SIZE
	_labels(theme, medium, bold)
	_buttons(theme, medium)
	_panels(theme)
	_hud(theme, medium, bold)
	_sliders(theme)
	_switches(theme)
	_scrolling(theme)
	MaterialStyles.add_to(theme)
	return theme


static func _font(weight: int) -> FontVariation:
	var font: FontVariation = FontVariation.new()
	var base: Font = load(FONT_PATH)
	font.base_font = base
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	font.variation_opentype = {tag: weight}
	return font


static func _labels(theme: Theme, medium: Font, bold: Font) -> void:
	theme.set_color("font_color", "Label", Palette.TEXT)
	_label_variation(theme, "TitleLabel", bold, FONT_SIZE_TITLE, Palette.TEXT)
	_label_variation(theme, "HeaderLabel", bold, FONT_SIZE_HEADER, Palette.TEXT)
	_label_variation(theme, "SectionLabel", medium, FONT_SIZE_SMALL, Palette.TEXT_DIM)
	_label_variation(theme, "DimLabel", theme.default_font, FONT_SIZE_SMALL, Palette.TEXT_DIM)
	_label_variation(theme, "AccentLabel", medium, 34, Palette.ACCENT)
	_label_variation(theme, "KeycapLabel", medium, 24, Palette.TEXT)
	_label_variation(theme, "ScoreLabel", bold, 72, Palette.TEXT)


static func _label_variation(
	theme: Theme, type: String, font: Font, size: int, color: Color
) -> void:
	theme.set_type_variation(type, "Label")
	theme.set_font("font", type, font)
	theme.set_font_size("font_size", type, size)
	theme.set_color("font_color", type, color)


static func _buttons(theme: Theme, font: Font) -> void:
	theme.set_font("font", "Button", font)
	theme.set_font_size("font_size", "Button", FONT_SIZE_BUTTON)
	theme.set_color("font_color", "Button", Palette.TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Palette.ACCENT_TEXT)
	theme.set_color("font_hover_pressed_color", "Button", Palette.ACCENT_TEXT)
	theme.set_color("font_disabled_color", "Button", Palette.TEXT_DIM.darkened(0.3))
	theme.set_stylebox("normal", "Button", _box(Palette.SURFACE_RAISED, Palette.OUTLINE, 2))
	theme.set_stylebox("hover", "Button", _box(Palette.SURFACE_HOVER, Palette.OUTLINE_BRIGHT, 2))
	theme.set_stylebox("pressed", "Button", _box(Palette.ACCENT, Palette.ACCENT_BRIGHT, 2))
	theme.set_stylebox("disabled", "Button", _box(Palette.SURFACE, Palette.SURFACE_RAISED, 2))
	theme.set_stylebox("focus", "Button", _focus_ring(Palette.ACCENT))

	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_color("font_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_hover_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_focus_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_pressed_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_stylebox("normal", "PrimaryButton", _box(Palette.ACCENT, Palette.ACCENT, 2))
	var primary_hover: StyleBoxFlat = _box(Palette.ACCENT_BRIGHT, Palette.ACCENT_BRIGHT, 2)
	theme.set_stylebox("hover", "PrimaryButton", primary_hover)
	var primary_pressed: StyleBoxFlat = _box(Palette.ACCENT.darkened(0.15), Palette.ACCENT, 2)
	theme.set_stylebox("pressed", "PrimaryButton", primary_pressed)
	theme.set_stylebox("focus", "PrimaryButton", _focus_ring(Color.WHITE))

	theme.set_type_variation("SmallButton", "Button")
	theme.set_font_size("font_size", "SmallButton", FONT_SIZE_SMALL)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var small: StyleBoxFlat = theme.get_stylebox(state, "Button").duplicate()
		small.set_corner_radius_all(RADIUS)
		small.content_margin_left = 20.0
		small.content_margin_right = 20.0
		small.content_margin_top = 8.0
		small.content_margin_bottom = 8.0
		theme.set_stylebox(state, "SmallButton", small)
	var small_focus: StyleBoxFlat = _focus_ring(Palette.ACCENT)
	small_focus.set_corner_radius_all(RADIUS + 4)
	theme.set_stylebox("focus", "SmallButton", small_focus)


static func _panels(theme: Theme) -> void:
	var panel: StyleBoxFlat = _box(Palette.SURFACE, Palette.OUTLINE, 2)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(48.0)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel.shadow_size = 32
	panel.shadow_offset = Vector2(0.0, 12.0)
	theme.set_stylebox("panel", "PanelContainer", panel)

	var row: StyleBoxFlat = _box(Color(Palette.SURFACE_RAISED, 0.55), Color.TRANSPARENT, 0)
	row.set_corner_radius_all(8)
	row.content_margin_left = 28.0
	row.content_margin_right = 20.0
	row.content_margin_top = 10.0
	row.content_margin_bottom = 10.0
	theme.set_type_variation("RowPanel", "PanelContainer")
	theme.set_stylebox("panel", "RowPanel", row)

	var keycap: StyleBoxFlat = _box(Palette.SURFACE_RAISED, Palette.OUTLINE_BRIGHT, 2)
	keycap.set_corner_radius_all(9)
	keycap.border_width_bottom = 5
	keycap.content_margin_left = 14.0
	keycap.content_margin_right = 14.0
	keycap.content_margin_top = 3.0
	keycap.content_margin_bottom = 4.0
	theme.set_type_variation("KeycapPanel", "PanelContainer")
	theme.set_stylebox("panel", "KeycapPanel", keycap)

	var toast: StyleBoxFlat = _box(Palette.SURFACE_RAISED, Palette.ACCENT, 2)
	toast.set_corner_radius_all(8)
	toast.content_margin_left = 36.0
	toast.content_margin_right = 36.0
	toast.content_margin_top = 18.0
	toast.content_margin_bottom = 18.0
	toast.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	toast.shadow_size = 20
	theme.set_type_variation("ToastPanel", "PanelContainer")
	theme.set_stylebox("panel", "ToastPanel", toast)

	var caption: StyleBoxFlat = _box(Color(Palette.SURFACE, 0.86), Color.TRANSPARENT, 0)
	caption.set_corner_radius_all(6)
	caption.content_margin_left = 18.0
	caption.content_margin_right = 18.0
	caption.content_margin_top = 5.0
	caption.content_margin_bottom = 6.0
	theme.set_type_variation("CaptionPanel", "PanelContainer")
	theme.set_stylebox("panel", "CaptionPanel", caption)

	var badge: StyleBoxFlat = _box(Color(Palette.ACCENT, 0.16), Palette.ACCENT, 2)
	badge.set_corner_radius_all(RADIUS)
	badge.content_margin_left = 16.0
	badge.content_margin_right = 16.0
	badge.content_margin_top = 2.0
	badge.content_margin_bottom = 2.0
	theme.set_type_variation("BadgePanel", "PanelContainer")
	theme.set_stylebox("panel", "BadgePanel", badge)

	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Palette.OUTLINE
	line.thickness = 2
	theme.set_stylebox("separator", "HSeparator", line)
	theme.set_constant("separation", "HSeparator", 24)
	theme.set_constant("separation", "VBoxContainer", 14)
	theme.set_constant("separation", "HBoxContainer", 16)


## Compact panels, buttons and labels that lie over the running game.
static func _hud(theme: Theme, medium: Font, bold: Font) -> void:
	var board: StyleBoxFlat = _box(Color(Palette.BACKGROUND_DEEP, 0.93), Palette.SURFACE_RAISED, 2)
	board.set_corner_radius_all(8)
	board.set_content_margin_all(16.0)
	board.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	board.shadow_size = 14
	theme.set_type_variation("BoardPanel", "PanelContainer")
	theme.set_stylebox("panel", "BoardPanel", board)
	# Nothing shines through a text that explains something.
	var tip: StyleBoxFlat = board.duplicate()
	tip.bg_color = Palette.BACKGROUND_DEEP
	tip.border_color = Palette.OUTLINE
	theme.set_type_variation("TipPanel", "PanelContainer")
	theme.set_stylebox("panel", "TipPanel", tip)
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_font("font", "TooltipLabel", medium)
	theme.set_font_size("font_size", "TooltipLabel", 24)
	theme.set_color("font_color", "TooltipLabel", Palette.TEXT)
	var hint: StyleBoxFlat = board.duplicate()
	hint.bg_color = Palette.ACCENT
	hint.border_color = Palette.ACCENT_BRIGHT
	hint.content_margin_left = 24.0
	hint.content_margin_right = 24.0
	theme.set_type_variation("SignPanel", "PanelContainer")
	theme.set_stylebox("panel", "SignPanel", hint)
	theme.set_type_variation("ToolButton", "Button")
	theme.set_type_variation("ChipButton", "Button")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = theme.get_stylebox(state, "Button").duplicate()
		style.set_content_margin_all(6.0)
		theme.set_stylebox(state, "ToolButton", style)
		var chip: StyleBoxFlat = style.duplicate()
		chip.content_margin_left = 16.0
		chip.content_margin_right = 16.0
		theme.set_stylebox(state, "ChipButton", chip)
	theme.set_font_size("font_size", "ChipButton", 24)
	theme.set_font_size("font_size", "ToolButton", 24)
	var mono: FontVariation = FontVariation.new()
	var mono_base: Font = load(MONO_PATH)
	mono.base_font = mono_base
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	mono.variation_opentype = {tag: 600}
	_label_variation(theme, "MonoLabel", mono, 26, Palette.TEXT)
	_label_variation(theme, "ClockLabel", mono, 52, Palette.TEXT)
	_label_variation(theme, "PlateLabel", bold, 24, Palette.TEXT)
	_label_variation(theme, "BodyLabel", theme.default_font, 26, Palette.TEXT)
	_label_variation(theme, "TinyLabel", medium, 24, Palette.TEXT_DIM)
	_label_variation(theme, "SignLabel", medium, 30, Palette.ACCENT_TEXT)
	_label_variation(theme, "PanelTitle", bold, 34, Palette.TEXT)
	_label_variation(theme, "MoneyLabel", bold, 38, Palette.TEXT)


static func _sliders(theme: Theme) -> void:
	var track: StyleBoxFlat = _bar(Palette.OUTLINE, 10)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", _bar(Palette.TEXT_DIM, 10))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(Palette.ACCENT, 10))
	theme.set_icon("grabber", "HSlider", ThemeIcons.knob(34, Palette.TEXT, Palette.SURFACE))
	var hot: Texture2D = ThemeIcons.knob(40, Palette.ACCENT, Color.WHITE)
	theme.set_icon("grabber_highlight", "HSlider", hot)
	theme.set_icon(
		"grabber_disabled", "HSlider", ThemeIcons.knob(34, Palette.OUTLINE, Palette.SURFACE)
	)


static func _switches(theme: Theme) -> void:
	var on: Texture2D = ThemeIcons.switch(true, Palette.ACCENT, Palette.ACCENT_TEXT)
	var off: Texture2D = ThemeIcons.switch(false, Palette.OUTLINE, Palette.TEXT_DIM)
	for name: String in ["checked", "checked_mirrored", "checked_disabled"]:
		theme.set_icon(name, "CheckButton", on)
	for name: String in ["unchecked", "unchecked_mirrored", "unchecked_disabled"]:
		theme.set_icon(name, "CheckButton", off)
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	empty.set_content_margin_all(6.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", empty)
	var ring: StyleBoxFlat = _focus_ring(Palette.ACCENT)
	ring.set_corner_radius_all(24)
	ring.set_expand_margin_all(2.0)
	theme.set_stylebox("focus", "CheckButton", ring)
	theme.set_color("font_pressed_color", "CheckButton", Palette.TEXT)
	theme.set_color("font_hover_pressed_color", "CheckButton", Palette.TEXT)


static func _scrolling(theme: Theme) -> void:
	var back: StyleBoxFlat = _bar(Color(Palette.OUTLINE, 0.35), 8)
	back.content_margin_left = 4.0
	back.content_margin_right = 4.0
	theme.set_stylebox("scroll", "VScrollBar", back)
	theme.set_stylebox("grabber", "VScrollBar", _bar(Palette.OUTLINE_BRIGHT, 8))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _bar(Palette.TEXT_DIM, 8))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _bar(Palette.ACCENT, 8))


static func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(RADIUS)
	box.content_margin_left = 36.0
	box.content_margin_right = 36.0
	box.content_margin_top = 16.0
	box.content_margin_bottom = 16.0
	box.anti_aliasing_size = 1.5
	return box


static func _focus_ring(color: Color) -> StyleBoxFlat:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = color
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(RADIUS + 6)
	ring.set_expand_margin_all(7.0)
	ring.anti_aliasing_size = 1.5
	return ring


static func _bar(color: Color, height: int) -> StyleBoxFlat:
	var bar: StyleBoxFlat = StyleBoxFlat.new()
	bar.bg_color = color
	bar.set_corner_radius_all(height / 2)
	bar.content_margin_top = float(height) * 0.5
	bar.content_margin_bottom = float(height) * 0.5
	return bar
