class_name GameModule
extends Node
## One thing a running game does. Game makes them all in order and tells each one about itself,
## then lets them begin. A module may ask for another one by its name on Game, never for its
## insides.

var game: Game


## Called once, when the modules before it are there.
func join(new_game: Game) -> void:
	game = new_game


## Called once, when all of them are there.
func begin() -> void:
	pass


## Once a frame, in the order of the list, after the picture has moved on.
func advance(_delta: float) -> void:
	pass
