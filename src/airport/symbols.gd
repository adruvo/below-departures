class_name Symbols
extends RefCounted
## Pictures of the flight symbols, cut from the atlas that tools/build_symbols.gd makes.

const ATLAS: Texture2D = preload("res://assets/textures/symbols.png")
const COLUMNS: int = 8
const FIELD: int = 128
## The question mark of lost and found.
const UNKNOWN: int = 32
## Pictures that flights can have, from 1.
const FLIGHT_SYMBOLS: int = 30

static var _cut: Dictionary[int, AtlasTexture] = {}


## `number` as in the content files, from 1.
static func of(number: int) -> AtlasTexture:
	if not _cut.has(number):
		var field: int = number - 1
		var texture: AtlasTexture = AtlasTexture.new()
		texture.atlas = ATLAS
		var row: int = floori(float(field) / COLUMNS)
		var corner: Vector2i = Vector2i(field % COLUMNS, row) * FIELD
		texture.region = Rect2(corner, Vector2(FIELD, FIELD))
		_cut[number] = texture
	return _cut[number]
