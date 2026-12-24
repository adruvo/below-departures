class_name PartCatalog
extends RefCounted
## The parts a player builds, in the order of the build bar, with how each one is laid. All of it
## stands in content/parts.json; what has no "bar" there is not for sale.

enum Lay { DRAG, RING, CART, CLICK }

const LAYS: Dictionary[String, Lay] = {
	"drag": Lay.DRAG, "ring": Lay.RING, "cart": Lay.CART, "click": Lay.CLICK
}
## Words for the list "traits" of a part. This one asks which bags it is for.
const RULE: String = "rule"
## It has a left and a right form.
const MIRROR: String = "mirror"
## Belts from the side can have the right of way.
const MERGES: String = "merges"
## It lets bags go some time before their gate opens.
const LEAD: String = "lead"
## Its other end is on the other floor.
const JOINS_FLOORS: String = "joins_floors"
const THUMBNAILS: String = "res://assets/textures/parts"
const SIGNS: String = "res://assets/icons/parts"

static var _parts: Dictionary = {}
static var _kinds: PackedStringArray = []
## Kept: a control that draws a picture itself does not hold it.
static var _thumbnails: Dictionary[String, Texture2D] = {}


## A copy: whoever adds something to the list must not change the build bar.
static func kinds() -> PackedStringArray:
	if _kinds.is_empty():
		for kind: String in _all():
			if not _bar(kind).is_empty():
				_kinds.append(kind)
	return _kinds.duplicate()


## The empty hand clicks as well.
static func lay_of(kind: String) -> Lay:
	return LAYS[_bar(kind).get("lay", "click")]


static func has_trait(kind: String, wanted: String) -> bool:
	var traits: Array = _bar(kind).get("traits", [])
	return traits.has(wanted)


## Number of the kind in the simulation.
static func index_of(kind: String) -> int:
	return SimWorld.part_kinds().find(kind)


## The kind in the build bar that a part on the floor belongs to, "" for what is not for sale.
static func sold_as(kind: String) -> String:
	for sold: String in kinds():
		if _pieces(sold).has(kind):
			return sold
	return ""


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


## The box of a diverter or exit stands on the field next to it: a click there means the machine.
static func box_owner(airport: Airport, box: Vector2i) -> Dictionary:
	for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var part: Dictionary = airport.sim.part_at(box + way)
		if has_trait(str(part.get("kind", "")), RULE):
			return part
	return {}


## What the next one costs in this airport. The first one that came as a building work is paid.
static func price(airport: Airport, kind: String) -> int:
	var sum: int = 0
	for one: String in _pieces(kind):
		sum += airport.sim.price_of(index_of(one))
	return sum


## A cart is one thing to buy and two stations on the floor.
static func _pieces(kind: String) -> PackedStringArray:
	var pieces: PackedStringArray = [kind]
	if _bar(kind).has("other_end"):
		pieces.append(str(_bar(kind)["other_end"]))
	return pieces


static func _all() -> Dictionary:
	if _parts.is_empty():
		_parts = ContentFiles.parsed("parts.json")
	return _parts


## How it stands in the build bar, {} for what is not for sale.
static func _bar(kind: String) -> Dictionary:
	var part: Dictionary = _all().get(kind, {})
	return part.get("bar", {})


## The machines of one kind that would bring the most when they are sold: name, count and money.
## Empty when there are only belts.
static func dearest(airport: Airport) -> Dictionary:
	var best: Dictionary = {}
	var most: int = 0
	for kind: String in kinds():
		var count: int = airport.sim.parts_of(index_of(kind)).size()
		var money: int = count * cost(kind)
		if lay_of(kind) != Lay.DRAG and price(airport, kind) > 0 and money > most:
			most = money
			var name: String = TranslationServer.translate(title(kind))
			best = {"name": name, "count": count, "money": Amounts.money(money)}
	return best


static func cost(kind: String) -> int:
	var sum: int = 0
	for one: String in _pieces(kind):
		sum += Fields.whole(Fields.group(_all(), one), "cost")
	return sum
