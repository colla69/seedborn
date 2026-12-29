## Builds the new creature of a game with three trees: the list of primitives that
## CreatureVolume draws, for every trait the creature holds on any of the four body plans.
## A port of build() of Beast in research/evolution-sketch.html. The parts live by what they
## draw in volume_trunk.gd, volume_limbs.gd, volume_senses.gd, volume_metabolism.gd,
## volume_answers.gd, for the part trees volume_part_senses.gd, volume_mouths.gd,
## volume_guts.gd and volume_energies.gd, and, for the paths of the planets,
## volume_planet_paths.gd, volume_gravity_air_paths.gd and, for each kind of sea,
## volume_sea_paths.gd.
## Before any Body trait the creature is still the drop.
##
##   var look := {"plan": "walker", "traits": ["strong_legs", "big_eyes"],
##       "thickness": 100, "length": 100, "eyes": "pair"}
##   var creature := CreatureBuild.build(look, CreatureBuild.colours(planet, "forest"))
##   var picture: Texture2D = await CreatureVolume.draw(self, creature)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeTrunk := preload("res://src/render/volume_trunk.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")
const VolumeLimbEnds := preload("res://src/render/volume_limb_ends.gd")
const VolumeSenses := preload("res://src/render/volume_senses.gd")
const VolumeMetabolism := preload("res://src/render/volume_metabolism.gd")
const VolumePlanetPaths := preload("res://src/render/volume_planet_paths.gd")
const VolumeGravityAirPaths := preload("res://src/render/volume_gravity_air_paths.gd")
const VolumeAnswers := preload("res://src/render/volume_answers.gd")
const VolumeRockPaths := preload("res://src/render/volume_rock_paths.gd")
const VolumeSeaPaths := preload("res://src/render/volume_sea_paths.gd")
const VolumeColdHeat := preload("res://src/render/volume_cold_heat.gd")
const VolumeGuts := preload("res://src/render/volume_guts.gd")
const VolumeEnergies := preload("res://src/render/volume_energies.gd")
const VolumePartSkins := preload("res://src/render/volume_part_skins.gd")
const VolumePartHeads := preload("res://src/render/volume_part_heads.gd")
const VolumePartTails := preload("res://src/render/volume_part_tails.gd")
const VolumePartSenses := preload("res://src/render/volume_part_senses.gd")
const VolumeMouths := preload("res://src/render/volume_mouths.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")

const BODY := "body"
const METABOLISM := "metabolism"
## The parts of data/part_traits.json that change how the traits are read.
const EYES := "eyes"
const HEAD := "head"
const TAIL := "tail"
## The look key of the part trees' limbs: a look that has it is read by the part trees' rules.
const LIMBS := "limbs"
const UPRIGHT_WALK := "upright_walk"
## How big each seed's eyes are against a pair.
const EYE_SCALES := {"one_big": 1.25, "pair": 1.0, "many_small": 0.8}
## The seed proportions run from 80 to 120 around this.
const NORMAL_PROPORTION := 100.0
## The traits that raise the head and so the camera.
const RAISE_HEAD: Array[String] = [
	"big_ears",
	"mind_touch",
	"long_feelers",
	"sun_sail",
	"turning_ears",
	"world_hearing",
	"joined_feelers",
	"one_mind",
	"eyestalks",
	"fan_ears",
	"feather_feelers",
	"lightning_eater",
]
const DROP_CAMERA := Vector3(0, 0.6, 1.2)
## The sketch draws on a canvas of 300×212 and the shader measures the camera by the
## height, so the square picture would show 29 % less width. The zoom grows by this much.
const SKETCH_ASPECT := 300.0 / 212.0
## How far right the camera of a walker or a coil moves, so that what these traits put
## in front of the face stays inside the picture.
const REACH_FORWARD := {
	"burning_bite": 0.48,
	"far_scent": 0.44,
	"trail_nose": 0.42,
	"echo_clicks": 0.4,
	"long_whiskers": 0.32,
	"forked_tongue": 0.12,
	"pincers": 0.07,
	"cold_breath": 0.2,
	"fire_breath": 0.2,
	"long_tusks": 0.12,
	"fire_glands": 0.12,
	"ice_breaker": 0.1,
	"long_neck": 0.3,
	"long_trunk": 0.5,
	"flower_drinker": 0.5,
	"bug_snapper": 0.42,
	"trap_leaf": 0.2,
	"star_nose": 0.12,
	"shell_cracker": 0.12,
	"rock_licker": 0.12,
	"wood_grinder": 0.12,
	"blood_drinker": 0.12,
	"metal_teeth": 0.12,
}
## How much higher Long Neck lifts the head of a coil or star whose neck is long already.
const LONGER_NECK := 0.36
## The radius of the round tip that ends a coil's raised front when it has no head.
const COIL_TIP_RADIUS := 0.24
## Where the drawings on a walker's tail and hind back start, such as Lava Whale's fin, before
## the lift. Without a tail, the frame "tail" puts this point on the back of the trunk, and
## shrinks the drawings around it by TAILLESS_SCALE, so they hold on to the body.
const TAIL_DRAWINGS_ROOT := Vector3(-0.95, 0.95, 0)
const TAILLESS_SCALE := 0.8
## Traits of the parts of the animal that draw as an answer. When both are held, the higher
## level of the two shows.
const DRAWN_AS_ANSWER := {
	"woolly_coat": "winter_down",
	"ever_fur": "deep_down",
	"spiked_shell": "thorn_shell",
}
## The skins that colour the whole skin. The one held last gives its colour.
const COLOURING_SKINS: Array[String] = [
	"winter_down", "deep_down", "woolly_coat", "ever_fur", "mirror_hide"
]
## Where the belly sits for the shader's belly colour when no frame moves it.
const BELLY_FRAME := Vector3(-0.07, 0.58, 1)


