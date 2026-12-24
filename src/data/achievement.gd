class_name Achievement
## Achievement api names exactly as created in Steamworks. Their words are in
## store/achievements.csv.

const FIRST_DAY: String = "ACH_FIRST_DAY"
const CLEAN_DAY: String = "ACH_CLEAN_DAY"
const FOUND_IT: String = "ACH_FOUND_IT"
const HOMECOMING: String = "ACH_HOMECOMING"
const STAR: String = "ACH_STAR"
const GOLD_ON_TIME: String = "ACH_GOLD_ON_TIME"
const GOLD_COMPACT: String = "ACH_GOLD_COMPACT"
const GOLD_ENERGY: String = "ACH_GOLD_ENERGY"
const SILVER_SET: String = "ACH_SILVER_SET"
const EIGHT_GOLD: String = "ACH_EIGHT_GOLD"
const TROUBLE: String = "ACH_TROUBLE"
const GATE_CHANGE: String = "ACH_GATE_CHANGE"
const STRIKE: String = "ACH_STRIKE"
const GOOSE: String = "ACH_GOOSE"
const CELLO: String = "ACH_CELLO"
const POUCH: String = "ACH_POUCH"
const EXPRESS: String = "ACH_EXPRESS"
const THOUSAND: String = "ACH_THOUSAND"
const TEN_THOUSAND: String = "ACH_TEN_THOUSAND"
const CARRIED: String = "ACH_CARRIED"
const TOWER: String = "ACH_TOWER"
const CART: String = "ACH_CART"
const LOOP: String = "ACH_LOOP"
const FUSE: String = "ACH_FUSE"
const BEAUTY: String = "ACH_BEAUTY"
const DAILY: String = "ACH_DAILY"
const VISIT: String = "ACH_VISIT"

## For reaching the goal of an airport.
const AIRPORTS: Dictionary[String, String] = {
	"puddleton": "ACH_PUDDLETON",
	"alpine_halt": "ACH_SECURITY",
	"costa_mirage": "ACH_HIGH_SEASON",
	"old_harbour": "ACH_TWO_FLOORS",
	"fogmoor": "ACH_FOG",
	"dune_gate": "ACH_CONNECTIONS",
	"aurora_north": "ACH_COLD",
	"meridian": "ACH_MERIDIAN",
}


## Every name there is.
static func all() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray(AIRPORTS.values())
	names.append_array(
		[
			FIRST_DAY,
			CLEAN_DAY,
			FOUND_IT,
			HOMECOMING,
			STAR,
			GOLD_ON_TIME,
			GOLD_COMPACT,
			GOLD_ENERGY,
			SILVER_SET,
			EIGHT_GOLD,
			TROUBLE,
			GATE_CHANGE,
			STRIKE,
			GOOSE,
			CELLO,
			POUCH,
			EXPRESS,
			THOUSAND,
			TEN_THOUSAND,
			CARRIED,
			TOWER,
			CART,
			LOOP,
			FUSE,
			BEAUTY,
			DAILY,
			VISIT
		]
	)
	return names
