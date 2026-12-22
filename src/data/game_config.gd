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

## Achievement api names exactly as created in Steamworks.
const ACHIEVEMENT_FIRST_DAY: String = "ACH_FIRST_DAY"
const ACHIEVEMENT_CLEAN_DAY: String = "ACH_CLEAN_DAY"
## For reaching the goal of an airport.
const ACHIEVEMENT_AIRPORTS: Dictionary[String, String] = {
	"puddleton": "ACH_PUDDLETON",
	"alpine_halt": "ACH_SECURITY",
	"costa_mirage": "ACH_HIGH_SEASON",
	"old_harbour": "ACH_TWO_FLOORS",
	"fogmoor": "ACH_FOG",
	"dune_gate": "ACH_CONNECTIONS",
	"aurora_north": "ACH_COLD",
	"meridian": "ACH_MERIDIAN",
}
