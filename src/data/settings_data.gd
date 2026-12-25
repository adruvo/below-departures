class_name SettingsData
extends RefCounted
## Player settings as plain values, stored in a ConfigFile. No engine side effects here:
## the Settings autoload applies them.

enum WindowMode { WINDOWED, BORDERLESS_FULLSCREEN, EXCLUSIVE_FULLSCREEN }
enum Quality { LOW, MEDIUM, HIGH }
## How the machine sounds: in tune with the music, or only wood and rubber.
enum MachineSound { TONES, WORKSHOP }

const SECTION_AUDIO: String = "audio"
const SECTION_VIDEO: String = "video"
const SECTION_GAME: String = "game"
const SECTION_INPUT: String = "input"
const UI_SCALE_MIN: float = 0.8
const UI_SCALE_MAX: float = 1.5
## The smallest text of the interface, and how many pixels of the screen it needs at least.
const SMALLEST_TEXT: float = 18.0
const LEAST_PIXELS: float = 12.0
const CANVAS: Vector2 = Vector2(1920.0, 1080.0)

var master_volume: float = 1.0
var music_volume: float = 0.8
var machine_volume: float = 1.0
## Trouble, gongs and planes.
var signal_volume: float = 1.0
var interface_volume: float = 1.0
## The voice in the hall. At 0 its caption stays.
var announcement_volume: float = 0.8
## Both ears hear the same.
var mono: bool = false
## Loud things are made softer and soft ones louder.
var quiet_nights: bool = false
var machine_sound: MachineSound = MachineSound.TONES
## Sounds that matter are also written on the screen.
var captions: bool = false
var window_mode: WindowMode = WindowMode.WINDOWED
var vsync: bool = true
var quality: Quality = Quality.HIGH
var ui_scale: float = 1.0
## Empty means follow the system language.
var language: String = ""
var reduced_motion: bool = false
var color_safe_palette: bool = false
## One click starts a belt and another one ends it, instead of holding the button.
var click_to_drag: bool = false
## Every part has a key of its own, instead of one for each group.
var part_keys: bool = false
## The clock stands still while the rule of a part is being changed. In the first days it does so
## anyway.
var rule_pause: bool = false
## The list of departures as the player left it: only its head, or with everything it knows.
var board_folded: bool = false
var board_wide: bool = false
## Action name to Array[InputEvent]. Only actions the player changed are stored.
var input_bindings: Dictionary[String, Array] = {}


func reset() -> void:
	var fresh: SettingsData = SettingsData.new()
	master_volume = fresh.master_volume
	music_volume = fresh.music_volume
	machine_volume = fresh.machine_volume
	signal_volume = fresh.signal_volume
	interface_volume = fresh.interface_volume
	announcement_volume = fresh.announcement_volume
	mono = fresh.mono
	quiet_nights = fresh.quiet_nights
	machine_sound = fresh.machine_sound
	captions = fresh.captions
	window_mode = fresh.window_mode
	vsync = fresh.vsync
	quality = fresh.quality
	ui_scale = fresh.ui_scale
	language = fresh.language
	reduced_motion = fresh.reduced_motion
	color_safe_palette = fresh.color_safe_palette
	click_to_drag = fresh.click_to_drag
	part_keys = fresh.part_keys
	rule_pause = fresh.rule_pause
	board_folded = fresh.board_folded
	board_wide = fresh.board_wide
	input_bindings = {}


## Loads from a file. Missing file or missing keys keep defaults; bad values are clamped.
func load_from(file_path: String) -> Error:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(file_path)
	if error != OK:
		return error
	read_config(config)
	return OK


