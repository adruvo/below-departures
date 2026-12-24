class_name Orrery
extends ViewLayer
## The planets of the orrery in Meridian stand where the real ones are today.

## Longitude on the first of January 2000 at noon in degrees, and degrees a day: Mercury, Venus,
## the Earth and Saturn.
const PLANETS: Array[Vector2] = [
	Vector2(252.25, 4.092_339),
	Vector2(181.98, 1.602_131),
	Vector2(100.46, 0.985_609),
	Vector2(49.94, 0.033_459)
]
const FIRST_NOON: float = 946_728_000.0
const DAY: float = 86_400.0

var told: Dictionary = {}


func set_up(stage: ViewStage) -> void:
	var place: Transform3D = SceneryView.place_of(
		told.merged({"model": "finds/planet_0"}), stage.airport.size.x
	)
	for index: int in PLANETS.size():
		var angle: float = longitude(index, Time.get_unix_time_from_system())
		Prop.single(self, "finds/planet_%d" % index, place.origin, angle)


## Where a planet is on its way around the sun, seen from the north, in degrees.
static func longitude(planet: int, unix_time: float) -> float:
	var days: float = (unix_time - FIRST_NOON) / DAY
	return fposmod(PLANETS[planet].x + PLANETS[planet].y * days, 360.0)
