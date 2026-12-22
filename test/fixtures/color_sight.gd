class_name ColorSight
extends RefCounted
## How far apart two colors are for an eye, the common one or a color-blind one.
## Distances are those of Oklab; the color-blind eyes follow Machado, Oliveira and Fernandes (2009).

## Two bags further apart than this can be told apart at a glance.
const APART: float = 0.05
const SIGNALS: Array[Color] = [Palette.ALARM, Palette.SUSPECT, Palette.ACCENT]

## Rows of the matrices for eyes that miss green, red and blue.
const EYES: Array[Array] = [
	[
		Vector3(0.367322, 0.860646, -0.227968),
		Vector3(0.280085, 0.672501, 0.047413),
		Vector3(-0.011820, 0.042940, 0.968881)
	],
	[
		Vector3(0.152286, 1.052583, -0.204868),
		Vector3(0.114503, 0.786281, 0.099216),
		Vector3(-0.003882, -0.048116, 1.051998)
	],
	[
		Vector3(1.255528, -0.076749, -0.178779),
		Vector3(-0.078411, 0.930809, 0.147602),
		Vector3(0.004733, 0.691367, 0.303900)
	],
]


static func distance(one: Color, two: Color) -> float:
	return _lab(_light(one)).distance_to(_lab(_light(two)))


## The distance for the eye that sees them closest.
static func worst_distance(one: Color, two: Color) -> float:
	var worst: float = distance(one, two)
	for eye: Array in EYES:
		var seen: float = _lab(_seen(eye, _light(one))).distance_to(_lab(_seen(eye, _light(two))))
		worst = minf(worst, seen)
	return worst


static func _light(color: Color) -> Vector3:
	var linear: Color = color.srgb_to_linear()
	return Vector3(linear.r, linear.g, linear.b)


static func _seen(eye: Array, light: Vector3) -> Vector3:
	return _through(eye, light).clamp(Vector3.ZERO, Vector3.ONE)


static func _through(rows: Array, light: Vector3) -> Vector3:
	var first: Vector3 = rows[0]
	var second: Vector3 = rows[1]
	var third: Vector3 = rows[2]
	return Vector3(first.dot(light), second.dot(light), third.dot(light))


static func _lab(light: Vector3) -> Vector3:
	var cones: Vector3 = _through(
		[
			Vector3(0.4122214708, 0.5363325363, 0.0514459929),
			Vector3(0.2119034982, 0.6806995451, 0.1073969566),
			Vector3(0.0883024619, 0.2817188376, 0.6299787005)
		],
		light
	)
	var third: float = 1.0 / 3.0
	return _through(
		[
			Vector3(0.2104542553, 0.7936177850, -0.0040720468),
			Vector3(1.9779984951, -2.4285922050, 0.4505937099),
			Vector3(0.0259040371, 0.7827717662, -0.8086757660)
		],
		Vector3(pow(cones.x, third), pow(cones.y, third), pow(cones.z, third))
	)
