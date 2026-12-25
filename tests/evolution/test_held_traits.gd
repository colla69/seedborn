## The two traits a species holds besides the three trees: the seed of life and the Spark of Mind.
extends "res://tests/test_case.gd"

const HeldTraits := preload("res://src/evolution/held_traits.gd")


func test_the_seed_of_life_is_the_first_entry_with_no_stats_or_upkeep() -> void:
	var seed_entry: Dictionary = HeldTraits.entries()[0]
	assert_eq(seed_entry["id"], HeldTraits.SEED_ID)
	assert_eq(seed_entry["name"], "Seed of Life")
	assert_eq(seed_entry["kind"], "origin")
	assert_eq(seed_entry["tier"], 0)
	assert_eq(seed_entry["requires"], {})
	assert_true(not seed_entry.has("stats"), "no stats")
	assert_true(not seed_entry.has("upkeep"), "no upkeep")


func test_the_spark_of_mind_is_the_second_entry() -> void:
	var spark: Dictionary = HeldTraits.entries()[1]
	assert_eq(spark["id"], HeldTraits.SPARK_ID)
	assert_eq(spark["name"], HeldTraits.SPARK_NAME)
	assert_eq(spark["kind"], "sense")
	assert_eq(spark["tier"], 6)
	assert_true(not spark.has("stats"), "no stats")
	assert_true(not spark.has("upkeep"), "no upkeep")
