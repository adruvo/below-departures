class_name GlassCrowd
extends Node3D
## Who stands on the glass on the last evening. A group from every airport waits in the dark beside
## the way of the last bag. When it comes they walk up to it, some kneel, a child lies down, and
## everybody turns with it until it is gone. Behind them stand those whose names nobody knows.

const LEVEL: float = DayLight.LEVEL
const LOOKS: int = 6
const CHILDREN: int = 3
const CHILD_SIZE: float = 0.72
const THING_SIZE: float = 1.4
## No thing is wider than this, or it would hide those it belongs to.
const THING_WIDTH: float = 1.15
## How many come with those everybody knows, when they are pleased and when not.
const ALL: int = 8
const FEW: int = 3
## Fields from the way to the first of a group, and how much further back they wait.
const ASIDE: float = 2.3
const BACK: float = 4.5
## So many fields before the bag is there they set out.
const EARLY: float = 7.0
## Fields that the bag may still have to go when somebody speaks.
const NEAR: float = 3.0
## No two groups are closer than this.
const ROOM: float = 5.0
## The others: fields along the way from one knot of people to the next, and how far off they stand.
const KNOT_EVERY: float = 4.2
const KNOT_OFF: Vector2 = Vector2(6.2, 9.0)
const MOST_KNOTS: int = 26
## Whoever stands turns their feet as well once the bag is this far to the side.
const TURN: float = 0.5
const TURN_EVERY: float = 0.9
## Places in a group, ahead and to the side of its middle, and what is done there.
const FRONT: Array[Vector2] = [Vector2(0.55, 0.0), Vector2(0.45, -0.85), Vector2(0.4, 0.85)]
const BEHIND: Array[Vector2] = [
	Vector2(0.75, -1.5),
	Vector2(-0.3, -0.45),
	Vector2(-0.35, 0.4),
	Vector2(-0.1, 1.45),
	Vector2(-0.25, -1.3),
	Vector2(-1.0, -0.1),
]
const KNEELS: PackedInt32Array = [0, 3]


## Somebody who walks up.
class Watcher:
	extends RefCounted
	var figure: Figure
	var goal: Vector2
	var pose: Figure.Pose
	## How far along the way the bag is when they set out.
	var sets_out: float
	var is_there: bool = false


var _figures: Figures
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The way as it lies below them in the picture, and how far each of its fields is along it.
var _way: PackedVector2Array = []
var _far: PackedFloat32Array = []
var _times: PackedFloat32Array = []
var _middles: PackedVector2Array = []
var _places: PackedFloat32Array = []
var _waiting: Array[Watcher] = []
var _watching: Array[Watcher] = []
var _next_turn: float = 0.0
var _turning: int = 0
var _room: Rect2
## They come one group a frame, before anybody can see them.
var _steps: Array[Callable] = []


## `way` is where the bag is seen through the glass, `times` when it is on each of its fields, from
## 0 to 1. `size` is the hall.
func set_up(
	way: PackedVector2Array,
	times: PackedFloat32Array,
	size: Vector2,
	guests: Array[FinaleGuests.Guest]
) -> void:
	_times = times
	_rng.seed = 8
	_way = way
	_room = Rect2(Vector2.ZERO, size).grow(-1.0)
	var gone: float = 0.0
	for index: int in way.size():
		gone += way[index].distance_to(way[maxi(index - 1, 0)])
		_far.append(gone)
	var corner: Vector3 = Vector3(-4.0, LEVEL - 1.0, -4.0)
	_figures = Figures.inside(AABB(corner, Vector3(size.x + 8.0, 5.0, size.y + 8.0)))
	add_child(_figures)
	_steps = [_make_room.bind(guests)]
	for index: int in guests.size():
		_steps.append(_place_group.bind(index, guests))
	_steps.append(_place_knots)


## Everybody who is not there yet comes now.
func finish() -> void:
	while not _steps.is_empty():
		_come()


func _come() -> void:
	var step: Callable = _steps.pop_front()
	step.call()


static func models_of(guests: Array[FinaleGuests.Guest]) -> PackedStringArray:
	var models: PackedStringArray = ["people/child_0"]
	for guest: FinaleGuests.Guest in guests:
		models.append(guest.model)
		models.append_array(guest.people + guest.animals)
	return models


