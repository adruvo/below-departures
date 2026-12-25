class_name TableShell
extends Shell
## The interface over a board of the Model Room: a slip with its numbers instead of the purse.

var slip: BoardSlip = BoardSlip.new()


func set_up(port: Port) -> void:
	super(port)
	purse.visible = false
	power.visible = false
	clock.speak_of_boards()
	plan.rename("BOARD_FLIGHTS")
	add_child(slip)
	slip.position = Vector2(Tokens.EDGE, TOP)
	slip.minimum_size_changed.connect(_make_stale)


func panels() -> Array[Control]:
	var all: Array[Control] = super()
	all.append(slip)
	return all


## What lies at the left begins beside or under the slip.
func _arrange() -> void:
	super()
	rail.position.x = slip.position.x + slip.size.x + GAP
	rail.room = clock.position.x - rail.position.x - GAP


func _arrange_plan(top: float, bottom: float) -> void:
	super(maxf(top, slip.position.y + slip.size.y + Clipboard.CLIP + GAP), bottom)
	# With large letters both papers reach down to the bar.
	var over: float = plan.position.x + plan.size.x + GAP - case.position.x
	var is_low: bool = plan.position.y + plan.size.y > case.position.y
	if plan.visible and is_low and over > 0.0:
		case.position.x += over
		chips.position.x += over
