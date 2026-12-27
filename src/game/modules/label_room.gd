class_name LabelRoom
extends RefCounted
## A label that would lie on its own machine moves the picture, not itself. When it goes, the
## picture goes back to where the player was.

## Room around a label that belongs to it.
const AROUND: float = 50.0

var _shell: Shell
var _rig: CameraRig
var _uncovered: Vector2i = Floors.NOWHERE
## Where the picture was before a label moved it, and where to.
var _left_from: Vector3 = Vector3.INF
var _moved_to: Vector3


func _init(shell: Shell, rig: CameraRig) -> void:
	_shell = shell
	_rig = rig


## Once a frame. `part_at` is where the machine of the label stands on the screen.
func advance(part_at: Vector2) -> void:
	var label: PartLabel = _shell.part
	if not label.visible:
		_uncovered = Floors.NOWHERE
		_go_back()
		return
	if label.part.cell == _uncovered:
		return
	_uncovered = label.part.cell
	var place: Rect2 = label.get_rect().grow(AROUND)
	if not place.has_point(part_at):
		return
	var middle: float = label.position.x * 0.5
	if label.position.x < _shell.size.x * 0.5:
		middle = (place.end.x + _shell.size.x) * 0.5
	var eye: Vector2 = Vector2(middle / _shell.size.x, 0.5)
	if _left_from == Vector3.INF:
		_left_from = _rig.target
	_rig.look_at_cell(Vector2(Floors.flat(label.part.cell)), _rig.distance, _rig.yaw, eye)
	_moved_to = _rig.target


## Not when the player has moved the picture since.
func _go_back() -> void:
	if _left_from != Vector3.INF and _rig.target.is_equal_approx(_moved_to):
		_rig.target = _left_from
	_left_from = Vector3.INF
