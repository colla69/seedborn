## The energies of the part trees (data/part_traits.json), drawn as glow, veins and colour
## over the whole body. Most colour the skin in creature_volume.gdshader through its uniform
## energy; a few add parts, such as the lights of Stored Light or the flowers of Bloom.
## CreatureBuild.read() names the energy in VolumeSculpt.energy.
##
##   VolumeEnergies.add_energy(sculpt, top)
##   var look := VolumeEnergies.shader_look(sculpt)  # the shader's uniform energy
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

## The energies drawn here. A look that holds several shows the one grown last.
const TRAITS: Array[String] = [
	"hot_blood",
	"basking_blood",
	"stored_light",
	"gas_float",
	"long_chase",
	"poison_blood",
	"acid_spit",
	"winter_sleep",
	"metal_body",
	"furnace_heart",
	"glowing_body",
	"bloom",
]
## The number the shader's uniform energy gets for the energies it paints on the skin. The
## shader reads the same numbers.
const SHADER_LOOK := {
	"basking_blood": 1,
	"long_chase": 2,
	"poison_blood": 3,
	"winter_sleep": 4,
	"metal_body": 5,
	"furnace_heart": 6,
	"glowing_body": 7,
}
## Energies that narrow the trunk, as Hunter Gut does.
const NARROWING: Array[String] = ["long_chase"]
## Hot Blood looks like the answer Quick Warmth: the shader's warm glow of level 1.
const WARM_LEVEL := 1.0
## How high Gas Float lifts the body off the ground.
const FLOAT_HEIGHT := 0.3

const LIGHT := Color("ffdc38")
const SAC := Color("f4d8e6")
const GLAND := Color("8ccf2f")
const GLAND_PORE := Color("3f6a12")
const HEART := Color("ff7a1f")
const PETAL := Color("ff8ab4")
const PETAL_HEART := Color("ffd23f")
const PETALS := 5
const FLOWERS: Array[float] = [0.24, -0.08, -0.4]


static func add_energy(s: VolumeSculpt, top: float) -> void:
	match s.energy:
		"stored_light":
			_add_lights(s, top)
		"gas_float":
			_add_sacs(s, top)
		"acid_spit":
			_add_glands(s)
		"winter_sleep":
			_add_round_body(s)
		"furnace_heart":
			_add_heart(s)
		"bloom":
			_add_flowers(s, top)
	s.use("")


## The shader's number for the energy that colours the skin, 0 for none.
static func shader_look(s: VolumeSculpt) -> int:
	return SHADER_LOOK.get(s.energy, 0)


## The warm glow of the shader's F[7] that the energy gives, 0 for none.
static func warmth(s: VolumeSculpt) -> float:
	return WARM_LEVEL if s.energy == "hot_blood" else 0.0


## How far the energy lifts the whole body off the ground.
static func hover(s: VolumeSculpt) -> float:
	return FLOAT_HEIGHT if s.energy == "gas_float" else 0.0


## How much more the camera must zoom out (x) and rise (y) to keep the energy in the picture.
static func camera_room(s: VolumeSculpt) -> Vector2:
	if s.energy == "gas_float":
		return Vector2(0.34, FLOAT_HEIGHT * 0.75)
	if s.energy == "bloom" or s.energy == "stored_light":
		return Vector2(0.06, 0.04)
	return Vector2.ZERO


## Five round yellow lights in a row along the back.
static func _add_lights(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	for i: int in 5:
		var x := 0.3 - i * 0.17
		s.ball(Vector3(x, s.y(top - 0.02 + x * 0.08), 0), 0.08, LIGHT, 0.02, VolumeSculpt.GLOWING)
		s.halo_last(0.5)


## Two round sacs of gas on the back.
static func _add_sacs(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	s.ball(Vector3(0.1, s.y(top + 0.1), 0), 0.19, SAC, 0.06, VolumeSculpt.MEMBRANE)
	s.ball(Vector3(-0.3, s.y(top + 0.06), 0), 0.16, SAC, 0.06, VolumeSculpt.MEMBRANE)


## Two swollen green glands at the cheeks, each with a dark pore.
static func _add_glands(s: VolumeSculpt) -> void:
	if s.is_round:
		var widen := 1.1 if s.is_bell else 1.0
		for around: float in [0.18, 1.52]:
			var at := s.on_sphere(around, -0.04, 1.04 * widen)
			s.ball(at, 0.12, GLAND, 0.04, VolumeSculpt.WET)
			s.ball(s.on_sphere(around, -0.04, 1.3 * widen), 0.03, GLAND_PORE, 0.01)
		return
	var hs := s.head_scale
	s.ball(s.on_head(0.1, -0.13, 0.25), 0.11 * hs, GLAND, 0.04, VolumeSculpt.WET)
	s.ball(s.on_head(0.13, -0.15, 0.35), 0.026 * hs, GLAND_PORE, 0.01)


## A round, fat body around the trunk, which the shader paints pale and frosted.
static func _add_round_body(s: VolumeSculpt) -> void:
	var r := VolumeSculpt.BODY_RADIUS
	if s.is_round:
		var grow := 1.25 if s.is_bell else 1.12
		s.ellipsoid(Vector3(0, s.centre_y, 0), Vector3(r, r, r) * grow, s.skin, 0.1)
	elif s.stands and s.rise > 1:
		s.ellipsoid(Vector3(0.05, 1.2, 0), Vector3(0.38, 0.44, 0.4), s.skin, 0.12)
	elif s.stands:
		s.ellipsoid(Vector3(-0.08, 0.88, 0), Vector3(0.5, 0.42, 0.44), s.skin, 0.12)
	else:
		s.ellipsoid(Vector3(-0.06, s.y(0.72), 0), Vector3(0.58, 0.44, 0.46), s.skin, 0.12)


## A strong orange glow in the chest.
static func _add_heart(s: VolumeSculpt) -> void:
	s.use("arms")
	# Off the middle, so the shader's mirror shows the glow on both sides of the chest.
	s.ball(Vector3(0.44, s.y(0.62), 0.2), 0.15, HEART, 0.06, VolumeSculpt.GLOWING)
	s.halo_last(1.8)


## Six open flowers on the back: three on each side of the spine.
static func _add_flowers(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	for x: float in FLOWERS:
		var centre := Vector3(x, s.y(top - 0.05), 0.15)
		for k: int in PETALS:
			var turn := k * TAU / PETALS
			var out := Vector3(cos(turn), 0, sin(turn)) * 0.07
			s.ellipsoid(
				centre + out,
				Vector3(0.075, 0.022, 0.042),
				PETAL,
				0.01,
				VolumeSculpt.MEMBRANE,
				0.0,
				turn
			)
		s.ball(centre + Vector3(0, 0.02, 0), 0.04, PETAL_HEART, 0.01)
