class_name UiOverlay
extends RefCounted
## Opens a modal overlay above a screen: the content below cannot take focus or clicks
## until the overlay closes, then focus returns to where it was.

const META_FOCUS: StringName = &"overlay_restore_focus"
## Where it stood in what lies below, for content that was built anew meanwhile.
const META_PLACE: StringName = &"overlay_restore_place"
const META_BLOCKED: StringName = &"overlay_blocked"


## blocked is the content to lock, overlay is added to parent (a sibling of blocked).
static func open(blocked: Control, overlay: Control, parent: Node) -> void:
	var viewport: Viewport = blocked.get_viewport()
	var focused: Control = viewport.gui_get_focus_owner() if viewport != null else null
	overlay.set_meta(META_FOCUS, focused)
	overlay.set_meta(META_BLOCKED, blocked)
	if focused != null and blocked.is_ancestor_of(focused):
		overlay.set_meta(META_PLACE, blocked.get_path_to(focused))
	blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	parent.add_child(overlay)
	Audio.play(&"ui_open")


static func close(overlay: Control) -> void:
	if overlay.has_meta(META_BLOCKED):
		_give_back(overlay)
	overlay.queue_free()


static func _give_back(overlay: Control) -> void:
	var blocked: Control = overlay.get_meta(META_BLOCKED)
	if not is_instance_valid(blocked):
		return
	blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	# What had the focus may be gone by now, so this is not a Control yet.
	var focused: Variant = overlay.get_meta(META_FOCUS) if overlay.has_meta(META_FOCUS) else null
	var control: Control = focused if is_instance_valid(focused) else null
	if control == null and overlay.has_meta(META_PLACE):
		var place: NodePath = overlay.get_meta(META_PLACE)
		control = blocked.get_node_or_null(place) as Control
	if control != null and control.is_visible_in_tree():
		focus(control)


## Whether an overlay lies over this, which then has no say in what a key means.
static func covers(control: Control) -> bool:
	var above: Control = control
	while above != null:
		if above.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
			return true
		above = above.get_parent() as Control
	return false


## Moves focus without the hover sound, for focus a screen sets by itself.
static func focus(control: Control) -> void:
	Audio.quiet_ui()
	control.grab_focus()
