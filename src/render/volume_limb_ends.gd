## The front and the back limbs drawn apart, once the look names them: each end draws the one
## trait it holds, and an end that holds nothing draws no limb. Pincers, Sucker Arms and the
## wings take the front limbs' place and are drawn where they always were.
##
##   sculpt.limbs_apart = true
##   sculpt.front = "climbing_hooks"
##   sculpt.back = "jumping_legs"
##   VolumeLimbEnds.add_limbs(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")
const VolumeOlderLimbs := preload("res://src/render/volume_older_limbs.gd")

## The traits drawn elsewhere that take the front limbs' place.
const DRAWN_ELSEWHERE: Array[String] = [
	"pincers", "sucker_arms", "four_wings", "sky_wings", "thread_wings"
]
const HANDS := VolumeLimbs.HANDS
const TOOL_HANDS := VolumeLimbs.TOOL_HANDS
const STUBBY_LEGS := "stubby_legs"
## Where the pad under a stump of Stubby Legs has its centre, so that it touches the ground.
const STUMP_PAD_Y := 0.07
const ROOT := Color("8a6a45")
const HOOK := Color("efe3c8")
## Where the front of a body that stands holds its hand, from its shoulder.
const HELD_HAND := Vector3(0.26, -0.62, 0.2)


static func add_limbs(s: VolumeSculpt) -> void:
	s.use("")
	if s.is_round:
		VolumeLimbs.add_round_neck(s)
	for place: String in ["front", "back"]:
		var start := s.rows.size()
		_add_end(s, place, s.get(place))
		s.limb_rows[place] = s.rows.slice(start)
	var once_start := s.rows.size()
	VolumeOlderLimbs.add_once(s)
	s.limb_rows["once"] = s.rows.slice(once_start)


## Whether a walker rests on its stumps: Stubby Legs at one end, and Stubby Legs or nothing
## at the other. Then the body sinks as it does on a pair of fins.
static func sinks_on_stumps(s: VolumeSculpt) -> bool:
	if not s.limbs_apart or s.plan != "walker":
		return false
	var ends: Array[String] = [s.front, s.back]
	return (
		ends.has(STUBBY_LEGS)
		and ends.all(func(id: String) -> bool: return id == STUBBY_LEGS or id == "")
	)


static func _add_end(s: VolumeSculpt, place: String, id: String) -> void:
	if id == "" or DRAWN_ELSEWHERE.has(id):
		return
	if id == "gliding_folds":
		_add_gliding_folds(s)
	elif id == "eight_legs":
		# A front limb drawn here takes the place of the first spider pair.
		var first := 0 if s.front == "" or DRAWN_ELSEWHERE.has(s.front) else 1
		for i: int in range(first, VolumeLimbs.SPIDER_LEGS.size()):
			VolumeLimbs.add_spider_leg(s, i)
	elif s.stands and place == "front" and HANDS.has(id):
		VolumeLimbs.add_ape_front(s)
	elif s.stands and place == "back" and (id == "strong_legs" or id == "upright_walk"):
		VolumeLimbs.add_ape_back(s)
	elif HANDS.has(id) and s.rise > 0:
		return
	else:
		for socket: Dictionary in sockets(s, place):
			_add_limb(s, id, socket)


