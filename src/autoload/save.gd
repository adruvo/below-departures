extends Node
## Holds the profile of the player for the whole run and hands everything that is to be kept to the
## `Scribe`, who writes it beside the game. What the files are is in SaveStore and WorldFiles.

const DEFAULT_PATH: String = "user://save.json"

var data: Dictionary = SaveMigrations.defaults()
var store: SaveStore = SaveStore.new(DEFAULT_PATH)

var _scribe: Scribe = Scribe.new()


func _ready() -> void:
	load_game()


func _process(_delta: float) -> void:
	if _scribe.is_done():
		set_process(false)
		_tell_problems()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		finish()


## Switches the save file (tests use a throwaway path) and reloads from it.
func use_path(file_path: String) -> void:
	finish()
	store = SaveStore.new(file_path)
	load_game()


func load_game() -> void:
	data = store.load_data()
	_unpack_worlds()
	match store.last_status:
		SaveStore.Status.RECOVERED_FROM_BACKUP, SaveStore.Status.REBUILT:
			Events.toast_requested.emit.call_deferred("TOAST_SAVE_RECOVERED")
		SaveStore.Status.RESET_CORRUPT:
			Events.toast_requested.emit.call_deferred("TOAST_SAVE_RESET")
		SaveStore.Status.RESET_NEWER_VERSION:
			Events.toast_requested.emit.call_deferred("TOAST_SAVE_NEWER")


## Writes the profile.
func save_game() -> void:
	_scribe.write(_on_disk(store.path), SaveStore.text_of(data))
	set_process(true)


## Writes an airport as it is now. Of the morning a second copy is kept.
func keep_world(world: String, sim: SimWorld, is_morning: bool = false) -> void:
	var paths: PackedStringArray = [_on_disk(store.worlds.path_of(world))]
	if is_morning:
		paths.append(_on_disk(store.worlds.morning_of(world)))
	_scribe.write_world(paths, sim)
	set_process(true)


## What is kept of an airport, the newest text first.
func texts_of(world: String) -> PackedStringArray:
	finish()
	return store.worlds.texts(world)


## The day of an airport begins once more. False when nothing is known of its morning.
func back_to_morning(world: String) -> bool:
	finish()
	return store.worlds.back_to_morning(world)


func put_world_aside(world: String) -> void:
	finish()
	store.worlds.put_aside(world)


## Throws the files of a career away.
func clear_worlds(career: int) -> void:
	finish()
	store.worlds.clear(career)


## Waits until everything is on the disk. True when nothing went wrong.
func finish() -> bool:
	_scribe.finish()
	return _tell_problems()


## Puts all that helps to find a mistake into a folder, see `ProblemReport`, and gives its path. ""
## when that failed. `sim` is the airport that is open, also one that has broken down.
func make_report(sim: SimWorld = null) -> String:
	finish()
	return ProblemReport.make(store, "" if sim == null else sim.orders_text())


func _tell_problems() -> bool:
	var problems: PackedStringArray = _scribe.problems()
	for problem: String in problems:
		push_error("Save failed: " + problem)
	if not problems.is_empty():
		Events.toast_requested.emit("TOAST_SAVE_FAILED")
	return problems.is_empty()


## A profile of an older version still has its airports inside. It is only written without them
## when each of them has its file.
func _unpack_worlds() -> void:
	if not data.has("worlds"):
		return
	var worlds: Dictionary = data["worlds"]
	for world: String in worlds:
		_scribe.write(_on_disk(store.worlds.path_of(world)), str(worlds[world]))
	if finish():
		data.erase("worlds")
		save_game()


func _on_disk(path: String) -> String:
	return ProjectSettings.globalize_path(path)
