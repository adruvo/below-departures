class_name WorryNow
extends RefCounted
## One thing that goes wrong or is about to, in words, with the place to go to.

enum Kind { ANNOUNCED, FAULT, QUEUE, MOTOR, DARK, AHEAD }

var kind: Kind = Kind.QUEUE
var title: String = ""
var detail: String = ""
## Name of the icon.
var icon: String = "warning"
## Floors.NOWHERE when it is everywhere, or nobody knows yet.
var cell: Vector2i = Floors.NOWHERE
var bags: int = 0
## Fills in the words. Called once, for the worry that is shown.
var writer: Callable = Callable()


func put_into_words() -> void:
	if writer.is_valid():
		writer.call(self)
		writer = Callable()


func has_place() -> bool:
	return cell != Floors.NOWHERE


## Whether both say the same, so that nothing has to be written again.
func reads_like(other: WorryNow) -> bool:
	return (
		other != null
		and title == other.title
		and detail == other.detail
		and cell == other.cell
		and kind == other.kind
	)
