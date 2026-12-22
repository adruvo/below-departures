class_name PartCatalog
extends RefCounted
## The parts a player builds, in the order of the build bar, with how each one is laid.

enum Lay { DRAG, RING, CLICK }

const LAY: Dictionary[String, Lay] = {
	"belt": Lay.DRAG,
	"fast_belt": Lay.DRAG,
	"express_belt": Lay.DRAG,
	"crossing": Lay.CLICK,
	"splitter": Lay.CLICK,
	"reader": Lay.CLICK,
	"diverter": Lay.CLICK,
	"scanner": Lay.CLICK,
	"second_look": Lay.CLICK,
	"store": Lay.CLICK,
	"sorter_track": Lay.RING,
	"sorter_exit": Lay.CLICK,
	"lost_found": Lay.CLICK,
	"lift": Lay.CLICK,
	"spiral": Lay.CLICK,
}
const JOINS_FLOORS: PackedStringArray = ["lift", "spiral"]
const THUMBNAILS: String = "res://assets/textures/parts"

static var _costs: Dictionary = {}


static func kinds() -> PackedStringArray:
	return PackedStringArray(LAY.keys())


## Number of the kind in the simulation.
static func index_of(kind: String) -> int:
	return SimWorld.part_kinds().find(kind)


static func title(kind: String) -> String:
	return "PART_" + kind.to_upper()


static func explanation(kind: String) -> String:
	return "PART_%s_TEXT" % kind.to_upper()


static func thumbnail(kind: String) -> Texture2D:
	var picture: Texture2D = load(THUMBNAILS.path_join(kind + ".png"))
	return picture


static func cost(kind: String) -> int:
	if _costs.is_empty():
		_costs = ContentFiles.parsed("parts.json")
	return Fields.whole(Fields.group(_costs, kind), "cost")
