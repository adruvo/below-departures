class_name Edition
extends RefCounted
## The full game or the demo: Puddleton complete and the first day of Alpine Halt. The demo is an
## export with the feature "demo", without the files of the other airports. Both write the same
## save, so whoever buys the game goes on where the demo ended.

const DEMO_FEATURE: String = "demo"
const DEMO_AIRPORTS: int = 2

## Tests play the demo without exporting it.
static var is_demo_forced: bool = false


static func is_demo() -> bool:
	return is_demo_forced or OS.has_feature(DEMO_FEATURE)


## The airports that can be played.
static func airports() -> PackedStringArray:
	if is_demo():
		return GameConfig.AIRPORTS.slice(0, DEMO_AIRPORTS)
	return GameConfig.AIRPORTS


## Whether the demo ends here: the first day of its last airport was played.
static func is_over(airport: Airport) -> bool:
	var is_last: bool = is_demo() and airport.id == airports()[-1]
	return is_last and Fields.whole(airport.sim.books(), "day") > 1