## The colours of a creature on planet: skin from the planet, ground and sky from biome.
static func colours(planet: RefCounted, biome: String) -> Dictionary:
	var palette := CreaturePalettes.for_drop(planet)
	var tones: Array = BiomePalettes.tones_of(biome, PlanetPalettes.for_planet(planet))
	var land: Array[Color] = [tones[4], tones[3], tones[2]]
	return {
		"skin": palette[CreaturePalettes.BASE],
		"belly": palette[CreaturePalettes.LIGHT],
		"dark": palette[CreaturePalettes.DARK],
		"land": land,
	}


## The creature for CreatureVolume.draw(): look holds plan, traits (path traits and
## answers by id), thickness, length and eyes; colours comes from colours().
static func build(look: Dictionary, paint: Dictionary) -> Dictionary:
	var s := sculpted(look, paint)
	var camera := DROP_CAMERA if s.plan == "drop" else _camera(s)
	var length: float = look.get("length", NORMAL_PROPORTION) / NORMAL_PROPORTION
	var thickness: float = look.get("thickness", NORMAL_PROPORTION) / NORMAL_PROPORTION
	_stretch(s.rows, length, thickness)
	camera.x *= length
	camera.z *= SKETCH_ASPECT
	s.features[11] *= length
	var places := (
		CreaturePlaces.everywhere(s.rows, camera)
		if s.plan == "drop"
		else CreaturePlaces.of_sculpt(s, camera, VolumeEnergies.hover(s), length)
	)
	return {
		"name": s.plan,
		"primitives": s.rows,
		"features": s.features,
		"energy": VolumeEnergies.shader_look(s),
		"skin": s.skin,
		"belly": s.belly,
		"dark": s.dark,
		"land": paint["land"],
		"camera": camera,
		"places": places,
	}


## The body with every part added, before the seed's proportions stretch it.
static func sculpted(look: Dictionary, paint: Dictionary) -> VolumeSculpt:
	var s := read(look)
	s.skin = VolumePartSkins.skin_colour(s, paint["skin"])
	s.belly = paint["belly"]
	s.dark = paint["dark"]
	if s.plan == "drop":
		_add_drop(s)
	else:
		_add_body(s)
	return s


