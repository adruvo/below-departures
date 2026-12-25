class_name PlayData
extends RefCounted
## How the camera moves and what the game does on its own when nobody is there.

const SECTION: String = "play"
const SLOWEST: float = 0.5
const FASTEST: float = 2.0

## Of keys and sticks. The mouse always keeps the floor under it.
var camera_speed: float = 1.0
## The mouse at the edge of the picture moves the camera.
var edge_scroll: bool = false
var vibration: bool = true
## The game pauses when its window is left, or when the pad that was used goes away.
var pause_away: bool = true


func read_config(config: ConfigFile) -> void:
	var speed: Variant = config.get_value(SECTION, "camera_speed", 1.0)
	if speed is float or speed is int:
		var share: float = speed
		camera_speed = clampf(share, SLOWEST, FASTEST) if is_finite(share) else 1.0
	edge_scroll = _flag(config, "edge_scroll", edge_scroll)
	vibration = _flag(config, "vibration", vibration)
	pause_away = _flag(config, "pause_away", pause_away)


func write_config(config: ConfigFile) -> void:
	config.set_value(SECTION, "camera_speed", camera_speed)
	config.set_value(SECTION, "edge_scroll", edge_scroll)
	config.set_value(SECTION, "vibration", vibration)
	config.set_value(SECTION, "pause_away", pause_away)


static func _flag(config: ConfigFile, key: String, fallback: bool) -> bool:
	var value: Variant = config.get_value(SECTION, key, fallback)
	if value is bool:
		var flag: bool = value
		return flag
	return fallback