## Everybody looks at `spot`. `gone` is how far the bag is.
func watch(spot: Vector2, gone: float, middle: Vector2, radius: float, delta: float) -> void:
	if not _steps.is_empty():
		_come()
	_figures.pass_time(delta)
	_figures.gather(spot, middle, radius)
	for index: int in range(_waiting.size() - 1, -1, -1):
		var watcher: Watcher = _waiting[index]
		if gone >= watcher.sets_out:
			_waiting.remove_at(index)
			_walk_up(watcher, spot)
	_next_turn -= delta
	if _next_turn <= 0.0 and not _watching.is_empty():
		# A few in every frame: a whole hall that turns at once would be a parade.
		_next_turn = TURN_EVERY / _watching.size()
		for count: int in maxi(ceili(delta / _next_turn), 1):
			_turning = (_turning + 1) % _watching.size()
			_turn(_watching[_turning], spot)


## How far along the way the last bag is on this field, from where it was before.
func gone_at(place: Vector2, before: float) -> float:
	var best: float = before
	var least: float = 1.1
	for index: int in _way.size():
		var off: float = _way[index].distance_to(place)
		# A way may cross itself: the next time counts, not the last.
		if _far[index] >= before - 0.5 and off < least:
			least = off
			best = _far[index]
			if off < 0.1:
				break
	return best


## How many groups the bag has come to.
func passed(gone: float) -> int:
	var count: int = 0
	while count < _places.size() and gone >= _places[count] - NEAR:
		count += 1
	return count


func middle_of(group: int) -> Vector2:
	return _middles[group]


func _make_room(guests: Array[FinaleGuests.Guest]) -> void:
	for look: int in LOOKS:
		_figures.add_model("passenger_%d" % look, 40)
	for look: int in CHILDREN:
		_figures.add_model("people/child_%d" % look, BEHIND.size())
	var counts: Dictionary[String, int] = {}
	for guest: FinaleGuests.Guest in guests:
		for model: String in guest.people + guest.animals:
			counts[model] = counts.get(model, 0) + 1
	for model: String in counts:
		_figures.add_model(model, counts[model])


## Beside the way, on the side with more room, and not where the way comes by once more.
func _middle_for(index: int, count: int) -> Vector2:
	# As much time from one to the next as each of them needs to say something.
	var share: float = (index + 1.7) / (count + 2.4)
	var wanted: float = _far[clampi(_times.bsearch(share), 0, _far.size() - 1)]
	var best: Vector2 = _way[0]
	var most: float = -INF
	var place: float = wanted
	for step: int in range(-2, 3):
		var along: float = clampf(wanted + step * _far[-1] / count * 0.22, 0.0, _far[-1])
		var at: int = _index_at(along)
		var side: Vector2 = _direction(at).orthogonal() * ASIDE
		for sign: float in [1.0, -1.0]:
			var spot: Vector2 = (_way[at] + side * sign).clamp(_room.position, _room.end)
			var free: float = minf(_off_way(spot), ASIDE) * 3.0 - absf(step) * 0.15
			for other: Vector2 in _middles:
				free -= maxf(ROOM - other.distance_to(spot), 0.0)
			# One on this side, one on the other.
			free += 0.2 if (sign > 0.0) == (index % 2 == 0) else 0.0
			if free > most:
				most = free
				best = spot
				place = along
	_places.append(place)
	return best


func _place_group(index: int, guests: Array[FinaleGuests.Guest]) -> void:
	var guest: FinaleGuests.Guest = guests[index]
	_middles.append(_middle_for(index, guests.size()))
	var middle: Vector2 = _middles[index]
	var ahead: Vector2 = (_way[_index_at(_places[index])] - middle).normalized()
	if ahead == Vector2.ZERO:
		ahead = Vector2.UP
	var when: float = _places[index] - EARLY
	for number: int in guest.people.size():
		var spot: Vector2 = middle + _turned(FRONT[number], ahead)
		_add(guest.people[number], spot, ahead, when, Figure.Pose.STAND, 1.12)
	for number: int in guest.animals.size() if guest.is_pleased else 0:
		var spot: Vector2 = (
			middle + _turned(Vector2(0.9 - 0.45 * (number % 2), 0.8 + number * 0.75), ahead)
		)
		_add(guest.animals[number], spot, ahead, when, Figure.Pose.DOG, 1.25)
	var friends: int = (
		(ALL if guest.is_pleased else FEW + int(guest.are_children)) - guest.people.size()
	)
	for number: int in mini(friends, BEHIND.size()):
		var spot: Vector2 = middle + _turned(BEHIND[number], ahead)
		var pose: Figure.Pose = Figure.Pose.KNEEL if KNEELS.has(number) else Figure.Pose.STAND
		if guest.are_children:
			pose = Figure.Pose.LIE if number == 0 else pose
			_add("people/child_%d" % (number % CHILDREN), spot, ahead, when, pose, CHILD_SIZE)
		else:
			var look: int = (number + index * 2) % LOOKS
			_add("passenger_%d" % look, spot, ahead, when, pose, 1.0)
	if guest.is_pleased:
		var at: Vector2 = middle + _turned(Vector2(-0.7, 2.2), ahead)
		var thing: Node3D = Prop.single(self, guest.model, Vector3(at.x, LEVEL, at.y))
		var wide: float = ModelLibrary.building(guest.model).get_aabb().get_longest_axis_size()
		thing.scale = Vector3.ONE * minf(THING_SIZE, THING_WIDTH / wide)
		thing.rotation.y = -ahead.angle()


