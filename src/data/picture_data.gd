class_name PictureData
extends RefCounted
## How the game looks on this screen, as plain values. `GameWindow` and `PictureLevels` tell the
## engine.

enum WindowMode { WINDOWED, BORDERLESS_FULLSCREEN, EXCLUSIVE_FULLSCREEN }
## OWN is what the player put together, all others set everything below them.
enum Quality { LOW, MEDIUM, HIGH, OWN }
enum Shadows { NONE, LOW, MEDIUM, HIGH }
enum Smoothing { NONE, FAST, GOOD, BEST }
## What kind of machine the game runs on, as far as it matters for the first picture.
enum Machine { UNKNOWN, SMALL_CARD, BIG_CARD, STEAM_DECK }

const SECTION: String = "video"
## Pictures a second, 0 for as many as there are.
const LIMITS: PackedInt32Array = [30, 40, 60, 90, 120, 144, 0]
## Shares of the pixels of the screen along one side. Above 1 the world is drawn finer than that.
const SCALES: PackedFloat32Array = [0.5, 0.6, 0.67, 0.75, 0.85, 1.0, 1.25, 1.5]
## Whichever screen the window opens on.
const ANY_MONITOR: int = -1
## Smooth on a screen of 60 or of 90 pictures, and an hour more of battery.
const DECK_LIMIT: int = 40

var window_mode: WindowMode = WindowMode.WINDOWED
var monitor: int = ANY_MONITOR
var vsync: bool = true
var frame_limit: int = 0
var scale: float = 1.0
var shadows: Shadows = Shadows.HIGH
var smoothing: Smoothing = Smoothing.BEST
## Soft dark in the corners, the glow of lamps, and all of the dust.
var fine_light: bool = true


## The first picture on this machine. A window stays one, where a script or a developer looks on.
func suit(machine: Machine, is_at_home: bool) -> void:
	match machine:
		Machine.STEAM_DECK:
			set_quality(Quality.LOW)
			scale = 1.0
			frame_limit = DECK_LIMIT
		Machine.BIG_CARD:
			set_quality(Quality.HIGH)
		Machine.SMALL_CARD, Machine.UNKNOWN:
			set_quality(Quality.LOW)
	window_mode = WindowMode.BORDERLESS_FULLSCREEN if is_at_home else WindowMode.WINDOWED


func set_quality(quality: Quality) -> void:
	match quality:
		Quality.LOW:
			_put(0.75, Shadows.LOW, Smoothing.FAST, false)
		Quality.MEDIUM:
			_put(1.0, Shadows.MEDIUM, Smoothing.GOOD, true)
		Quality.HIGH:
			_put(1.0, Shadows.HIGH, Smoothing.BEST, true)


## The level that has just these details.
func quality() -> Quality:
	var other: PictureData = PictureData.new()
	for level: Quality in [Quality.LOW, Quality.MEDIUM, Quality.HIGH]:
		other.set_quality(level)
		if looks_like(other):
			return level
	return Quality.OWN


## The world is drawn in the same way, whatever window it is in.
func looks_like(other: PictureData) -> bool:
	return (
		is_equal_approx(scale, other.scale)
		and shadows == other.shadows
		and smoothing == other.smoothing
		and fine_light == other.fine_light
	)


func read_config(config: ConfigFile) -> void:
	window_mode = _choice(config, "window_mode", window_mode, WindowMode.size()) as WindowMode
	monitor = maxi(_whole(config, "monitor", monitor), ANY_MONITOR)
	vsync = _flag(config, "vsync", vsync)
	var limit: int = _whole(config, "frame_limit", frame_limit)
	frame_limit = limit if LIMITS.has(limit) else frame_limit
	if config.has_section_key(SECTION, "quality") and not config.has_section_key(SECTION, "scale"):
		# Before there were details there was one level for all of them.
		set_quality(_choice(config, "quality", Quality.HIGH, Quality.OWN) as Quality)
		return
	var stored: Variant = config.get_value(SECTION, "scale", scale)
	if stored is float or stored is int:
		var share: float = stored
		if is_finite(share):
			scale = clampf(share, SCALES[0], SCALES[-1])
	shadows = _choice(config, "shadows", shadows, Shadows.size()) as Shadows
	smoothing = _choice(config, "smoothing", smoothing, Smoothing.size()) as Smoothing
	fine_light = _flag(config, "fine_light", fine_light)


func write_config(config: ConfigFile) -> void:
	config.set_value(SECTION, "window_mode", int(window_mode))
	config.set_value(SECTION, "monitor", monitor)
	config.set_value(SECTION, "vsync", vsync)
	config.set_value(SECTION, "frame_limit", frame_limit)
	config.set_value(SECTION, "scale", scale)
	config.set_value(SECTION, "shadows", int(shadows))
	config.set_value(SECTION, "smoothing", int(smoothing))
	config.set_value(SECTION, "fine_light", fine_light)


func _put(share: float, shadow: Shadows, smooth: Smoothing, is_fine: bool) -> void:
	scale = share
	shadows = shadow
	smoothing = smooth
	fine_light = is_fine


static func _choice(config: ConfigFile, key: String, fallback: int, count: int) -> int:
	return clampi(_whole(config, key, fallback), 0, count - 1)


static func _whole(config: ConfigFile, key: String, fallback: int) -> int:
	var value: Variant = config.get_value(SECTION, key, fallback)
	if value is int:
		var number: int = value
		return number
	return fallback


static func _flag(config: ConfigFile, key: String, fallback: bool) -> bool:
	var value: Variant = config.get_value(SECTION, key, fallback)
	if value is bool:
		var flag: bool = value
		return flag
	return fallback