func save_to(file_path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	return to_config().save(file_path)


func read_config(config: ConfigFile) -> void:
	master_volume = _unit(config.get_value(SECTION_AUDIO, "master", master_volume), master_volume)
	music_volume = _unit(config.get_value(SECTION_AUDIO, "music", music_volume), music_volume)
	# Before there were three of them there was one volume for everything but the music.
	var effects: float = _unit(config.get_value(SECTION_AUDIO, "sfx", 1.0), 1.0)
	machine_volume = _unit(config.get_value(SECTION_AUDIO, "machine", effects), effects)
	signal_volume = _unit(config.get_value(SECTION_AUDIO, "signals", effects), effects)
	interface_volume = _unit(config.get_value(SECTION_AUDIO, "interface", effects), effects)
	var voice: Variant = config.get_value(SECTION_AUDIO, "announcements", announcement_volume)
	announcement_volume = _unit(voice, announcement_volume)
	mono = _bool(config.get_value(SECTION_AUDIO, "mono", false), false)
	quiet_nights = _bool(config.get_value(SECTION_AUDIO, "quiet_nights", false), false)
	var design: int = _int(config.get_value(SECTION_AUDIO, "machine_sound", 0), 0)
	machine_sound = clampi(design, 0, MachineSound.size() - 1) as MachineSound
	captions = _bool(config.get_value(SECTION_AUDIO, "captions", false), false)
	var mode: int = _int(config.get_value(SECTION_VIDEO, "window_mode", window_mode), 0)
	window_mode = clampi(mode, 0, WindowMode.size() - 1) as WindowMode
	vsync = _bool(config.get_value(SECTION_VIDEO, "vsync", vsync), vsync)
	var level: int = _int(config.get_value(SECTION_VIDEO, "quality", quality), quality)
	quality = clampi(level, 0, Quality.size() - 1) as Quality
	var scale: float = _float(config.get_value(SECTION_VIDEO, "ui_scale", ui_scale), ui_scale)
	ui_scale = clampf(scale, UI_SCALE_MIN, UI_SCALE_MAX)
	var stored_language: Variant = config.get_value(SECTION_GAME, "language", language)
	language = str(stored_language) if stored_language is String else ""
	reduced_motion = _bool(config.get_value(SECTION_GAME, "reduced_motion", false), false)
	color_safe_palette = _bool(config.get_value(SECTION_GAME, "color_safe_palette", false), false)
	click_to_drag = _bool(config.get_value(SECTION_GAME, "click_to_drag", false), false)
	part_keys = _bool(config.get_value(SECTION_GAME, "part_keys", false), false)
	rule_pause = _bool(config.get_value(SECTION_GAME, "rule_pause", false), false)
	board_folded = _bool(config.get_value(SECTION_GAME, "board_folded", false), false)
	board_wide = _bool(config.get_value(SECTION_GAME, "board_wide", false), false)
	input_bindings = {}
	if config.has_section(SECTION_INPUT):
		for action: String in config.get_section_keys(SECTION_INPUT):
			var events: Array = _events(config.get_value(SECTION_INPUT, action, []))
			if not events.is_empty():
				input_bindings[action] = events


func to_config() -> ConfigFile:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION_AUDIO, "master", master_volume)
	config.set_value(SECTION_AUDIO, "music", music_volume)
	config.set_value(SECTION_AUDIO, "machine", machine_volume)
	config.set_value(SECTION_AUDIO, "signals", signal_volume)
	config.set_value(SECTION_AUDIO, "interface", interface_volume)
	config.set_value(SECTION_AUDIO, "announcements", announcement_volume)
	config.set_value(SECTION_AUDIO, "mono", mono)
	config.set_value(SECTION_AUDIO, "quiet_nights", quiet_nights)
	config.set_value(SECTION_AUDIO, "machine_sound", int(machine_sound))
	config.set_value(SECTION_AUDIO, "captions", captions)
	config.set_value(SECTION_VIDEO, "window_mode", int(window_mode))
	config.set_value(SECTION_VIDEO, "vsync", vsync)
	config.set_value(SECTION_VIDEO, "quality", int(quality))
	config.set_value(SECTION_VIDEO, "ui_scale", ui_scale)
	config.set_value(SECTION_GAME, "language", language)
	config.set_value(SECTION_GAME, "reduced_motion", reduced_motion)
	config.set_value(SECTION_GAME, "color_safe_palette", color_safe_palette)
	config.set_value(SECTION_GAME, "click_to_drag", click_to_drag)
	config.set_value(SECTION_GAME, "part_keys", part_keys)
	config.set_value(SECTION_GAME, "rule_pause", rule_pause)
	config.set_value(SECTION_GAME, "board_folded", board_folded)
	config.set_value(SECTION_GAME, "board_wide", board_wide)
	for action: String in input_bindings:
		config.set_value(SECTION_INPUT, action, input_bindings[action])
	return config


func set_binding(action: String, events: Array[InputEvent]) -> void:
	var stored: Array = []
	for event: InputEvent in events:
		stored.append(event)
	input_bindings[action] = stored


func clear_bindings() -> void:
	input_bindings = {}


## Language to use: the stored one when supported, else the system one, else the first.
func resolve_language(system_locale: String, supported: PackedStringArray) -> String:
	if supported.has(language):
		return language
	var short: String = system_locale.substr(0, 2).to_lower()
	if supported.has(short):
		return short
	return supported[0] if not supported.is_empty() else "en"


static func _events(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			if item is InputEvent:
				result.append(item)
	return result


static func _unit(value: Variant, fallback: float) -> float:
	return clampf(_float(value, fallback), 0.0, 1.0)


static func _float(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		var number: float = value
		return number if is_finite(number) else fallback
	return fallback


static func _int(value: Variant, fallback: int) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return fallback


static func _bool(value: Variant, fallback: bool) -> bool:
	if value is bool:
		var flag: bool = value
		return flag
	return fallback


## The wanted scale, or the smallest one at which a window of this size still shows every text.
static func legible_scale(wanted: float, window: Vector2) -> float:
	var stretch: float = minf(window.x / CANVAS.x, window.y / CANVAS.y)
	# In windows below 1280x720 a page has more to say than fits, larger letters do not help.
	return maxf(wanted, minf(LEAST_PIXELS / SMALLEST_TEXT / stretch, 1.0))
