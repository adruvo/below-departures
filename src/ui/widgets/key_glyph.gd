class_name KeyGlyph
extends RefCounted
## The key or button of an action as a control: a keycap with letters, or the button of the pad.


## Null when nothing is bound on the device in use.
static func of(action: StringName, height: float = PadGlyph.SIDE) -> Control:
	var event: InputEvent = InputGlyphs.action_event(action, InputHints.device)
	if event == null:
		return null
	if InputGlyphs.has_picture(event):
		return PadGlyph.create(event, InputHints.family, height)
	return _keycap(InputGlyphs.event_text(event))


static func _keycap(text: String) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.theme_type_variation = &"KeycapPanel"
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.label(cap, text, &"KeycapLabel", false)
	return cap
