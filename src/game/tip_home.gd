class_name TipHome
## The airport where a tip belongs: the first one that needs what it says. Whoever comes to a later
## airport has long found it out, so nothing is explained there again.

const HOMES: Dictionary[String, String] = {
	"night": "puddleton",
	"drag": "puddleton",
	"speed": "puddleton",
	"jam": "puddleton",
	"leftovers": "puddleton",
	"trouble_fog": "puddleton",
	"trouble_team": "puddleton",
	"security": "alpine_halt",
	"gate_rule": "alpine_halt",
	"trouble_motor": "alpine_halt",
	"bag_skis": "alpine_halt",
	"bag_pet_crate": "alpine_halt",
	"missed": "costa_mirage",
	"trouble_strike": "costa_mirage",
	"bag_pram": "costa_mirage",
	"floors": "old_harbour",
	"trouble_gate_change": "old_harbour",
	"bag_instrument": "old_harbour",
	"bag_pouch": "old_harbour",
	"bag_wet_box": "old_harbour",
}
const FIRST_WORDS: String = "first_"


## True while the player is at the home of the tip or on the way there.
static func is_open(tip: String, airport: String) -> bool:
	if tip.begins_with(FIRST_WORDS):
		return tip == FIRST_WORDS + airport
	if not HOMES.has(tip):
		return false
	return GameConfig.AIRPORTS.find(airport) <= GameConfig.AIRPORTS.find(HOMES[tip])