## What the traits make of the body, before anything is drawn.
static func read(look: Dictionary) -> VolumeSculpt:
	var s := VolumeSculpt.new()
	var has_body := false
	var traits: Array = look.get("traits", [])
	s.limbs_apart = look.has(LIMBS)
	s.of_parts = s.limbs_apart or traits.any(_is_only_a_part_trait)
	for id: String in traits:
		if COLOURING_SKINS.has(id):
			s.last_skin = id
		var found := _trait_of(id)
		if found.is_empty():
			continue
		if s.limbs_apart and PartTraits.is_limb(id):
			continue
		if found.has("level"):
			var key: String = found["danger"] + "/" + found["tree"]
			s.answers[key] = maxi(s.answers.get(key, 0), int(found["level"]))
			continue
		if found["tree"] == BODY:
			has_body = true
		s.held[id] = true
	s.gut = _last_held(s, traits, VolumeGuts.TRAITS)
	s.energy = _last_held(s, traits, VolumeEnergies.TRAITS)
	for id: String in DRAWN_AS_ANSWER:
		if s.has(id):
			var answer := ThreeTrees.trait_by_id(DRAWN_AS_ANSWER[id])
			var key: String = answer["danger"] + "/" + answer["tree"]
			s.answers[key] = maxi(s.answers.get(key, 0), int(answer["level"]))
	if s.of_parts:
		_keep_one_eye(s, traits)
		s.has_head = _grows_part(s, HEAD)
		s.has_tail = _grows_part(s, TAIL)
	if s.limbs_apart:
		has_body = _read_limbs(s, look[LIMBS]) or has_body
	s.plan = look.get("plan", "walker") if has_body else "drop"
	s.eye_scale = EYE_SCALES.get(look.get("eyes", "pair"), 1.0)
	_shape(s)
	return s


## Whether data/part_traits.json knows the trait: a look of the part trees.
static func _is_only_a_part_trait(id: String) -> bool:
	return not PartTraits.trait_by_id(id).is_empty()


## Of the ids in among, the one held that traits names last, "" for none.
static func _last_held(s: VolumeSculpt, traits: Array, among: Array[String]) -> String:
	var last := ""
	for id: String in traits:
		if among.has(id) and s.has(id):
			last = id
	return last


## The parts of the animal the trait of data/part_traits.json grows on, or empty.
static func _parts_of_trait(id: String) -> Array:
	return PartTraits.trait_by_id(id).get("parts", [])


## Whether a held trait of data/part_traits.json grows on part.
static func _grows_part(s: VolumeSculpt, part: String) -> bool:
	return s.held.keys().any(func(id: String) -> bool: return _parts_of_trait(id).has(part))


## Of the eye traits that replace each other, only the one grown last shows.
static func _keep_one_eye(s: VolumeSculpt, traits: Array) -> void:
	for group: Array in PartTraits.swaps():
		if not _parts_of_trait(group[0]).has(EYES):
			continue
		var last := ""
		for id: String in traits:
			if group.has(id) and s.has(id):
				last = id
		for id: String in group:
			if id != last:
				s.held.erase(id)


## A trait of the part trees or, when they do not know it, an answer, or {}.
static func _trait_of(id: String) -> Dictionary:
	var found := PartTraits.trait_by_id(id)
	return found if not found.is_empty() else ThreeTrees.trait_by_id(id)


## Holds the front and the back limbs of limbs, and stands the creature up by them. Whether
## any limb grew.
static func _read_limbs(s: VolumeSculpt, limbs: Dictionary) -> bool:
	for place: String in PartTraits.LIMB_PARTS:
		var id: String = limbs.get(place, "")
		if _trait_of(id).is_empty():
			id = ""
		s.set(place, id)
		if id != "":
			s.held[id] = true
	if s.back == UPRIGHT_WALK:
		s.rise = 3 if s.front == VolumeLimbs.TOOL_HANDS else 2
	elif s.front == VolumeLimbs.KNUCKLE_WALK:
		s.rise = 1
	return s.front != "" or s.back != ""


