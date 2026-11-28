## The only source of randomness for world generation.
## The same seed gives the same sequence on every device, so a shared seed shares the whole run.
## Never use randi(), randf() or a RandomNumberGenerator of your own in generation code.
extends RefCounted

const FNV_OFFSET := 2166136261
const FNV_PRIME := 16777619
const MASK_32 := 0xFFFFFFFF

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value


## A child seed for one generator, such as derive(world_seed, "planet").
## Each generator gets its own stream, so adding a draw to one never shifts another.
static func derive(seed_value: int, label: String) -> int:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_s64(0, seed_value)
	bytes.append_array(label.to_utf8_buffer())
	var result := FNV_OFFSET
	for b in bytes:
		result = ((result ^ b) * FNV_PRIME) & MASK_32
	return result


## An integer in [0, max_exclusive).
func next_int(max_exclusive: int) -> int:
	assert(max_exclusive > 0)
	return int(_rng.randi() % max_exclusive)


## An integer in [low, high], both included.
func next_range(low: int, high: int) -> int:
	return low + next_int(high - low + 1)


func pick(items: Array) -> Variant:
	return items[next_int(items.size())]
