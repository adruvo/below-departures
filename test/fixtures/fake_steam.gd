# gdlint: disable=function-name
class_name FakeSteam
extends RefCounted
## Stand-in for the GodotSteam 4.24 singleton: the same method names, argument order and return
## shapes as the real extension, as far as SteamBackend uses it. tools\\steam_check.cmd checks
## the same calls against a real Steam client.

var init_status: int = 0
var init_app_ids: Array[int] = []
var callbacks_run: int = 0
var calls: PackedStringArray = PackedStringArray()
var achievements: Dictionary[String, bool] = {}
var overlay_enabled: bool = false
var rich_presence: Dictionary[String, String] = {}


func steamInitEx(app_id: int = 0, _embed_callbacks: bool = false) -> Dictionary:
	calls.append("steamInitEx")
	init_app_ids.append(app_id)
	return {"status": init_status, "verbal": "fake"}


func steamShutdown() -> void:
	calls.append("steamShutdown")


func run_callbacks() -> void:
	callbacks_run += 1


func setAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = true
	return true


func getAchievement(achievement_name: String) -> Dictionary:
	return {"ret": true, "achieved": achievements.get(achievement_name, false)}


func clearAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = false
	return true


func storeStats() -> bool:
	calls.append("storeStats")
	return true


func isOverlayEnabled() -> bool:
	return overlay_enabled


func activateGameOverlayToStore(app_id: int, _flag: int) -> void:
	calls.append("overlay:%d" % app_id)


func setRichPresence(key: String, value: String) -> bool:
	rich_presence[key] = value
	return true


func clearRichPresence() -> void:
	rich_presence.clear()
