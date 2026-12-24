extends Node
## Plays the days of kept nights and says which achievements they earn: none may be out of reach.
## The nights come from `cargo run -p prover --example career` with KEEP set to a folder.
## Run: godot --headless --path . -- --feats=E:/scratch/saves

const SEED: int = 7
const STEPS_AT_ONCE: int = 20
const SUFFIX: String = ".json"

## The folder with <airport>_<day>.json, from --feats=FOLDER.
var argument: String = ""

var _seen: Dictionary[String, String] = {}
var _fastest: int = 0


func _ready() -> void:
	Session.play_career()
	for file: String in DirAccess.get_files_at(argument):
		if file.ends_with(SUFFIX):
			_play(file.trim_suffix(SUFFIX), argument.path_join(file))
	for achievement: String in Achievement.all():
		print("%s: %s" % [achievement, _seen.get(achievement, "NEVER")])
	get_tree().quit()


func _play(night: String, path: String) -> void:
	var id: String = night.left(night.rfind("_"))
	if not GameConfig.AIRPORTS.has(id):
		return
	var airport: Airport = Airport.open(id, SEED, FileAccess.get_file_as_string(path))
	if airport == null or airport.is_day():
		return
	var feats: Feats = Feats.new()
	feats.earned.connect(_on_earned.bind(night))
	feats.set_up(airport)
	airport.happened.connect(_on_event)
	_fastest = 0
	if not airport.order({"do": "open_day"}).is_empty():
		return
	while airport.is_day():
		airport.run(STEPS_AT_ONCE)
	Career.keep(airport)
	print("%s: fastest bag %.1f s" % [night, _fastest / float(Airport.TICKS_PER_SECOND)])


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "delivered":
		var ticks: int = Fields.whole(event, "ticks")
		_fastest = ticks if _fastest == 0 else mini(_fastest, ticks)


func _on_earned(achievement: String, night: String) -> void:
	if not _seen.has(achievement):
		_seen[achievement] = night
