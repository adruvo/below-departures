class_name GameConfig
extends RefCounted
## Ids that belong to this game and to the shops it is sold in.

## 480 is Valve's public test app (Spacewar) until the game has its own id.
const STEAM_APP_ID: int = 480

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]

## Airports in the order a career visits them.
const AIRPORTS: PackedStringArray = [
	"puddleton",
	"alpine_halt",
	"costa_mirage",
	"old_harbour",
	"fogmoor",
	"dune_gate",
	"aurora_north",
	"meridian",
]
