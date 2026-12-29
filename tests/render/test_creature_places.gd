## Where CreaturePlaces finds each part of the creature in its picture.
extends "res://tests/test_case.gd"

const Build := preload("res://tests/render/test_creature_build.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

const PROPORTIONS: Array[int] = [80, 100, 120]
const FIRST_BODY := "strong_legs"
## The share of the picture the centre of the head place may lie from the head. With a head,
## the coil's head place holds its long curved neck, so its centre lies 0.11 off.
const HEAD_REACH := 0.12


func _creature(plan: String, traits: Array, length: int = 100, thickness: int = 100) -> Dictionary:
	var look := Build._look(plan, traits)
	look["length"] = length
	look["thickness"] = thickness
	return CreatureBuild.build(look, Build.PAINT)


func _parts() -> Array[String]:
	var parts: Array[String] = [CreaturePlaces.ANIMAL]
	for tree: String in PartTraits.trees():
		parts.append_array(PartTraits.parts_of(tree))
	return parts


func test_every_part_has_a_place_on_the_animal() -> void:
	var parts := _parts()
	assert_eq(parts.size(), 15, "14 parts and the animal")
	var wrong: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for length: int in PROPORTIONS:
			for thickness: int in PROPORTIONS:
				for traits: Array in [[FIRST_BODY], [], [FIRST_BODY, "neck_frill", "fat_tail"]]:
					var creature := _creature(plan, traits, length, thickness)
					var places: Dictionary = creature["places"]
					var animal: Rect2 = places[CreaturePlaces.ANIMAL]
					for part: String in parts:
						var place: Rect2 = places.get(part, Rect2())
						if not place.has_area() or not place.intersects(animal):
							wrong.append("%s %d/%d %s %s" % [plan, length, thickness, part, place])
	assert_eq(wrong, [] as Array[String], "every place has a size and lies on the animal")


func test_the_head_place_is_around_the_head() -> void:
	for plan: String in CreatureForm.PLANS:
		for traits: Array in [[FIRST_BODY], [FIRST_BODY, "neck_frill"]]:
			var creature := _creature(plan, traits)
			var sculpt := CreatureBuild.sculpted(Build._look(plan, traits), Build.PAINT)
			var head := CreaturePlaces.project(sculpt.head, creature["camera"])
			var place: Rect2 = creature["places"]["head"]
			var off := place.get_center().distance_to(head)
			assert_true(
				off < HEAD_REACH, "%s %s: the head place lies %.2f off" % [plan, traits, off]
			)


func test_the_front_lies_right_of_the_back() -> void:
	for plan: String in ["walker", "coil"]:
		var places: Dictionary = _creature(plan, [FIRST_BODY])["places"]
		var front: Rect2 = places["front"]
		var back: Rect2 = places["back"]
		assert_true(front.get_center().x > back.get_center().x, plan)


func test_a_trait_lies_where_it_grows() -> void:
	var plain := _creature("walker", [FIRST_BODY])
	var feet := _creature("walker", [FIRST_BODY, "listening_feet"])
	var heard := CreaturePlaces.of_trait(plain, feet, "ears")
	var animal: Rect2 = feet["places"][CreaturePlaces.ANIMAL]
	assert_true(heard.get_center().y > animal.get_center().y, "Listening Feet sit low")
	for plan: String in CreatureForm.PLANS:
		var without := _creature(plan, [FIRST_BODY])
		var eyed := _creature(plan, [FIRST_BODY, "big_eyes"])
		var eyes := CreaturePlaces.of_trait(without, eyed, "eyes")
		assert_true(eyes.intersects(eyed["places"]["head"]), "%s: Big Eyes on the head" % plan)


## A trait that draws nothing new, or that moves the whole body, shows on its part. Upright
## Walk moves the whole body of a walker and a star; a coil and a bell only raise their front,
## which is where it shows.
func test_a_trait_without_a_drawing_of_its_own_gives_its_part() -> void:
	for plan: String in CreatureForm.PLANS:
		var without := _creature(plan, [FIRST_BODY])
		var cases := {"woolly_coat": "skin", "sun_skin": "skin"}
		if plan == "walker" or plan == "star":
			cases["upright_walk"] = "back"
		for id: String in cases:
			var wearing := _creature(plan, [FIRST_BODY, id])
			var part: String = cases[id]
			assert_eq(
				CreaturePlaces.of_trait(without, wearing, part),
				wearing["places"][part],
				"%s on a %s" % [id, plan]
			)


## Giant Body draws nothing new on a star, and a star's skin has no place of its own.
func test_a_trait_that_draws_nothing_on_a_part_without_place_shows_on_the_animal() -> void:
	var without := _creature("star", [FIRST_BODY])
	var wearing := _creature("star", [FIRST_BODY, "giant_body"])
	assert_eq(
		CreaturePlaces.of_trait(without, wearing, "skin"), wearing["places"][CreaturePlaces.ANIMAL]
	)


func test_every_part_trait_gives_a_place() -> void:
	var wrong: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		var without := _creature(plan, [FIRST_BODY])
		for entry: Dictionary in PartTraits.all():
			var id: String = entry["id"]
			var traits: Array = [FIRST_BODY] if id == FIRST_BODY else [FIRST_BODY, id]
			var place := CreaturePlaces.of_trait(
				without, _creature(plan, traits), entry["parts"][0]
			)
			if not place.has_area() or not (place.position.is_finite() and place.size.is_finite()):
				wrong.append("%s/%s %s" % [plan, id, place])
	assert_eq(wrong, [] as Array[String], "every trait has a finite place with a size")
