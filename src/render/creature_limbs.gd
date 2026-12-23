## The drawers of the Body parts that grow from the legs place, such as legs, claws or
## tentacles. Each is a drawer as creature_body_parts.gd describes, and draws at every
## spot of places["legs"].
extends RefCounted

const Kit := preload("res://src/render/creature_part_kit.gd")

const LIMBS := "legs"


## Spindly legs that gain knees and toes.
static func legs(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var knots := Kit.limb_knots(
			spot, painter.limb_reach(spot), size, ceili(tier / 2.0), size * 0.8
		)
		var foot := Kit.end(knots)
		Kit.add_toes(
			painter, shapes, foot, Kit.start(knots), size, 1 + tier, Kit.fin_tones(palette, far)
		)
		Kit.paint(painter, shapes, painter.tube_outline(knots), Kit.skin_tones(palette, far))
		if tier >= 3:
			Kit.knobs(shapes, knots, size * 0.45, Kit.skin_tones(palette, far)[0])


## Legs with hooked claws on the ground, one more claw each tier.
static func claws(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size, 1, size * 0.8)
		var foot := Kit.end(knots)
		var side := Kit.ahead(Kit.start(knots), foot)
		var count := 1 + tier
		for i: int in count:
			var base := foot + Vector2(side * size * 0.55 * (i - (count - 1) / 2.0), 0)
			Kit.paint(painter, shapes, Kit.hook(base, size / 12.0, side), Kit.claw_tones(far))
		Kit.paint(painter, shapes, painter.tube_outline(knots), Kit.skin_tones(palette, far))


## Arms with elbows and a hand whose fingers grow in number.
static func arms(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var tones := Kit.skin_tones(palette, far)
		var knots := Kit.limb_knots(
			spot, painter.limb_reach(spot), size * 0.85, 1 + floori(tier / 2.0), size
		)
		Kit.paint(painter, shapes, painter.tube_outline(knots), tones)
		var hand := Kit.end(knots)
		var along := (hand - Vector2(knots[-2].x, knots[-2].y)).angle()
		var fingers := 1 + tier
		for i: int in fingers:
			var angle := along + 1.4 * (i - (fingers - 1) / 2.0) / fingers
			var tip := hand + Vector2.from_angle(angle) * size * 0.9
			shapes.add_stroke(PackedVector2Array([hand, tip]), tones[2], size * 0.32)
		shapes.add_disc(hand, size * 0.5, tones[1], tones[2])


## Legs whose feet send roots into the ground, which branch from Tier 3.
static func root_feet(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var tones := Kit.skin_tones(palette, far)
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size, 1, size * 0.6)
		var foot := Kit.end(knots)
		var count := 2 * tier
		for i: int in count:
			var angle := PI / 2 + 2.2 * (i - (count - 1) / 2.0) / count
			var tip := foot + Vector2.from_angle(angle) * size * (1.1 + 0.35 * (i % 2))
			var bend := foot.lerp(tip, 0.5) + Vector2(size * 0.2, 0)
			var root: PackedVector2Array = painter.curve(foot, bend, tip)
			shapes.add_stroke(root, tones[2], maxf(1.2, size * 0.2))
			if tier >= 3:
				var twig := root[3] + Vector2.from_angle(angle + 0.7) * size * 0.45
				shapes.add_stroke(PackedVector2Array([root[3], twig]), tones[2], 1.2)
		Kit.paint(painter, shapes, painter.tube_outline(knots), tones)


## A row of short legs at each spot, one more leg each tier.
static func limb_pair(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		for i: int in tier:
			var shifted := spot.duplicate()
			shifted["at"] = spot["at"] + Vector2(size * 1.2 * (i - (tier - 1) / 2.0), 0)
			var knots := Kit.limb_knots(
				shifted, painter.limb_reach(shifted), size * 0.6, 1, size * 0.4
			)
			Kit.paint(painter, shapes, painter.tube_outline(knots), Kit.skin_tones(palette, far))
			shapes.add_disc(
				Kit.end(knots), size * 0.4, Kit.fin_tones(palette, far)[0], palette["dark"]
			)


## Wavy tentacles, with more waves each tier, sucker dots from Tier 4 and a curled tip at
## Tier 5.
static func tentacles(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var tones := Kit.skin_tones(palette, far)
		var root: Vector2 = spot["at"]
		var along := Vector2.from_angle(spot["dir"])
		var length: float = painter.limb_reach(spot)
		var count := 2 + tier
		var knots: Array[Vector3] = []
		for k: int in count + 1:
			var t := float(k) / count
			var sway := size * 0.8 * sin(t * PI * (1 + tier) / 2.0)
			var point := root + along * length * t + along.orthogonal() * sway
			knots.append(Vector3(point.x, point.y, size * lerpf(0.9, 0.2, t)))
		Kit.paint(painter, shapes, painter.tube_outline(knots), tones)
		if tier >= 4:
			for k: int in range(1, count):
				var dot := Vector2(knots[k].x, knots[k].y)
				shapes.add_disc(dot, knots[k].z * 0.35, tones[0], tones[1])
		if tier >= 5:
			var tip := Kit.end(knots)
			var curl: PackedVector2Array = painter.curve(
				tip, tip + along.orthogonal() * size, tip - along * size * 0.5
			)
			shapes.add_stroke(curl, tones[1], maxf(1.5, size * 0.25))


## Legs that end in a hook, with one more barb each tier above the first.
static func hooks(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size * 0.85, 1, size * 0.7)
		var root := Kit.start(knots)
		var foot := Kit.end(knots)
		var side := Kit.ahead(root, foot)
		Kit.paint(painter, shapes, painter.tube_outline(knots), Kit.skin_tones(palette, far))
		Kit.paint(painter, shapes, Kit.hook(foot, size / 8.0, side), Kit.claw_tones(far))
		for i: int in tier - 1:
			var base := root.lerp(foot, 0.35 + 0.12 * i)
			var barb := PackedVector2Array(
				[
					base + Vector2(0, -size * 0.25),
					base + Vector2(-side * size * 0.75, size * 0.1),
					base + Vector2(0, size * 0.25)
				]
			)
			shapes.add_polygon(barb, Kit.flat_colors(barb.size(), Kit.CLAW[1]))


## Limbs lined with cups, one more each tier, and a broad cup at the end.
static func suckers(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var tones := Kit.skin_tones(palette, far)
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size * 0.85, 2, size * 0.6)
		Kit.paint(painter, shapes, painter.tube_outline(knots), tones)
		var root := Kit.start(knots)
		var foot := Kit.end(knots)
		for i: int in tier:
			var cup := root.lerp(foot, 0.4 + 0.55 * i / maxf(tier - 1, 1))
			shapes.add_disc(cup, size * 0.3, tones[2], tones[1])
			shapes.add_disc(cup, size * 0.15, tones[0], tones[0])
		shapes.add_disc(foot, size * 0.6, tones[2], tones[1])


## Flat paddles swept back, with one more bone each tier.
static func flippers(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var root: Vector2 = spot["at"]
		var length := minf(painter.limb_reach(spot), size * 4.5)
		var along := Vector2.from_angle(float(spot["dir"]) + 0.5)
		var across := along.orthogonal() * size * 1.3
		var tip := root + along * length
		var outline: PackedVector2Array = painter.curve(
			root, root + along * length * 0.5 + across, tip
		)
		outline.append_array(
			painter.curve(tip, root + along * length * 0.6 - across * 0.7, root).slice(1, -1)
		)
		var tones := Kit.fin_tones(palette, far)
		Kit.paint(painter, shapes, outline, tones)
		for i: int in tier:
			var t := (i + 1.0) / (tier + 1.0)
			var end := tip + across * (t - 0.5) * 0.8
			var bone := PackedVector2Array([root.lerp(end, 0.15), root.lerp(end, 0.85)])
			shapes.add_stroke(bone, Color(tones[2], Kit.LINE_ALPHA), 1.6)


## Thin stilts that zigzag down, one more joint each tier, with a knob on each joint.
static func stilts(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var tones := Kit.skin_tones(palette, far)
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size * 0.4, tier, size * 1.2)
		Kit.paint(painter, shapes, painter.tube_outline(knots), tones)
		Kit.knobs(shapes, knots, size * 0.32, tones[0])
		var foot := Kit.end(knots)
		var toe := PackedVector2Array(
			[foot + Vector2(-size * 0.6, 0), foot + Vector2(size * 0.6, 0)]
		)
		shapes.add_stroke(toe, tones[2], maxf(1.5, size * 0.25))


## Limbs that end in a pincer, with saw teeth from Tier 2.
static func pincers(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	for spot: Dictionary in places[LIMBS]:
		var shapes := Kit.layer(spot, behind, front)
		var far: bool = spot["far"]
		var size: float = spot["size"]
		var knots := Kit.limb_knots(spot, painter.limb_reach(spot), size * 0.85, 1, size * 0.7)
		var foot := Kit.end(knots)
		var side := Kit.ahead(Kit.start(knots), foot)
		var tones := Kit.shell_tones(palette, far)
		Kit.paint(painter, shapes, painter.tube_outline(knots), Kit.skin_tones(palette, far))
		var upper := Kit.hook(foot + Vector2(0, -size * 0.3), size / 9.0, side)
		var lower := Kit.mirrored(Kit.hook(foot + Vector2(0, size * 0.3), size / 9.0, side), foot.y)
		Kit.paint(painter, shapes, upper, tones)
		Kit.paint(painter, shapes, lower, tones)
		for i: int in tier - 1:
			var tooth := foot + Vector2(side * size * (0.3 + 0.22 * i), -size * 0.15)
			var tri := PackedVector2Array(
				[
					tooth,
					tooth + Vector2(side * size * 0.14, size * 0.3),
					tooth + Vector2(side * size * 0.28, 0)
				]
			)
			shapes.add_polygon(tri, Kit.flat_colors(tri.size(), Kit.CLAW[0]))
