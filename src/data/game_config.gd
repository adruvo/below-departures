class_name GameConfig
extends RefCounted
## Ids that belong to this game and to the shops it is sold in.

## 480 is Valve's public test app (Spacewar) until the game has its own id.
const STEAM_APP_ID: int = 480

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]

## Airports in the order a career visits them.
const AIRPORTS: PackedStringArray = ["puddleton", "alpine_halt"]

## Achievement api names exactly as created in Steamworks.
const ACHIEVEMENT_FIRST_DAY: String = "ACH_FIRST_DAY"
const ACHIEVEMENT_CLEAN_DAY: String = "ACH_CLEAN_DAY"
const ACHIEVEMENT_PUDDLETON: String = "ACH_PUDDLETON"
const ACHIEVEMENT_SECURITY: String = "ACH_SECURITY"
