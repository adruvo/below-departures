# gdlint: disable=function-name
class_name FakeSteam
extends RefCounted
## Stand-in for the GodotSteam 4.24 singleton: the same method names, argument order and return
## shapes as the real extension, as far as SteamBackend uses it. tools\\steam_check.cmd checks
## the same calls against a real Steam client.

signal leaderboard_find_result(leaderboard_handle: int, found: int)
signal leaderboard_score_uploaded(success: int, this_handle: int, this_score: Dictionary)
signal leaderboard_ugc_set(leaderboard_handle: int, result: int)
signal file_share_result(result: int, handle: int, name: String)
signal download_ugc_result(result: int, download_data: Dictionary)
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
## Files of the player by name, files everybody can load by handle, and the ones on the lines of the
## boards by steam id.
var files: Dictionary[String, PackedByteArray] = {}
var shared: Dictionary[int, PackedByteArray] = {}
var attached: Dictionary[int, int] = {}
## False when the cloud of the player is full or switched off.
var has_cloud: bool = true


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
	var is_new: bool = points[ME] != before
	leaderboard_score_uploaded.emit(1, this_leaderboard, {"score_changed": int(is_new)})


func fileWrite(file: String, data: PackedByteArray, size: int = 0) -> bool:
	if has_cloud:
		files[file] = data.slice(0, size)
	return has_cloud


func fileShare(file: String) -> void:
	var handle: int = 900 + shared.size()
	shared[handle] = files[file]
	file_share_result.emit(1, handle, file)


func attachLeaderboardUGC(ugc_handle: int, this_leaderboard: int = 0) -> void:
	attached[ME] = ugc_handle
	leaderboard_ugc_set.emit(this_leaderboard, 1)


func ugcDownload(content: int, _priority: int) -> void:
	var result: int = 1 if shared.has(content) else 2
	var size: int = shared[content].size() if result == 1 else 0
	download_ugc_result.emit(result, {"handle": content, "size": size})


func ugcRead(content: int, data_size: int, offset: int, _action: int) -> PackedByteArray:
	return shared[content].slice(offset, offset + data_size)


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
			var file: int = attached.get(id, -1)
			var entry: Dictionary = {"score": points[id], "steam_id": id, "ugc_handle": file}
			entry["global_rank"] = index + 1
			entries.append(entry)
	leaderboard_scores_downloaded.emit("", this_leaderboard, entries)
