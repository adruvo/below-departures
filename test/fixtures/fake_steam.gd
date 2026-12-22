# gdlint: disable=function-name
class_name FakeSteam
extends RefCounted
## Stand-in for the GodotSteam 4.24 singleton: the same method names, argument order and return
## shapes as the real extension, as far as SteamBackend uses it. tools\\steam_check.cmd checks
## the same calls against a real Steam client.

signal leaderboard_find_result(leaderboard_handle: int, found: int)
signal leaderboard_score_uploaded(success: bool, this_handle: int, this_score: Dictionary)
signal leaderboard_scores_downloaded(
	message: String, leaderboard_handle: int, leaderboard_entries: Array
)

const ME: int = 7

var init_status: int = 0
var init_app_ids: Array[int] = []
var callbacks_run: int = 0
var calls: PackedStringArray = PackedStringArray()
var achievements: Dictionary[String, bool] = {}
var overlay_enabled: bool = false
var rich_presence: Dictionary[String, String] = {}
## Names of leaderboards; the place in the list plus one is the handle.
var boards: PackedStringArray = PackedStringArray()
## Scores on all of them: steam id and points.
var points: Dictionary[int, int] = {}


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


func getSteamID() -> int:
	return ME


func getFriendPersonaName(steam_id: int) -> String:
	return "player %d" % steam_id


func getLeaderboardName(this_leaderboard: int = 0) -> String:
	return boards[this_leaderboard - 1]


func findOrCreateLeaderboard(leaderboard_name: String, sort_method: int, display: int) -> void:
	calls.append("find:%s:%d:%d" % [leaderboard_name, sort_method, display])
	if not boards.has(leaderboard_name):
		boards.append(leaderboard_name)
	leaderboard_find_result.emit(boards.find(leaderboard_name) + 1, 1)


func uploadLeaderboardScore(
	score: int, keep_best: bool = true, _details: PackedInt32Array = [], this_leaderboard: int = 0
) -> void:
	var before: int = points.get(ME, 0)
	points[ME] = maxi(score, before) if keep_best else score
	leaderboard_score_uploaded.emit(true, this_leaderboard, {})


func downloadLeaderboardEntries(
	start: int, end: int, type: int = 0, this_leaderboard: int = 0
) -> void:
	calls.append("download:%d:%d:%d" % [start, end, type])
	var ids: Array = points.keys()
	ids.sort_custom(func(one: int, other: int) -> bool: return points[one] > points[other])
	var entries: Array = []
	for index: int in ids.size():
		var id: int = ids[index]
		var is_wanted: bool = id == ME if type == 1 else index + 1 >= start and index < end
		if is_wanted:
			entries.append({"score": points[id], "steam_id": id, "global_rank": index + 1})
	leaderboard_scores_downloaded.emit("", this_leaderboard, entries)
