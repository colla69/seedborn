## Niche: the three highest stats, and whether two kinds of life are neighbours.
extends "res://tests/test_case.gd"

const Niche := preload("res://src/game/niche.gd")


func test_of_takes_the_three_highest_stats() -> void:
	var stats := {"fertility": 1, "strength": 9, "stealth": 7, "cunning": 8, "speed": 2}
	assert_eq(Niche.of(stats), ["strength", "cunning", "stealth"] as Array[String])


func test_of_breaks_a_tie_by_the_order_of_the_stats_file() -> void:
	var stats := {"cunning": 5, "speed": 5, "senses": 5, "hardiness": 5, "fertility": 3}
	assert_eq(Niche.of(stats), ["senses", "speed", "hardiness"] as Array[String])


func test_of_with_all_stats_equal_takes_the_first_three() -> void:
	assert_eq(Niche.of({}), ["fertility", "strength", "toughness"] as Array[String])


func test_shared_and_neighbours_at_zero_to_three_shared_stats() -> void:
	var base := {"fertility": 9, "strength": 9, "toughness": 9}
	var cases := {
		0: {"stealth": 9, "senses": 9, "speed": 9},
		1: {"fertility": 9, "senses": 9, "speed": 9},
		2: {"fertility": 9, "strength": 9, "speed": 9},
		3: {"fertility": 9, "strength": 9, "toughness": 9, "cunning": 1},
	}
	for count: int in cases:
		var other: Dictionary = cases[count]
		assert_eq(Niche.shared(base, other), count, "%d shared" % count)
		assert_eq(Niche.neighbours(base, other), count <= 1, "%d shared" % count)


func test_short_text_names_the_niche_by_the_short_names_of_the_stats_file() -> void:
	var niche: Array[String] = ["strength", "toughness", "fertility"]
	assert_eq(Niche.short_text(niche), "STR TGH FER")
