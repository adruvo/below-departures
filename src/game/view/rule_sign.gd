class_name RuleSign
extends FloatingSign
## Sign above a diverter: which bags leave here. Colored plates with the codes of flights, or a
## short word for other rules and for what a hold bar waits for
## and what a tower hands out first. Grows with the distance, so that
## it stays readable.

const HEIGHT: float = 1.55
## So much higher over a tower, or its cage would hide the words.
const TOWER: float = 2.6
const PLATE: float = 0.62
const PLATE_WITH_CODE: float = 1.2
const CODE: float = 0.4
## Several flights: only their codes, in rows, so that hardly any sign has to leave one out.
const SHORT_PLATE: Vector2 = Vector2(0.94, 0.5)
const A_ROW: int = 3
const MOST_PLATES: int = 6
const MARGIN: float = 0.06
const WORD: float = 0.34
const WORD_PLATE: float = 0.5
## "when full" on a line of its own below the rest.
const NOTE_PLATE: float = 0.4
const NOTE: float = 0.27
## Words stand on a dark plate: only flights have a color down here.
const WORD_GROUND: Color = Color(Palette.BACKGROUND_DEEP, 0.86)


## `at` is the middle of the parts it stands for, on their ground.
static func create(airport: Airport, rule: Dictionary, at: Vector3) -> RuleSign:
	var sign: RuleSign = RuleSign.new()
	sign._home = at + Vector3.UP * HEIGHT
	sign.position = sign._home
	var order: String = TowerOrder.read(rule).short()
	if not order.is_empty():
		sign._home += Vector3.UP * TOWER
		sign.position = sign._home
		sign.add_word(order, WORD_PLATE, WORD, Palette.TEXT, WORD_GROUND)
		return sign
	var hold: HoldNow = HoldNow.read({"config": rule})
	if hold != null:
		sign.add_word(hold.short(airport), WORD_PLATE, WORD, Palette.TEXT, WORD_GROUND)
		return sign
	var except: bool = rule.get("except", false)
	if rule.get("by", "none") == "flight":
		var flights: Array = rule["flights"]
		sign._add_flights(airport, flights, except)
	else:
		var text: String = RuleText.short(airport, rule)
		var is_blank: bool = rule.get("by", "none") == "none" and not RuleText.is_when_full(rule)
		var ink: Color = Palette.TEXT_DIM if is_blank else Palette.TEXT
		var width: float = sign.add_word(text, WORD_PLATE, WORD, ink, WORD_GROUND)
		if except:
			sign._strike(width)
	if RuleText.is_when_full(rule):
		sign._add_note(TranslationServer.translate("RULE_WHEN_FULL"))
	return sign


## A second line. The first one moves up, so that the middle stays where it was.
func _add_note(text: String) -> void:
	var first: Vector2 = extent
	for piece: Node in get_children():
		if piece is Node3D:
			(piece as Node3D).position.y += NOTE_PLATE * 0.5
	var line: Node3D = Node3D.new()
	line.position.y = -first.y * 0.5
	add_child(line)
	var words: Label3D = SignParts.words(line, text, Vector3(0.0, -0.02, 0.012), NOTE, Palette.TEXT)
	var room: Vector2 = words.font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size
	)
	var width: float = maxf(room.x * words.pixel_size + 0.24, first.x)
	SignParts.plate(line, 0.0, Vector2(width, NOTE_PLATE), WORD_GROUND)
	extent = Vector2(width, first.y + NOTE_PLATE)


## One flight has room for its symbol as well.
func _add_flights(airport: Airport, flights: Array, except: bool) -> void:
	if flights.size() == 1:
		var flight: int = flights[0]
		_add_flight(airport, flight)
	else:
		_add_codes(airport, flights)
	if except:
		_strike(extent.x)


func _add_flight(airport: Airport, flight: int) -> void:
	var color: Color = airport.flight_color(flight)
	var ink: Color = FlightColors.ink_on(color)
	SignParts.plate(self, 0.0, Vector2(PLATE_WITH_CODE, PLATE), color)
	var picture: Vector3 = Vector3((PLATE - PLATE_WITH_CODE) * 0.5, 0.0, 0.012)
	var code: String = str(airport.flight_defs[flight]["code"])
	SignParts.words(self, code, Vector3(PLATE * 0.5 - 0.04, -0.03, 0.012), CODE, ink)
	SignParts.picture(self, Symbols.of(airport.flight_symbol(flight)), picture, PLATE * 0.86, ink)
	extent = Vector2(PLATE_WITH_CODE + MARGIN, PLATE)


func _add_codes(airport: Airport, flights: Array) -> void:
	# The last plate counts those that found no room.
	var shown: int = MOST_PLATES if flights.size() <= MOST_PLATES else MOST_PLATES - 1
	var count: int = mini(flights.size(), MOST_PLATES)
	var columns: int = mini(count, A_ROW)
	var rows: int = ceili(float(count) / A_ROW)
	var step: Vector2 = SHORT_PLATE + Vector2.ONE * MARGIN
	for index: int in count:
		var place: Vector2 = Vector2(index % A_ROW, index / A_ROW)
		place -= Vector2(columns - 1, rows - 1) * 0.5
		var text: String = "+%d" % (flights.size() - shown)
		var color: Color = WORD_GROUND
		var ink: Color = Palette.TEXT
		if index < shown:
			var flight: int = flights[index]
			text = str(airport.flight_defs[flight]["code"])
			color = airport.flight_color(flight)
			ink = FlightColors.ink_on(color)
		var plate: MeshInstance3D = SignParts.plate(self, place.x * step.x, SHORT_PLATE, color)
		plate.position.y = -place.y * step.y
		var middle: Vector3 = Vector3(place.x * step.x, -place.y * step.y - 0.03, 0.012)
		SignParts.words(self, text, middle, CODE, ink)
	extent = Vector2(columns, rows) * step + Vector2.ONE * MARGIN
	# Holds the rows together where two signs stand close.
	var ground: MeshInstance3D = SignParts.plate(self, 0.0, extent, WORD_GROUND)
	ground.material_override.render_priority = SignParts.GROUND_ORDER
	extent += Vector2.ONE * MARGIN * 2.0


## A red bar through the sign: everything except these.
func _strike(width: float) -> void:
	var bar: MeshInstance3D = SignParts.plate(
		self, 0.0, Vector2(width + 0.16, 0.085), Palette.negative()
	)
	bar.position.z = 0.02
	bar.rotation.z = 0.32
	bar.sorting_offset = 1.0
	bar.material_override.render_priority = SignParts.INK_ORDER + 1
