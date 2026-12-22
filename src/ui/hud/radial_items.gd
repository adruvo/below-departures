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
						"picture": PartCatalog.thumbnail(kind),
						"title": "%s\n%s" % [title, Ui.money(PartCatalog.cost(kind))],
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
