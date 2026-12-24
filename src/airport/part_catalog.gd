class_name PartCatalog
extends RefCounted
## The parts a player builds, in the order of the build bar, with how each one is laid.

enum Lay { DRAG, RING, CART, CLICK }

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
	"big_scanner": Lay.CLICK,
	"store": Lay.CLICK,
	"tower": Lay.CLICK,
	"sorter_track": Lay.RING,
	"sorter_exit": Lay.CLICK,
	"cart_start": Lay.CART,
	"lost_found": Lay.CLICK,
	"lift": Lay.CLICK,
	"spiral": Lay.CLICK,
	"goods_lift": Lay.CLICK,
}
const WITH_RULE: PackedStringArray = ["diverter", "sorter_exit"]
## They work on one side of the belt and can work on the other.
const WITH_FLIP: PackedStringArray = ["diverter", "sorter_exit"]
const BELTS: PackedStringArray = ["belt", "fast_belt", "express_belt"]
const JOINS_FLOORS: PackedStringArray = ["lift", "spiral", "goods_lift"]
## A cart is one thing to buy and two stations on the floor.
const STATIONS: PackedStringArray = ["cart_start", "cart_end"]
const THUMBNAILS: String = "res://assets/textures/parts"
const SIGNS: String = "res://assets/icons/parts"

static var _costs: Dictionary = {}
## Kept: a control that draws a picture itself does not hold it.
static var _thumbnails: Dictionary[String, Texture2D] = {}


static func kinds() -> PackedStringArray:
	return PackedStringArray(LAY.keys())


## Number of the kind in the simulation.
static func index_of(kind: String) -> int:
	return SimWorld.part_kinds().find(kind)


## The kind in the build bar that a part on the floor belongs to, "" for what is not for sale.
static func sold_as(kind: String) -> String:
	if STATIONS.has(kind):
		return STATIONS[0]
	return kind if LAY.has(kind) else ""


static func title(kind: String) -> String:
	return "PART_" + kind.to_upper()


static func explanation(kind: String) -> String:
	return "PART_%s_TEXT" % kind.to_upper()


## A drawn sign of what the part does, clear at the size of a button.
static func sign(kind: String) -> Texture2D:
	var texture: Texture2D = load(SIGNS.path_join(kind + ".svg"))
	return texture


static func thumbnail(kind: String) -> Texture2D:
	if not _thumbnails.has(kind):
		_thumbnails[kind] = load(THUMBNAILS.path_join(kind + ".png"))
	return _thumbnails[kind]


## What the next one costs in this airport. The first one that came as a building work is paid.
static func price(airport: Airport, kind: String) -> int:
	var sum: int = 0
	for one: String in _pieces(kind):
		sum += airport.sim.price_of(index_of(one))
	return sum


## Both ends of a cart are one tool.
static func _pieces(kind: String) -> PackedStringArray:
	return STATIONS if STATIONS.has(kind) else PackedStringArray([kind])


## The machines of one kind that would bring the most when they are sold: name, count and money.
## Empty when there are only belts.
static func dearest(airport: Airport) -> Dictionary:
	var best: Dictionary = {}
	var most: int = 0
	for kind: String in kinds():
		var count: int = airport.sim.parts_of(index_of(kind)).size()
		var money: int = count * cost(kind)
		if LAY[kind] != Lay.DRAG and price(airport, kind) > 0 and money > most:
			most = money
			var name: String = TranslationServer.translate(title(kind))
			best = {"name": name, "count": count, "money": Amounts.money(money)}
	return best


static func cost(kind: String) -> int:
	if _costs.is_empty():
		_costs = ContentFiles.parsed("parts.json")
	var sum: int = 0
	for one: String in _pieces(kind):
		sum += Fields.whole(Fields.group(_costs, one), "cost")
	return sum
