class_name RoadBook
extends RefCounted
## Who has which piece of the road at which time. Everything is booked ahead, planes that cross
## first, so nobody ever has to brake for anybody and nothing can meet.

## Half a second, and about how far a vehicle comes in it.
const BEAT: float = 0.5
const STRIDE: float = 1.3
## Room before and behind every vehicle.
const ROOM: float = 0.4
const FREE: int = 0

var road: RampRoad
var pieces: int
var beats: int
var _size: float
## For every beat all pieces of the road: whose they are.
var _owners: PackedInt32Array = PackedInt32Array()


static func of(new_road: RampRoad, seconds: float) -> RoadBook:
	var book: RoadBook = RoadBook.new()
	book.road = new_road
	book.pieces = roundi(new_road.length / STRIDE)
	book._size = new_road.length / book.pieces
	book.beats = ceili(seconds / BEAT)
	book._owners.resize(book.pieces * book.beats)
	return book


func book(owner: int, from: float, to: float, since: float, until: float) -> void:
	var first: int = floori(from / _size)
	var last: int = floori(to / _size)
	for beat: int in range(maxi(floori(since / BEAT), 0), mini(ceili(until / BEAT), beats)):
		for piece: int in range(first, last + 1):
			_owners[beat * pieces + posmod(piece, pieces)] = owner


func is_free(owner: int, from: float, to: float, since: float, until: float) -> bool:
	var first: int = floori(from / _size)
	var last: int = floori(to / _size)
	if until / BEAT > beats:
		return false
	for beat: int in range(maxi(floori(since / BEAT), 0), ceili(until / BEAT)):
		for piece: int in range(first, last + 1):
			var other: int = _owners[beat * pieces + posmod(piece, pieces)]
			if other != FREE and other != owner:
				return false
	return true


## The first way from `start` over `far` for something of half the length `half`. It may set off at
## any beat from `earliest` to `latest` at which the road has been free for it for `before` seconds,
## and at the end it needs its place for `after` more. The way holds how many strides are done at
## each beat; `begins` gets the time of the first. Empty when there is none.
func find(wish: RoadWish) -> PackedInt32Array:
	var strides: int = maxi(roundi(wish.far / _size), 1)
	var lows: PackedInt32Array = PackedInt32Array()
	var highs: PackedInt32Array = PackedInt32Array()
	for stride: int in strides + 1:
		var at: float = wish.start + wish.far * stride / strides
		lows.append(floori((at - wish.half - ROOM) / _size))
		highs.append(floori((at + wish.half + ROOM) / _size))
	var first_beat: int = ceili(wish.earliest / BEAT)
	var last_beat: int = floori(wish.latest / BEAT)
	var seen: Array[PackedByteArray] = []
	var here: PackedByteArray = PackedByteArray()
	here.resize(strides + 1)
	var beat: int = first_beat
	while beat < beats - 1 and beat < last_beat + strides + wish.patience:
		if beat <= last_beat and here[0] == 0:
			var time: float = beat * BEAT
			if is_free(
				wish.owner,
				wish.start - wish.half - ROOM - wish.behind,
				wish.start + wish.half,
				time - wish.before,
				time
			):
				here[0] = 1
		seen.append(here)
		if here[strides] == 1:
			var ends: float = beat * BEAT
			var goal: float = wish.start + wish.far
			var is_in_time: bool = ends >= wish.not_before
			if (
				is_in_time
				and is_free(
					wish.owner,
					goal - wish.half - ROOM,
					goal + wish.half + ROOM,
					ends,
					ends + wish.after
				)
			):
				return _trace(wish, seen, first_beat)
		here = _advance(here, beat, lows, highs, wish.owner)
		beat += 1
	return PackedInt32Array()


## Books a way that was found.
func book_way(wish: RoadWish, steps: PackedInt32Array, owner: int) -> void:
	var strides: int = steps[-1]
	var beat: int = roundi(wish.begins / BEAT)
	for index: int in steps.size() - 1:
		var from: float = wish.start + wish.far * steps[index] / strides
		var to: float = wish.start + wish.far * steps[index + 1] / strides
		var time: float = (beat + index) * BEAT
		book(owner, from - wish.half - ROOM, to + wish.half + ROOM, time, time + BEAT)
	var start: float = wish.start
	book(
		owner,
		start - wish.half - ROOM - wish.behind,
		start + wish.half,
		wish.begins - wish.before,
		wish.begins
	)
	var goal: float = wish.start + wish.far
	var ends: float = wish.begins + (steps.size() - 1) * BEAT
	book(owner, goal - wish.half - ROOM, goal + wish.half + ROOM, ends, ends + wish.after)


## Where one can be a beat later, waiting or moving on.
func _advance(
	here: PackedByteArray, beat: int, lows: PackedInt32Array, highs: PackedInt32Array, owner: int
) -> PackedByteArray:
	var next: PackedByteArray = PackedByteArray()
	next.resize(here.size())
	var row: int = beat * pieces
	var stride: int = here.find(1)
	while stride >= 0:
		# How far the road is free from its rear on, up to where it would be one stride on.
		var piece: int = lows[stride]
		var goal: int = highs[mini(stride + 1, here.size() - 1)]
		while piece <= goal:
			var other: int = _owners[row + posmod(piece, pieces)]
			if other != FREE and other != owner:
				break
			piece += 1
		if piece > highs[stride]:
			next[stride] = 1
			if piece > goal and stride + 1 < here.size():
				next[stride + 1] = 1
		stride = here.find(1, stride + 1)
	return next


## Back from the goal: rolls as long as it can, so that waiting is done early, off the road if
## possible.
func _trace(wish: RoadWish, seen: Array[PackedByteArray], first_beat: int) -> PackedInt32Array:
	var steps: PackedInt32Array = PackedInt32Array()
	var stride: int = seen[0].size() - 1
	var index: int = seen.size() - 1
	steps.append(stride)
	while stride > 0:
		index -= 1
		if seen[index][stride - 1] == 1 and _could_move(wish, first_beat + index, stride - 1):
			stride -= 1
		steps.append(stride)
	steps.reverse()
	wish.begins = (first_beat + index) * BEAT
	return steps


func _could_move(wish: RoadWish, beat: int, stride: int) -> bool:
	var strides: int = maxi(roundi(wish.far / _size), 1)
	var from: float = wish.start + wish.far * stride / strides
	var to: float = wish.start + wish.far * (stride + 1) / strides
	return is_free(
		wish.owner, from - wish.half - ROOM, to + wish.half + ROOM, beat * BEAT, (beat + 1) * BEAT
	)
