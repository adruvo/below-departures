class_name OutlookText
extends RefCounted
## What a day brings and the hall cannot take yet, with the numbers of both sides.


## Places for animals first: who has none loses the whole plane.
static func lines(airport: Airport, outlook: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if outlook.has("beds"):
		found.append(_tr("OUTLOOK_BEDS").format(Fields.group(outlook, "beds")))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		var words: Dictionary = rush.merged(
			{"hall": Halls.title(airport, Fields.whole(rush, "hall"))}, true
		)
		found.append(_tr("OUTLOOK_RUSH").format(words))
	return found


## The same in a few words, for a board without room.
static func titles(airport: Airport, outlook: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if outlook.has("beds"):
		found.append(_tr("OUTLOOK_BEDS_TITLE"))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		var hall: String = Halls.title(airport, Fields.whole(rush, "hall"))
		found.append(_tr("OUTLOOK_RUSH_TITLE").format({"hall": hall}))
	return found


## Where to look for each of them.
static func places(outlook: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if outlook.has("beds"):
		found.append(Fields.cell(Fields.group(outlook, "beds"), "cell"))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		found.append(Fields.cell(rush, "cell"))
	return found


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
