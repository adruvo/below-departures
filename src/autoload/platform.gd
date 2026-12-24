extends Node
## Owns the platform backend for the whole run, and knows whether the run before ended well. Game
## code uses Platform.backend only.

const NULL_STORAGE_PATH: String = "user://platform_local.json"

var backend: PlatformBackend


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("Build: %s, rules %s" % [Build.text(), SimWorld.version()])
	LastRun.begin()
	backend = PlatformFactory.create(GameConfig.STEAM_APP_ID, NULL_STORAGE_PATH)
	print("Platform: %s" % backend.backend_name())


func _process(_delta: float) -> void:
	backend.tick()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and backend != null:
		backend.shutdown()


## Also covers get_tree().quit(), which sends no close request. shutdown() may run twice.
func _exit_tree() -> void:
	LastRun.end()
	if backend != null:
		backend.shutdown()
