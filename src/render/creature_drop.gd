## The drop's outline and what floats inside it, for CreaturePainter.
##
##   var outline := CreatureDrop.ring(centre, rx, ry, CreaturePainter.DROPS["round"], 1.0)
##   CreatureDrop.contents(painter, shapes, "beads", palette, centre, rx, ry, shape)
extends RefCounted

const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

const POINTS := 90


## What floats inside the drop, by kind: beads, rings, threads or sparks. painter gives
## the curves.
static func contents(
	painter: RefCounted,
	shapes: RefCounted,
	kind: String,
	tones: Dictionary,
	centre: Vector2,
	rx: float,
	ry: float,
	shape: Dictionary
) -> void:
	var light: Color = tones[CreaturePalettes.LIGHT]
	var glow: Color = tones[CreaturePalettes.GLOW]
	match kind:
		"beads":
			var rng := SeedRng.new(SeedRng.derive(9, "creature_beads"))
			for i: int in 16:
				var bead_at := point(centre, rx, ry, shape, i * 2.4, 0.5 + _fraction(rng) * 0.32)
				var radius := 2.0 + _fraction(rng) * 3.0
				shapes.add_disc(bead_at, radius, Color(light, 0.85), Color(light, 0.85))
		"rings":
			for scale: float in [0.42, 0.6, 0.78]:
				var circle := ring(centre, rx, ry, shape, scale)
				circle.append(circle[0])
				shapes.add_stroke(circle, Color(light, 0.6), 2.6)
		"threads":
			for i: int in 9:
				var angle := i * TAU / 9.0
				var bend := point(centre, rx, ry, shape, angle + 0.35, 0.5)
				var tip := point(centre, rx, ry, shape, angle, 0.86)
				shapes.add_stroke(painter.curve(centre, bend, tip), Color(glow, 0.7), 2.4)
		_:
			for i: int in 5:
				var angle := (i * TAU - PI / 2) / 5.0
				var spark := point(centre, rx, ry, shape, angle, 0.62)
				shapes.add_disc(spark, 10.0, Color(glow, 0.75), Color(glow, 0.0))
				shapes.add_disc(spark, 4.0, light, light)


## The outline of the drop, scaled by scale toward the centre.
static func ring(
	centre: Vector2, rx: float, ry: float, shape: Dictionary, scale: float
) -> PackedVector2Array:
	var found := PackedVector2Array()
	for i: int in POINTS:
		found.append(point(centre, rx, ry, shape, i * TAU / POINTS, scale))
	return found


## The point at angle t on the drop's outline, scaled by scale toward the centre; the lower
## half is flatter, as a drop sitting on the ground.
static func point(
	centre: Vector2, rx: float, ry: float, shape: Dictionary, t: float, scale: float
) -> Vector2:
	var reach := (
		scale * (1.0 + float(shape["amp"]) * cos(int(shape["lobes"]) * t + float(shape["turn"])))
	)
	var down := sin(t)
	var squash := 0.8 if down > 0 else 1.0
	return centre + Vector2(cos(t) * rx * reach, down * ry * reach * squash)


static func _fraction(rng: SeedRng) -> float:
	return rng.next_int(1000) / 1000.0