## Where each limb of the end place meets the body and reaches: hip, foot, the way the
## foot points as ahead, and lifted when it is an arm held up off the ground. index is its
## place among the legs that body draws today.
static func sockets(s: VolumeSculpt, place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var front := place == "front"
	if s.stands:
		if front:
			var shoulder := Vector3(0.04, 1.52, 0.32)
			out.append(_socket(shoulder, shoulder + HELD_HAND, Vector3.RIGHT, -1, true))
		elif s.rise == 1:
			out.append(
				_socket(Vector3(-0.4, 0.66, 0.2), Vector3(-0.42, 0.09, 0.28), Vector3.RIGHT, 1)
			)
		else:
			out.append(
				_socket(Vector3(-0.03, 0.95, 0.17), Vector3(-0.02, 0.1, 0.2), Vector3.RIGHT, 1)
			)
		return out
	if front and s.rise > 0:
		var shoulder := Vector3(0.34, s.centre_y - 0.05, 0.3)
		if s.is_coil:
			shoulder = Vector3(0.5, s.y(1.32), 0.22)
		elif s.is_bell:
			shoulder = Vector3(0.4, s.centre_y - 0.1, 0.36)
		out.append(_socket(shoulder, shoulder + HELD_HAND, Vector3.RIGHT, -1, true))
		return out
	if s.is_round:
		var angles := VolumeLimbs.round_legs(s)
		for i: int in angles.size():
			if (i == 0) == front or s.rise > 0:
				var p := VolumeLimbs.round_leg(s, i, angles[i])
				var t: float = angles[i]
				out.append(_socket(p[0], p[3], Vector3(cos(t), 0, sin(t)), i))
		return out
	if s.is_coil:
		var xs := VolumeLimbs.coil_legs(s)
		for i: int in xs.size():
			if (i == 0) == front or s.rise > 0:
				var x: float = xs[i]
				var ahead := Vector3(cos(0.45), 0, sin(0.45))
				out.append(_socket(Vector3(x, 0.36, 0.22), Vector3(x + 0.05, 0.07, 0.37), ahead, i))
		return out
	var i := 0 if front else 1
	var leg := VolumeLimbs.WALKER_LEGS[i]
	out.append(
		_socket(Vector3(leg.x, s.y(0.62), 0.2), Vector3(leg.y, 0.09, 0.27), Vector3.RIGHT, i)
	)
	return out


static func _socket(
	hip: Vector3, foot: Vector3, ahead: Vector3, index: int, lifted: bool = false
) -> Dictionary:
	return {"hip": hip, "foot": foot, "ahead": ahead, "index": index, "lifted": lifted}


static func _add_limb(s: VolumeSculpt, id: String, socket: Dictionary) -> void:
	match id:
		"stubby_legs":
			_add_stubby_leg(s, socket)
		"wide_paddles":
			_add_paddle(s, socket)
		"thick_legs":
			_add_thick_leg(s, socket)
		"jumping_legs":
			_add_jumping_leg(s, socket)
		"root_feet":
			_add_root_foot(s, socket)
		"climbing_hooks":
			_add_climbing_hook(s, socket)
		TOOL_HANDS:
			_add_tool_hand(s, socket)
		"fins":
			_add_fin(s, socket)
		"thin_legs":
			VolumeOlderLimbs.add_thin_leg(s, socket)
		"digging_claws":
			VolumeOlderLimbs.add_digging_claws(s, socket)
		"belly_slide":
			VolumeOlderLimbs.add_slide_runner(s, socket)
		"stilt_legs":
			VolumeOlderLimbs.add_stilt_leg(s, socket)
		"skate_fins":
			VolumeOlderLimbs.add_skate_fin(s, socket)
		"shard_feet":
			VolumeOlderLimbs.add_shard_foot(s, socket)
		"branch_arms":
			VolumeOlderLimbs.add_branch_arm(s, socket)
		"clinging_roots":
			VolumeOlderLimbs.add_clinging_roots(s, socket)
		"low_legs":
			VolumeOlderLimbs.add_low_leg(s, socket)
		"oil_feet":
			VolumeOlderLimbs.add_oil_foot(s, socket)
		"sea_strider":
			VolumeOlderLimbs.add_strider_oar(s, socket)
		"slag_fins":
			VolumeOlderLimbs.add_slag_fin(s, socket)
		"crust_feet":
			VolumeOlderLimbs.add_crust_foot(s, socket)
		"tunnel_builder":
			VolumeOlderLimbs.add_tunnel_spade(s, socket)
		"ice_hooks":
			VolumeOlderLimbs.add_ice_hooks(s, socket)
		"snow_paddles":
			VolumeOlderLimbs.add_snow_paddle(s, socket)
		_:
			_add_strong_leg(s, socket)


## Today's leg of each body, which every limb that has no drawing of its own stands on.
static func _add_strong_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var index: int = socket["index"]
	if socket["lifted"]:
		_add_arm(s, socket, 0.1, 0.06)
	elif s.is_round:
		var t: float = VolumeLimbs.round_legs(s)[index]
		VolumeLimbs.add_round_leg(s, VolumeLimbs.round_leg(s, index, t), t)
	elif s.is_coil:
		VolumeLimbs.add_coil_leg(s, VolumeLimbs.coil_legs(s)[index])
	else:
		VolumeLimbs.add_walker_leg(s, VolumeLimbs.WALKER_LEGS[index])


static func _add_fin(s: VolumeSculpt, socket: Dictionary) -> void:
	var index: int = socket["index"]
	if s.is_coil and not socket["lifted"]:
		VolumeLimbs.add_coil_fin(s, VolumeLimbs.coil_legs(s)[index])
	elif not s.is_round and not socket["lifted"] and not s.stands:
		VolumeLimbs.add_walker_fin(s, index)
	else:
		var hip: Vector3 = socket["hip"]
		var foot: Vector3 = socket["foot"]
		var ahead: Vector3 = socket["ahead"]
		var side := Vector3(-ahead.z, 0, ahead.x)
		var tips: Array[Vector3] = [
			foot + ahead * 0.1 + Vector3(0, 0.16, 0),
			foot - side * 0.18,
			foot - ahead * 0.22 + Vector3(0, 0.08, 0)
		]
		VolumeLimbs.add_fan(s, hip, tips, 0.07, 0.05, 0.014)


## An arm from the shoulder of the socket down to its hand.
static func _add_arm(s: VolumeSculpt, socket: Dictionary, start: float, end: float) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var elbow := hip.lerp(foot, 0.5) + Vector3(0.06, 0.04, 0.06)
	s.cap(hip, elbow, start, (start + end) / 2.0, s.skin, 0.07)
	s.cap(elbow, foot, (start + end) / 2.0, end, s.skin, 0.04)


## Stubby Legs: short, thick stumps, half the length of Strong Legs, with no toes. A walker's
## stumps stand on the ground: on stumps alone it sinks onto them, and beside another limb
## they reach down to the ground.
static func _add_stubby_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var end := hip.lerp(socket["foot"], 0.5)
	if s.plan == "walker" and not socket["lifted"]:
		end.y = STUMP_PAD_Y + 0.1
	s.cap(hip, end, 0.21, 0.18, s.skin, 0.1)
	s.ellipsoid(
		end + Vector3(0, -0.1, 0),
		Vector3(0.15, 0.07, 0.15),
		VolumeSculpt.mix(s.skin, s.dark, 0.3),
		0.06
	)


## Wide Paddles: broad flat oars, wider than long, on a short shaft.
static func _add_paddle(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var blade := hip.lerp(foot, 0.7) + Vector3(0, 0.02, 0)
	s.cap(hip, blade, 0.13, 0.09, s.skin, 0.07)
	var turn := atan2(ahead.z, ahead.x)
	var rim := VolumeSculpt.mix(s.skin, VolumeSculpt.ACCENT, 0.55)
	s.ellipsoid(blade, Vector3(0.24, 0.05, 0.34), rim, 0.04, VolumeSculpt.MEMBRANE, 0.0, turn)
	var side := Vector3(-ahead.z, 0, ahead.x)
	for l: float in [-0.17, 0.0, 0.17]:
		var at := blade + side * l + Vector3(0, 0.035, 0)
		s.cap(at - ahead * 0.14, at + ahead * 0.18, 0.024, 0.016, s.dark, 0.01, VolumeSculpt.HORNY)


## Thick Legs: pillars twice as thick as Strong Legs, on a flat foot.
static func _add_thick_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	if socket["lifted"]:
		_add_arm(s, socket, 0.2, 0.15)
		return
	var ankle := Vector3(hip.x + (foot.x - hip.x) * 0.3, foot.y + 0.08, foot.z)
	s.cap(hip, ankle, 0.34, 0.27, s.skin, 0.12)
	s.ellipsoid(
		Vector3(ankle.x, 0.05, ankle.z),
		Vector3(0.32, 0.06, 0.3),
		VolumeSculpt.mix(s.skin, s.dark, 0.3),
		0.05
	)


## Jumping Legs: long folded legs, the knee high above the hip, the heel far behind it and a
## long foot along the ground.
static func _add_jumping_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var knee := hip + ahead * 0.26 + Vector3(0, 0.42, 0.08)
	var heel := Vector3(foot.x, 0.16, foot.z) - ahead * 0.46
	var toe := Vector3(foot.x, 0.05, foot.z) + ahead * 0.16
	s.cap(hip, knee, 0.2, 0.1, s.skin, 0.08)
	s.cap(knee, heel, 0.1, 0.06, s.skin, 0.04)
	s.ball(knee, 0.11, VolumeSculpt.mix(s.skin, s.dark, 0.25), 0.04)
	s.cap(heel, toe, 0.065, 0.05, VolumeSculpt.mix(s.skin, s.dark, 0.3), 0.03)


## Root Feet: a leg whose foot spreads into a fan of thin roots in the ground.
static func _add_root_foot(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var base := Vector3(foot.x, 0.1, foot.z)
	s.cap(hip, base, 0.15, 0.1, s.skin, 0.08)
	var root := VolumeSculpt.mix(s.skin, ROOT, 0.7)
	for turn: float in [-1.3, -0.65, 0.0, 0.65, 1.3]:
		var way := ahead.rotated(Vector3.UP, turn)
		var tip := base + way * 0.42 + Vector3(0, -0.07, 0)
		var bend := base + way * 0.2 + Vector3(0, -0.02, 0)
		s.curve([base, bend, tip], 0.05, 0.014, root, 0.02, VolumeSculpt.HORNY, 3)


## Climbing Hooks: thin arms, each ending in one long curved hook.
static func _add_climbing_hook(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var wrist := foot + Vector3(0, 0.16, 0) + ahead * 0.04
	s.cap(hip, wrist, 0.085, 0.06, s.skin, 0.06)
	s.curve(
		[
			wrist,
			wrist + ahead * 0.16 + Vector3(0, 0.2, 0),
			wrist + ahead * 0.36 + Vector3(0, 0.08, 0),
			wrist + ahead * 0.3 + Vector3(0, -0.14, 0)
		],
		0.065,
		0.012,
		HOOK,
		0.03,
		VolumeSculpt.HORNY,
		6
	)


## Tool Hands at any rise: arms that end in open hands.
static func _add_tool_hand(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var wrist := foot + Vector3(0, 0.14, 0)
	var arm := socket.duplicate()
	arm["foot"] = wrist
	_add_arm(s, arm, 0.11, 0.065)
	VolumeLimbs.add_hand(s, wrist, Vector2(0.9, -0.3), 1.0)


## Gliding Folds: the drawing of Gliding Fins, a membrane along the flank, or on a star or a
## bell the webbing between the back limbs that are drawn. The webbing reaches the feet only
## over Strong Legs, whose feet it was drawn for; over other legs it stops at the knees, half
## way to the foot. With fewer than two legs behind, or legs drawn elsewhere, a star or a
## bell gets the flank membrane too, as there is nothing to hang a web from.
static func _add_gliding_folds(s: VolumeSculpt) -> void:
	var behind := sockets(s, "back")
	if not s.is_round or behind.size() < 2 or s.back == "" or s.back == "eight_legs":
		VolumeLimbs.add_gliding_flank(s)
		return
	var on_strong_legs := s.back == "strong_legs"
	var angles := VolumeLimbs.round_legs(s)
	var legs: Array[Array] = []
	for socket: Dictionary in behind:
		var index: int = socket["index"]
		if on_strong_legs:
			legs.append(VolumeLimbs.round_leg(s, index, angles[index]))
		else:
			var hip: Vector3 = socket["hip"]
			var knee := hip.lerp(socket["foot"], 0.5)
			legs.append([hip, knee, knee, socket["foot"]])
	VolumeLimbs.add_round_webs(s, legs, on_strong_legs)
