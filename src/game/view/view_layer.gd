class_name ViewLayer
extends Node3D
## One part of the picture of an airport. AirportView holds a list of them and knows none of them by
## name: whoever adds a part to the picture writes a layer and puts it on that list. Every function
## is there to be overridden, nobody has to.


static func rebuild_all(layers: Array[ViewLayer]) -> void:
	for layer: ViewLayer in layers:
		layer.rebuild()


## Called once, in the order of the list.
func set_up(_stage: ViewStage) -> void:
	pass


## Once a frame.
func move(_moment: ViewMoment) -> void:
	pass


## After each beat of the simulation, 20 times a second. `motions` are triples of cell and kind.
func beat(_motions: PackedInt32Array) -> void:
	pass


## Something happened, see native/sim/src/event.rs.
func handle(_event: Dictionary) -> void:
	pass


## The machine is another one now, or a day began or ended.
func rebuild() -> void:
	pass


## The player looks at another floor, see Floors.
func show_floor(_floor: int) -> void:
	pass


## Somebody builds, and what hangs or stands in the way makes itself thin.
func step_aside(_is_aside: bool) -> void:
	pass


## Money, stamps, works or the day changed.
func refresh_books() -> void:
	pass


## The player owns more land.
func refresh_land() -> void:
	pass
