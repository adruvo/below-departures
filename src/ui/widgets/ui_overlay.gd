class_name UiOverlay
extends RefCounted
## Opens a modal overlay above a screen: the content below cannot take focus or clicks
## until the overlay closes, then focus returns to where it was.

const META_FOCUS: StringName = &"overlay_restore_focus"
const META_BLOCKED: StringName = &"overlay_blocked"


## blocked is the content to lock, overlay is added to parent (a sibling of blocked).
static func open(blocked: Control, overlay: Control, parent: Node) -> void:
	var viewport: Viewport = blocked.get_viewport()
	var focused: Control = viewport.gui_get_focus_owner() if viewport != null else null
	overlay.set_meta(META_FOCUS, focused)
	overlay.set_meta(META_BLOCKED, blocked)
	blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	parent.add_child(overlay)
	Audio.play(&"ui_open")


static func close(overlay: Control) -> void:
	if overlay.has_meta(META_BLOCKED):
		_give_back(overlay)
	overlay.queue_free()


static func _give_back(overlay: Control) -> void:
	var blocked: Control = overlay.get_meta(META_BLOCKED)
	if is_instance_valid(blocked):
		blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	# What had the focus may be gone by now, so this is not a Control yet.
	var focused: Variant = overlay.get_meta(META_FOCUS) if overlay.has_meta(META_FOCUS) else null
	if is_instance_valid(focused):
		var control: Control = focused
		if control.is_visible_in_tree():
			focus(control)


## Moves focus without the hover sound, for focus a screen sets by itself.
static func focus(control: Control) -> void:
	Audio.quiet_ui()
	control.grab_focus()
