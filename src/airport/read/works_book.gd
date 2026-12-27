class_name WorksBook
extends RefCounted
## What money can build at an airport besides parts.

var _airport: Airport
var _colors: Array
var _models: Dictionary


func _init(airport: Airport) -> void:
	_airport = airport
	if RoomCatalog.number_of(airport.id) > 0:
		return
	var look: Dictionary = ContentFiles.parsed("looks/%s.json" % airport.id)
	_colors = Fields.list(look, "liveries")
	_models = Fields.group(look, "works") if look.has("works") else {}


## What the money is meant for: `place` is that of a work in the file of the airport, or -1.
func look(till: TillNow, place: int, is_open: bool) -> void:
	till.has_works = is_open and not WorkCatalog.of(_airport).is_empty()
	till.saving = ""
	till.saving_id = ""
	till.saving_cost = 0
	if place >= 0:
		var fields: Dictionary = Fields.list(_airport.map, "works")[place]
		till.saving_id = fields["id"]
		till.saving = TranslationServer.translate(WorkCatalog.title(till.saving_id))
		till.saving_cost = Fields.whole(fields, "cost")


## Everything on offer or built, but of a building that grows in stages only one.
func all() -> Array[WorkNow]:
	var works: Array[WorkNow] = []
	for fields: Dictionary in WorkCatalog.of(_airport):
		if not WorkCatalog.is_livery(fields) and WorkCatalog.is_next_stage(_airport, fields):
			works.append(_work(fields))
	return works


## The colours of the house, the bare ones first.
func liveries() -> Array[WorkNow]:
	var now: int = Fields.whole(_airport.sim.books(), "livery")
	var bare: WorkNow = WorkNow.new()
	bare.title = TranslationServer.translate("WORKS_BARE")
	bare.livery = 0
	bare.color = WorkCatalog.BARE
	bare.is_built = true
	var works: Array[WorkNow] = [bare]
	for fields: Dictionary in WorkCatalog.of(_airport):
		if WorkCatalog.is_livery(fields):
			var work: WorkNow = _work(fields)
			var number: int = Fields.whole(Fields.group(fields, "gives"), "livery")
			work.livery = number + 1
			work.color = Color(str(_colors[number]))
			works.append(work)
	for work: WorkNow in works:
		work.is_painted = work.livery == now
	return works


func find(id: String) -> WorkNow:
	return _work(WorkCatalog.find(_airport, id))


func _work(fields: Dictionary) -> WorkNow:
	var work: WorkNow = WorkNow.new()
	work.id = fields["id"]
	work.title = TranslationServer.translate(WorkCatalog.title(work.id))
	work.story = TranslationServer.translate(WorkCatalog.explanation(work.id))
	work.effect = WorkCatalog.effect(fields)
	if not WorkCatalog.is_livery(fields):
		work.picture = WorkCatalog.picture(fields)
	work.has_model = _models.has(work.id)
	work.cost = Fields.whole(fields, "cost")
	work.stamps = _airport.sim.stamps_for(work.id)
	work.is_built = _airport.sim.has_work(work.id)
	work.short_of = maxi(work.cost - Fields.whole(_airport.sim.books(), "money"), 0)
	work.rivals = WorkCatalog.rivals(_airport, fields)
	work.airline = WorkCatalog.waiting_airline(_airport, work.id)
	work.choice = str(fields.get("choice", ""))
	return work
