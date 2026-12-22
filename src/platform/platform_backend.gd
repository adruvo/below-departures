class_name PlatformBackend
extends RefCounted
## Interface to the store platform the game runs on (Steam, or nothing).
##
## Game code talks to Platform.backend and never to a platform SDK. Subclasses override
## everything.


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


## Opens the store page of the full game. False when there is no store to open.
func open_store_page() -> bool:
	return false


## What friends see next to the player's name.
func set_rich_presence(_key: String, _value: String) -> bool:
	return false


func clear_rich_presence() -> void:
	pass
