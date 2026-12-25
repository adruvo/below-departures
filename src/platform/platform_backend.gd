class_name PlatformBackend
extends RefCounted
## Interface to the store platform the game runs on (Steam, or nothing).
##
## Game code talks to Platform.backend and never to a platform SDK. Subclasses override
## everything.

## The best of a board came: rows of {rank, name, score, is_me, plan}, the first one ahead. An empty
## name is the player on this computer. Nobody has checked a score yet: `plan` is what was handed in
## with it, empty when there was nothing.
signal board_arrived(board: String, rows: Array[Dictionary])

## How the name of a board begins on which the least score is the best one.
const LEAST_FIRST: String = "least_"


static func is_least_first(board: String) -> bool:
	return board.begins_with(LEAST_FIRST)


func backend_name() -> String:
	return "base"


## Returns false when the platform is not usable; the factory then falls back.
func initialize() -> bool:
	return false


func shutdown() -> void:
	pass


## Called every frame by the Platform autoload (SDK callbacks).
func tick() -> void:
	pass


## Takes effect at once and is shown by the platform.
func unlock_achievement(_id: String) -> bool:
	return false


func is_achievement_unlocked(_id: String) -> bool:
	return false


## Hands in a score and the plan that earned it. A board keeps the best one of each player, which is
## the least where the name begins with `LEAST_FIRST`. False when there are no boards.
func submit_score(_board: String, _score: int, _plan: PackedByteArray) -> bool:
	return false


## Asks for the best of a board, `board_arrived` answers. False when there are no boards.
func ask_for_board(_board: String) -> bool:
	return false


## Opens the store page of the full game. False when there is no store to open.
func open_store_page() -> bool:
	return false


## What friends see next to the player's name.
func set_rich_presence(_key: String, _value: String) -> bool:
	return false


func clear_rich_presence() -> void:
	pass
