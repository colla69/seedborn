## What a trait lets the species do, for the story's {trait_does}, such as "to see far
## under a bright sky": a handwritten trait's "does" in data/traits.json, or for a generated
## trait its part's "does" and its material's, from data/trait_words.json.
##
##   TraitDoes.of(game, "rust_gut_1")  # "to break down hard food where the ground ran red"
extends RefCounted

const WORDS_PATH := "res://data/trait_words.json"

## Part or material id → its "does", loaded once.
static var _words: Dictionary = {}


## Empty for a trait with no "does", such as the seed of life.
static func of(game: RefCounted, trait_id: String) -> String:
	var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
	if entry.has("does"):
		return entry["does"]
	if not entry.has("part") or not entry.has("material"):
		return ""
	var words := _loaded()
	var part: String = words.get("part:" + entry["part"], "")
	var material: String = words.get("material:" + entry["material"], "")
	if part.is_empty() or material.is_empty():
		return part
	return "%s %s" % [part, material]


static func _loaded() -> Dictionary:
	if _words.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
		for group: String in data["parts"]:
			for part: Dictionary in data["parts"][group]:
				_words["part:" + part["id"]] = part.get("does", "")
		# A fusion trait names its fusion as its part.
		for fusion: Dictionary in data["fusions"]:
			_words["part:" + fusion["id"]] = fusion.get("does", "")
		for material: Dictionary in data["materials"]:
			_words["material:" + material["id"]] = material.get("does", "")
	return _words