## Two to five who stand together, further off.
func _place_knots() -> void:
	var count: int = mini(int(_far[-1] / KNOT_EVERY) * 2, MOST_KNOTS)
	for number: int in count:
		var along: float = _far[-1] * (number + _rng.randf()) / count
		var at: int = _index_at(along)
		var side: Vector2 = _direction(at).orthogonal() * (1.0 if number % 2 == 0 else -1.0)
		var middle: Vector2 = _way[at] + side * _rng.randf_range(KNOT_OFF.x, KNOT_OFF.y)
		if not _room.has_point(middle) or _off_way(middle) < KNOT_OFF.x - 1.5:
			continue
		var is_free: bool = true
		for other: Vector2 in _middles:
			is_free = is_free and other.distance_to(middle) > 3.6
		if not is_free:
			continue
		for person: int in _rng.randi_range(2, 5):
			var spot: Vector2 = middle + Vector2.from_angle(person * 1.35) * (0.45 + person * 0.14)
			var pose: Figure.Pose = Figure.Pose.STAND
			_add(
				"passenger_%d" % _rng.randi_range(0, LOOKS - 1),
				spot,
				-side,
				along - EARLY,
				pose,
				1.0
			)


func _add(
	model: String, goal: Vector2, ahead: Vector2, when: float, pose: Figure.Pose, size: float
) -> void:
	var figure: Figure = _figures.take(model)
	if figure == null:
		return
	figure.level = LEVEL
	figure.size = size
	figure.has_case = false
	if pose == Figure.Pose.DOG:
		figure.pose = pose
	var from: Vector2 = goal - ahead * (BACK + _rng.randf_range(-0.8, 0.8))
	figure.place(from, -ahead.angle() + _rng.randf_range(-0.9, 0.9), -1.0)
	_figures.show_figure(figure)
	var watcher: Watcher = Watcher.new()
	watcher.figure = figure
	watcher.goal = goal
	watcher.pose = pose
	watcher.sets_out = when + _rng.randf_range(-1.0, 1.0)
	_waiting.append(watcher)


func _walk_up(watcher: Watcher, spot: Vector2) -> void:
	var there: Callable = func() -> void:
		watcher.is_there = true
		var angle: float = -(spot - watcher.goal).angle()
		watcher.figure.settle(angle, watcher.pose, _figures.clock)
		_figures.show_figure(watcher.figure)
	_watching.append(watcher)
	_figures.walk(watcher.figure, [watcher.goal], _figures.clock, there)


## Whoever kneels or lies only turns their head.
func _turn(watcher: Watcher, spot: Vector2) -> void:
	var is_on_foot: bool = watcher.pose == Figure.Pose.STAND or watcher.pose == Figure.Pose.DOG
	if not watcher.is_there or not is_on_foot:
		return
	var angle: float = -(spot - watcher.goal).angle()
	if absf(wrapf(angle - watcher.figure.facing, -PI, PI)) > TURN:
		watcher.figure.settle(angle, watcher.pose, _figures.clock)
		_figures.show_figure(watcher.figure)


func _index_at(along: float) -> int:
	return clampi(_far.bsearch(along), 0, _far.size() - 1)


func _direction(at: int) -> Vector2:
	var before: Vector2 = _way[maxi(at - 2, 0)]
	var after: Vector2 = _way[mini(at + 2, _way.size() - 1)]
	return (after - before).normalized() if after != before else Vector2.UP


func _off_way(spot: Vector2) -> float:
	var least: float = INF
	for field: Vector2 in _way:
		least = minf(least, field.distance_squared_to(spot))
	return sqrt(least)


## `ahead` is where the group looks: x goes there, y to its right.
static func _turned(place: Vector2, ahead: Vector2) -> Vector2:
	return ahead * place.x - ahead.orthogonal() * place.y
