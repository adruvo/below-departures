extends Node
## Plays sounds through pooled players on the SFX and UI buses, and has the band.
## Buttons get hover and click sounds automatically. No game rules here.

const SFX_PLAYERS: int = 16
const UI_PLAYERS: int = 4
const FOLDER: String = "res://assets/audio"
const HUSH_SECONDS: float = 0.12
## Files in FOLDER, all written by art/audio/effects.py.
const SOUNDS: Array[StringName] = [
	&"ui_hover",
	&"ui_click",
	&"ui_confirm",
	&"ui_back",
	&"ui_error",
	&"hint",
	&"flap",
	&"announce",
	&"place",
	&"place_machine",
	&"erase",
	&"rule",
	&"stamp",
	&"money",
	&"read",
	&"push",
	&"scan",
	&"alarm",
	&"load",
	&"mishap",
	&"lift",
	&"lost",
	&"gate_open",
	&"gate_close",
	&"last_call",
	&"day_start",
	&"day_end",
	&"goal",
	&"jet",
	&"tower_in",
	&"tower_out",
	&"cart_go",
	&"cart_stop",
	&"goods_lift",
	&"gate_called",
	&"cash_big",
	&"skip",
	&"spark",
]

## The band, see MusicBox.
var music: MusicBox = MusicBox.new()

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _ui_quiet_until_msec: int = 0
## The frame in which each sound began last.
var _begun: Dictionary[StringName, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(&"Music")
	_ensure_bus(&"SFX")
	_ensure_bus(&"UI")
	for index: int in SFX_PLAYERS:
		_sfx_players.append(_make_player(&"SFX"))
	for index: int in UI_PLAYERS:
		_ui_players.append(_make_player(&"UI"))
	add_child(music)
	for sound: StringName in SOUNDS:
		register(sound, stream(sound))
	get_tree().node_added.connect(_on_node_added)


## A sound file by its name, for players that loop.
func stream(sound: StringName) -> AudioStream:
	var found: AudioStream = load(path_of(sound))
	return found


static func path_of(sound: StringName) -> String:
	return "%s/%s.ogg" % [FOLDER, sound]


func register(sound: StringName, stream: AudioStream) -> void:
	_streams[sound] = stream


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func play_sfx(sound: StringName, pitch_variation: float = 0.0, volume_db: float = 0.0) -> void:
	_next_sfx = _play(_sfx_players, _next_sfx, sound, pitch_variation, volume_db)


func play_ui(sound: StringName) -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	_next_ui = _play(_ui_players, _next_ui, sound, 0.0, 0.0)


## Ends every sound, and waits until the mixer has let go of it. What still plays when the engine
## goes down is never freed.
func hush() -> void:
	music.stop()
	for player: Node in get_tree().root.find_children("*", "", true, false):
		if player is AudioStreamPlayer or player is AudioStreamPlayer3D:
			player.call(&"stop")
	await get_tree().create_timer(HUSH_SECONDS, true, false, true).timeout


## Silences UI sounds briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func _play(
	players: Array[AudioStreamPlayer],
	next: int,
	sound: StringName,
	pitch_variation: float,
	volume_db: float
) -> int:
	if not _streams.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return next
	# At the end of a bad day hundreds of bags are lost at once. The same sound twice in one moment
	# is only louder, and it would push everything else off the players.
	var frame: int = Engine.get_process_frames()
	if _begun.get(sound, -1) == frame:
		return next
	_begun[sound] = frame
	var player: AudioStreamPlayer = players[next]
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = volume_db
	player.play()
	return (next + 1) % players.size()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node
		button.focus_entered.connect(play_ui.bind(&"ui_hover"))
		button.mouse_entered.connect(play_ui.bind(&"ui_hover"))
		button.pressed.connect(play_ui.bind(&"ui_click"))
