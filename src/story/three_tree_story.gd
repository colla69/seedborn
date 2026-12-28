## The story lines of the three trees for the player's species, from ThreeTreeWords: a
## danger that came to a group, an answer taken, fading or faded, and a step shed. The
## story strip shows them after the passage, and the voice speaks their spoken form, as it
## does the mutation's lines. Each variant is drawn with the label
## "three_tree_line:<line>:<turn>". Plain data, no nodes.
##
##   var lines := ThreeTreeStory.new()
##   lines.after_stretch(game, {"desert": ["heat"]}, game.three.last_stretch)
##   lines.told  # [{"thread": "three_trees", "beat": "danger_came", "text": ..., "spoken": ...}]
extends RefCounted

const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

const THREAD := "three_trees"
const DANGER_CAME := "danger_came"
const ANSWER_TAKEN := "answer_taken"
const ANSWER_FADING := "answer_fading"
const ANSWER_FADED := "answer_faded"
const STEP_SHED := "step_shed"
## A trait that took the place of another on the same part, with {old} and {new}.
const REPLACED := "replaced"
## At most this many lines follow one passage, so the strip stays short on a phone.
const MOST_TOLD := 2

## The lines told since the last skip or action. A new array each time it changes, so the
## voice, which skips an array it already said, speaks each line once.
var told: Array[Dictionary] = []


## The lines of a skip's end: each danger that came to a group, once each time it comes,
## then the answers that fade and those that faded. came is biome → the dangers that came.
func after_stretch(game: RefCounted, came: Dictionary, stretch: Dictionary) -> void:
	var lines: Array[Dictionary] = []
	var biomes: Array = came.keys()
	biomes.sort()
	for biome: String in biomes:
		for danger: String in came[biome]:
			_add(lines, _beat(game, lines, DANGER_CAME, danger, biome, ""))
	for entry: Dictionary in stretch.get("faded", []):
		var faded := _name(game, entry["trait"])
		_add(lines, _beat(game, lines, ANSWER_FADED, "", entry["biome"], faded))
	for entry: Dictionary in stretch.get("fading", []):
		var fading := _name(game, entry["trait"])
		_add(lines, _beat(game, lines, ANSWER_FADING, "", entry["biome"], fading))
	told = lines


## The line after the species took an answer for the group in biome, or shed a step.
func after_action(game: RefCounted, line: String, trait_id: String, biome: String) -> void:
	var lines: Array[Dictionary] = []
	_add(lines, _beat(game, lines, line, "", biome, _name(game, trait_id)))
	told = lines


## The line after the trait new_id took the place of old_id on the same part.
func after_replaced(game: RefCounted, old_id: String, new_id: String) -> void:
	var lines: Array[Dictionary] = []
	var names := {"old": _name(game, old_id), "new": _name(game, new_id)}
	_add(lines, _beat(game, lines, REPLACED, "", "", names["new"], names))
	told = lines


static func _add(lines: Array[Dictionary], beat: Dictionary) -> void:
	if not beat.is_empty() and lines.size() < MOST_TOLD:
		lines.append(beat)


## A variant of line, filled with the land of biome and the trait's name, or none when
## the line has no variants for the danger. Each time the line is already in lines, it
## takes the next variant, so two lands in one batch do not hear the same sentence.
static func _beat(
	game: RefCounted,
	lines: Array[Dictionary],
	line: String,
	danger: String,
	biome: String,
	trait_name: String,
	more: Dictionary = {}
) -> Dictionary:
	var variants := ThreeTreeWords.variants(line, danger)
	if variants.is_empty():
		return {}
	var label := "three_tree_line:%s:%d" % [line, game.turn]
	var drawn := SeedRng.new(SeedRng.derive(game.world_seed, label)).next_int(variants.size())
	var before := lines.filter(
		func(told_beat: Dictionary) -> bool: return told_beat["beat"] == line
	)
	var index := (drawn + before.size()) % variants.size()
	var land: String = "the " + game.biome_name(biome) if biome != "" else "the land"
	var filled := {"trait": trait_name, "land": land}
	filled.merge(more)
	return {
		"thread": THREAD,
		"beat": line,
		"fact": danger,
		"line": index,
		"text": (variants[index]["text"] as String).format(filled),
		"spoken": (variants[index]["spoken"] as String).format(filled),
	}


## The name of a step, an answer or a trait of the parts, from the growth the game runs on.
static func _name(game: RefCounted, trait_id: String) -> String:
	return game.three.growth.trait_of(trait_id).get("name", "")