static func _shape(s: VolumeSculpt) -> void:
	s.is_bell = s.plan == "bell"
	s.is_star = s.plan == "star"
	s.is_coil = s.plan == "coil"
	s.is_round = s.is_bell or s.is_star
	s.stands = s.plan == "walker" and s.rise > 0
	# With limbs apart the body sinks only on hind fins, so the front leaves the back as it is.
	s.has_fins = s.back == "fins" if s.limbs_apart else s.has("fins")
	s.is_lean = (
		s.has("hunter_gut")
		or VolumeGuts.NARROWING.has(s.gut)
		or VolumeEnergies.NARROWING.has(s.energy)
	)
	s.is_giant = s.has("giant_body")
	s.eight_legs = s.has("eight_legs")
	var risen_neck := s.rise > 0 and (s.is_coil or s.is_star)
	s.long_neck = risen_neck or s.has(VolumePartHeads.LONG_NECK)
	# A coil or star that stands already has the long neck; the trait grows it once more.
	var neck_more := LONGER_NECK if risen_neck and s.has(VolumePartHeads.LONG_NECK) else 0.0
	s.centre_y = (
		(1.22 if s.is_bell else 0.8) + (0.42 if s.is_round and s.long_neck else 0.0) + neck_more
	)
	if s.is_round:
		s.lift = s.centre_y - 0.72
	elif s.is_coil or s.has_fins or VolumeLimbEnds.sinks_on_stumps(s):
		s.lift = -0.2
	s.head_scale = 1.38 if s.is_round else (0.86 if s.is_giant else 1.0)
	if s.is_round:
		s.head = Vector3(0, s.centre_y, 0)
	elif s.stands:
		s.head = Vector3(0.17, 2.08, 0) if s.rise > 1 else Vector3(0.72, 1.46, 0)
	elif s.is_coil:
		s.head = Vector3(0.72, s.y(1.95 if s.long_neck else 1.5) + neck_more, 0)
	else:
		s.head = Vector3(0.78, s.y(1.2), 0)
	s.head = VolumePartHeads.stretched_head(s)
	if not s.has_head:
		_move_head_to_front(s)
	s.frames = _frames(s)


## Without a head, what sits on the head sits on the front: the front end of a walker's trunk,
## or the round tip of a coil's raised front.
static func _move_head_to_front(s: VolumeSculpt) -> void:
	if s.is_round:
		return
	if s.is_coil:
		s.head_scale = COIL_TIP_RADIUS / VolumeSculpt.HEAD_RADIUS
		return
	var line := VolumeTrunk.trunk_line(s)
	s.head = line["front"]
	s.head_scale = line["front_radius"] / VolumeSculpt.HEAD_RADIUS


## Where the parts drawn for a walker go on the other bodies.
static func _frames(s: VolumeSculpt) -> Dictionary:
	var cy := s.centre_y
	if s.is_round:
		var belly_to := (
			Vector3(-0.2, cy + 0.02, 0.45) if s.is_bell else Vector3(0.12, cy - 0.25, 0.36)
		)
		return {
			"back": s.frame(Vector3(-0.08, s.y(0.86), 0), Vector3(0, cy + 0.2, 0), 0.74),
			"arms": s.frame(Vector3(0.44, s.y(0.74), 0.26), Vector3(0.3, cy - 0.12, 0.3), 0.85),
			"belly":
			s.frame(Vector3(-0.06, s.y(0.58), 0.33), belly_to, 0.55 if s.is_bell else 0.52),
			"tail": s.frame(Vector3(-0.6, s.y(0.8), 0), Vector3(-0.36, cy - 0.1, 0), 0.8),
			"low": s.frame(Vector3(-0.05, s.y(0.52), 0), Vector3(0, cy - 0.16, 0), 0.95),
		}
	if s.is_coil:
		return {"arms": s.frame(Vector3(0.44, s.y(0.74), 0.26), Vector3(0.44, s.y(1), 0.2), 0.8)}
	if s.stands and s.rise > 1:
		return {
			"back": s.frame(Vector3(-0.08, 0.86, 0), Vector3(-0.14, 1.42, 0), 0.7),
			"belly": s.frame(Vector3(-0.06, 0.58, 0.33), Vector3(0.05, 1.2, 0.25), 0.68),
			"tail": s.frame(Vector3(-0.6, 0.8, 0), Vector3(-0.24, 0.98, 0), 0.7),
			"arms": s.frame(Vector3(0.44, 0.74, 0.26), Vector3(0.1, 1.52, 0.24), 0.75),
			"low": s.frame(Vector3(-0.05, 0.52, 0), Vector3(0.02, 1.1, 0), 0.7),
		}
	if s.stands:
		return {
			"back": s.frame(Vector3(-0.08, 0.86, 0), Vector3(-0.1, 1.02, 0), 0.9),
			"tail": s.frame(Vector3(-0.6, 0.8, 0), Vector3(-0.5, 0.7, 0), 0.6),
		}
	if not VolumeTrunk.shows_tail(s):
		# What grows on the tail sits on the back of the trunk while there is no tail.
		var root := TAIL_DRAWINGS_ROOT + Vector3(0, s.lift, 0)
		return {"tail": s.frame(root, VolumeTrunk.trunk_back(s), TAILLESS_SCALE)}
	return {}


