class_name RuleSign
extends FloatingSign
## Sign above a diverter: which bags leave here. Colored plates with the symbols of flights, or a
## short word for other rules. Grows with the distance, so that it stays readable.

const HEIGHT: float = 1.55
const PLATE: float = 0.62
const PLATE_WITH_CODE: float = 1.2
const CODE: float = 0.4
const MOST_PLATES: int = 3
const MARGIN: float = 0.06
const WORD: float = 0.34
const WORD_PLATE: float = 0.5
## Words stand on a dark plate: only flights have a color down here.
const WORD_GROUND: Color = Color(Palette.BACKGROUND_DEEP, 0.86)


## `at` is the middle of the parts it stands for, on their ground.
static func create(airport: Airport, rule: Dictionary, at: Vector3) -> RuleSign:
	var sign: RuleSign = RuleSign.new()
	sign._home = at + Vector3.UP * HEIGHT
	sign.position = sign._home
	var except: bool = rule.get("except", false)
	if rule.get("by", "none") == "flight":
		var flights: Array = rule["flights"]
		sign._add_flights(airport, flights, except)
	else:
		var text: String = RuleText.short(airport, rule)
		var ink: Color = Palette.TEXT if rule.get("by", "none") != "none" else Palette.TEXT_DIM
		var width: float = sign.add_word(text, WORD_PLATE, WORD, ink, WORD_GROUND)
		if except:
			sign._strike(width)
	return sign


## One flight has room for its code. Of several there are only the symbols.
func _add_flights(airport: Airport, flights: Array, except: bool) -> void:
	var count: int = mini(flights.size(), MOST_PLATES)
	var width: float = PLATE_WITH_CODE if flights.size() == 1 else PLATE
	for index: int in count:
		var flight: int = flights[index]
		var x: float = (index - (count - 1) * 0.5) * (width + MARGIN)
		var color: Color = airport.flight_color(flight)
		var ink: Color = FlightColors.ink_on(color)
		SignParts.plate(self, x, Vector2(width, PLATE), color)
		var picture: Vector3 = Vector3(x, 0.0, 0.012)
		if flights.size() == 1:
			picture.x -= (width - PLATE) * 0.5
			var code: String = str(airport.flight_defs[flight]["code"])
			SignParts.words(self, code, Vector3(PLATE * 0.5 - 0.04, -0.03, 0.012), CODE, ink)
		SignParts.picture(
			self, Symbols.of(airport.flight_symbol(flight)), picture, PLATE * 0.86, ink
		)
	extent = Vector2(count * (width + MARGIN), PLATE)
	if flights.size() > MOST_PLATES:
		var more: Vector3 = Vector3(extent.x * 0.5 + 0.32, 0.0, 0.012)
		SignParts.words(self, "+%d" % (flights.size() - MOST_PLATES), more, 0.4, Palette.TEXT)
		# The number stands on the right only, and the box is around the middle.
		extent.x += 1.1
	if except:
		_strike(count * (width + MARGIN))


## A red bar through the sign: everything except these.
func _strike(width: float) -> void:
	var bar: MeshInstance3D = SignParts.plate(
		self, 0.0, Vector2(width + 0.16, 0.085), Palette.negative()
	)
	bar.position.z = 0.02
	bar.rotation.z = 0.32
	bar.sorting_offset = 1.0
	bar.material_override.render_priority = SignParts.INK_ORDER + 1
