## The tails of the parts of the animal: Fat Tail, Twin Tails and Store Tail. Each takes the
## place of the plain tail; a coil keeps its long body and grows it at the end. A star and a
## bell carry it at the back, in the frame "tail". Drawn in a walker's measures.
##
##   VolumePartTails.add_tail(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const FAT_TAIL := "fat_tail"
const TWIN_TAILS := "twin_tails"
const STORE_TAIL := "store_tail"
## How fat each fat tail is, against the levels of the answer to famine on the Body tree.
const FATNESS := {FAT_TAIL: 1, STORE_TAIL: 2}
## The swellings of Store Tail: x, height and radius.
const STORES: Array[Vector3] = [
	Vector3(-0.84, 0.8, 0.3), Vector3(-1.18, 0.9, 0.34), Vector3(-1.5, 1.06, 0.29)
]
## How much thicker each of Twin Tails grows for each level of the answer to famine.
const TWIN_GROWTH := 0.3
## Where a coil's body ends and its tail begins, and how small the tail is there.
const COIL_TAIL_ROOT := Vector3(-1.36, 0.2, 0)
const COIL_TAIL_SCALE := 0.7


## Whether a tail of these traits takes the place of the plain tail. A fat tail gives way
## to a fatter answer, and a sting takes the place of every tail.
static func draws_tail(s: VolumeSculpt) -> bool:
	if s.has("sting_tail"):
		return false
	var fatness := _fatness(s)
	return s.has(TWIN_TAILS) or (fatness > 0 and fatness >= _fat_answer(s))


static func add_tail(s: VolumeSculpt) -> void:
	if not draws_tail(s):
		return
	var fat := _fat_answer(s)
	var root := Vector3(-0.6, s.y(0.8), 0)
	if s.is_coil:
		s.set_frame(s.frame(root, COIL_TAIL_ROOT, COIL_TAIL_SCALE))
	else:
		s.use("tail")
	if s.has(TWIN_TAILS):
		_add_twin_tails(s, root, 1.0 + TWIN_GROWTH * fat)
	elif s.has(STORE_TAIL):
		_add_store_tail(s, root)
	else:
		_add_fat_tail(s, root)
	s.use("")


static func _fat_answer(s: VolumeSculpt) -> int:
	return s.answer("famine", "body")


static func _fatness(s: VolumeSculpt) -> int:
	var most := 0
	for id: String in FATNESS:
		if s.has(id):
			most = maxi(most, FATNESS[id])
	return most


static func _add_fat_tail(s: VolumeSculpt, root: Vector3) -> void:
	var soft := VolumeSculpt.mix(s.skin, s.belly, 0.25)
	s.cap(root, root + Vector3(-0.28, 0.04, 0), 0.22, 0.28, s.skin, 0.12)
	s.ellipsoid(root + Vector3(-0.45, 0.07, 0), Vector3(0.33, 0.27, 0.27), soft, 0.12)
	s.cap(root + Vector3(-0.7, 0.1, 0), root + Vector3(-0.84, 0.18, 0), 0.15, 0.07, soft, 0.1)


static func _add_store_tail(s: VolumeSculpt, root: Vector3) -> void:
	var soft := VolumeSculpt.mix(s.skin, s.belly, 0.35)
	var previous := root
	for store: Vector3 in STORES:
		var at := Vector3(store.x, s.y(store.y), 0)
		s.cap(previous, at, 0.15, 0.15, s.skin, 0.06)
		s.ellipsoid(at, Vector3(store.z * 1.05, store.z, store.z), soft, 0.05)
		previous = at
	s.cap(previous, previous + Vector3(-0.32, 0.16, 0), 0.12, 0.05, s.skin, 0.06)


## Two long tails that leave the body side by side and spread apart, each with a bright fin.
static func _add_twin_tails(s: VolumeSculpt, root: Vector3, grow: float) -> void:
	var tip := root + Vector3(-0.92, 0.44, 0.46)
	s.curve(
		[
			root + Vector3(0, 0.02, 0.09),
			root + Vector3(-0.4, -0.06, 0.18),
			root + Vector3(-0.7, 0.2, 0.34),
			tip
		],
		0.12 * grow,
		0.045 * grow,
		s.skin,
		0.05,
		VolumeSculpt.FLESH,
		6
	)
	s.triangle(tip, tip + Vector3(-0.24, 0.16, 0.05), tip + Vector3(-0.1, -0.14, 0.08), 0.018)