static func _add_body(s: VolumeSculpt) -> void:
	var start := s.rows.size()
	VolumeTrunk.add_trunk(s)
	s.part_rows["trunk"] = s.rows.slice(start)
	start = s.rows.size()
	VolumeTrunk.add_head(s)
	s.part_rows["head"] = s.rows.slice(start)
	start = s.rows.size()
	VolumeTrunk.add_tail(s)
	s.part_rows["tail"] = s.rows.slice(start)
	if s.limbs_apart:
		VolumeLimbEnds.add_limbs(s)
	else:
		VolumeLimbs.add_legs(s)
	VolumeLimbs.add_arms(s)
	var top := VolumeAnswers.back_top(s)
	VolumeAnswers.add_answers(s, VolumeTrunk.tail_end(s))
	VolumeLimbs.add_back(s, top)
	VolumeMetabolism.add_metabolism(s, top)
	VolumeRockPaths.add_rock_paths(s, top)
	VolumeSenses.add_senses(s)
	VolumePartSenses.add_senses(s)
	VolumeMouths.add_mouths(s, top)
	VolumeColdHeat.add_parts(s)
	VolumePlanetPaths.add_paths(s, top)
	VolumeGravityAirPaths.add_paths(s, top)
	VolumeSeaPaths.add_sea_paths(s)
	VolumeGuts.add_gut(s)
	VolumeEnergies.add_energy(s, top)
	VolumePartSkins.add_skins(s)
	VolumePartHeads.add_parts(s)
	VolumePartTails.add_tail(s)
	_set_features(s)
	_raise(s, VolumeEnergies.hover(s))


## Lifts every part by height off the ground, and the shader's skin patterns with them.
static func _raise(s: VolumeSculpt, height: float) -> void:
	if height == 0.0:
		return
	for row: Array in s.rows:
		var shape: int = row[0]
		row[5] += height
		if shape == VolumeSculpt.CAPSULE or shape == VolumeSculpt.TRIANGLE:
			row[9] += height
		if shape == VolumeSculpt.TRIANGLE:
			row[13] += height
		elif shape == VolumeSculpt.DOME:
			# A dome keeps its cut height in point C's x.
			row[12] += height
	s.features[10] += height


## What covers the whole skin, read by the shader.
static func _set_features(s: VolumeSculpt) -> void:
	var f := s.features
	f[0] = 1.0 if s.has("hunter_gut") else 0.0
	f[1] = 1.0 if s.has("sun_skin") else 0.0
	f[2] = 1.0 if s.has("blood_rush") else 0.0
	f[3] = 1.0 if s.has("glow_veins") else 0.0
	f[4] = s.answer("cold", BODY)
	f[5] = 1.0 if s.answer("heat", BODY) > 0 else 0.0
	f[6] = 1.0 if s.has("ageless_blood") else 0.0
	f[7] = maxf(s.answer("cold", METABOLISM), VolumeEnergies.warmth(s))
	f[9] = 1.0 if s.is_giant else 0.0
	f[10] = s.lift
	var belly: Dictionary = s.frames.get("belly", {})
	var belly_frame := BELLY_FRAME
	if not belly.is_empty():
		var to: Vector3 = belly["to"]
		belly_frame = Vector3(to.x, to.y - s.lift, belly["scale"])
	f[11] = belly_frame.x
	f[12] = belly_frame.y
	f[13] = belly_frame.z
	f[14] = 1.0 if VolumePartSkins.mirror_shows(s) else 0.0


