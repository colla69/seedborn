extends "res://tests/test_case.gd"

const SeedRng := preload("res://src/core/seed_rng.gd")


func _draw(seed_value: int, count: int) -> Array:
	var rng := SeedRng.new(seed_value)
	var values := []
	for i in count:
		values.append(rng.next_int(1000))
	return values


func test_same_seed_gives_same_sequence() -> void:
	assert_eq(_draw(42, 20), _draw(42, 20))


func test_different_seeds_give_different_sequences() -> void:
	assert_true(_draw(42, 20) != _draw(43, 20))


func test_derive_is_stable_and_label_dependent() -> void:
	assert_eq(SeedRng.derive(42, "planet"), SeedRng.derive(42, "planet"))
	assert_true(SeedRng.derive(42, "planet") != SeedRng.derive(42, "evolution"))


func test_next_range_stays_in_bounds() -> void:
	var rng := SeedRng.new(7)
	for i in 500:
		var value := rng.next_range(-3, 3)
		assert_true(value >= -3 and value <= 3, "got %d" % value)


## Pins the exact output. If this fails after a Godot upgrade, every shared seed
## now gives a different world: stop and decide before changing these numbers.
func test_output_is_pinned() -> void:
	assert_eq(_draw(42, 5), [617, 28, 920, 915, 632])
	assert_eq(SeedRng.derive(42, "planet"), 3351428057)
