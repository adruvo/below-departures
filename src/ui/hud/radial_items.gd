class_name RadialItems
extends RefCounted
## What the ring menu offers: the open parts and the tools.

const TOOLS: Dictionary[String, String] = {
	"erase": "TOOL_ERASE",
	"copy": "TOOL_COPY",
	"blueprint": "TOOL_BLUEPRINTS",
	"contract": "TOOL_CONTRACTS",
	"works": "TOOL_WORKS",
	"floors": "TOOL_FLOORS",
}


static func list(airport: Airport) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var open: Array = Fields.list(airport.sim.books(), "parts")
	for kind: String in PartCatalog.kinds():
		if open.has(kind):
			var title: String = TranslationServer.translate(PartCatalog.title(kind))
			(
				items
				. append(
					{
						"id": kind,
						"picture": PartCatalog.sign(kind),
						"title": "%s\n%s" % [title, _price(airport, kind)],
					}
				)
			)
	for id: String in TOOLS:
		if id == "floors" and airport.floors < 2:
			continue
		items.append(
			{
				"id": id,
				"picture": Ui.icon(id),
				"title": TranslationServer.translate(TOOLS[id]),
				"line": true
			}
		)
	return items


static func _price(airport: Airport, kind: String) -> String:
	var price: int = PartCatalog.price(airport, kind)
	return Amounts.money(price) if price > 0 else str(TranslationServer.translate("PART_PAID"))