static func _camera(s: VolumeSculpt) -> Vector3:
	var zoom := 1.42
	var cy := 0.8
	var cx := -0.02
	if s.is_coil:
		zoom = 1.72
		cx = -0.28
	elif s.is_star:
		zoom = 1.6
		cy = 0.68
		cx = 0.0
	elif s.is_bell:
		zoom = 1.5
		cy = 0.88
		cx = 0.0
	if s.long_neck:
		zoom += 0.38
		cy += 0.2 if s.is_coil else 0.3
	if _raises_head(s):
		zoom += 0.36 if s.is_round else 0.28
		cy += 0.2 if s.is_round else 0.14
	if s.has("sky_wings"):
		zoom += 0.42
		cy += 0.26
	if s.stands and s.rise > 1:
		zoom += 0.62
		cy += 0.36
		cx = 0.16 if s.rise > 2 else 0.04
	elif s.stands:
		zoom += 0.2
		cy += 0.08
	elif s.rise > 0:
		zoom += 0.05
	if s.has("great_horns"):
		zoom += 0.46
		cy += 0.3
		cx += 0.06
	if s.has("twin_humps") or s.has("quills"):
		zoom += 0.14
		cy += 0.08
	if VolumePartTails.draws_tail(s):
		zoom += 0.5
		cy += 0.15
		cx -= 0.3
	if s.has("sting_tail"):
		zoom += 0.35
		cy += 0.16
		cx -= 0.1
	var rock := VolumeRockPaths.camera_lift(s)
	zoom += rock.x
	cy += rock.y
	if s.eight_legs:
		zoom += 0.2
		cx = 0.0
	if s.has("pincers") or s.has("sucker_arms"):
		zoom += 0.12
		cx += 0.12
	if s.has("long_tusks") or s.has("cold_breath") or s.has("fire_breath"):
		zoom += 0.16
	if not s.is_round:
		var shift := 0.0
		for id: String in REACH_FORWARD:
			if _holds(s, id):
				shift = maxf(shift, REACH_FORWARD[id])
		cx += shift
	var room := VolumeGravityAirPaths.camera_room(s) + VolumeEnergies.camera_room(s)
	return Vector3(cx, cy + room.y, zoom + room.x)


## Whether s holds the trait or the answer of that id.
static func _holds(s: VolumeSculpt, id: String) -> bool:
	var found := ThreeTrees.trait_by_id(id)
	if found.has("level"):
		return s.answer(found["danger"], found["tree"]) >= int(found["level"])
	return s.has(id)


static func _raises_head(s: VolumeSculpt) -> bool:
	for id: String in RAISE_HEAD:
		if s.has(id):
			return true
	return s.answer("heat", BODY) > 1 or s.answer("storm", "senses") == 1


## The drop, before any Body trait: a round body that narrows to a tip.
static func _add_drop(s: VolumeSculpt) -> void:
	s.ellipsoid(Vector3(0, 0.45, 0), Vector3(0.42, 0.4, 0.42), s.skin, 0.1)
	s.cap(Vector3(0, 0.62, 0), Vector3(-0.08, 1.02, 0), 0.3, 0.04, s.skin, 0.12)
	s.ellipsoid(Vector3(0.12, 0.36, 0.2), Vector3(0.2, 0.16, 0.18), s.belly, 0.1)
	s.features[11] = BELLY_FRAME.x
	s.features[12] = BELLY_FRAME.y
	s.features[13] = BELLY_FRAME.z


## The seed's proportions: length stretches the body along x, thickness the radii.
static func _stretch(rows: Array, length: float, thickness: float) -> void:
	for row: Array in rows:
		var shape: int = row[0]
		row[4] *= length
		if shape == VolumeSculpt.CAPSULE or shape == VolumeSculpt.TRIANGLE:
			row[8] *= length
		if shape == VolumeSculpt.TRIANGLE:
			row[12] *= length
		if shape == VolumeSculpt.CAPSULE:
			row[3] *= thickness
			row[7] *= thickness
		elif shape == VolumeSculpt.ELLIPSOID or shape == VolumeSculpt.DOME:
			for i: int in range(8, 11):
				row[i] *= thickness
