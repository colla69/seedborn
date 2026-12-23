## A game's tree looked up by trait id: a turn asks for over a thousand entries of a tree of
## 50, too many for a pass over the tree each time. The index is built again
## whenever the tree is another array or changed size, as a test that appends a trait does.
##
##   var index := TreeIndex.new()
##   index.entry(game.tree, "fin_tail")
extends RefCounted

var _tree: Array = []
var _size := -1
var _by_id: Dictionary = {}
## Rises each time the index is built.
var _version := 0


## The entry of the trait in tree, the first one with its id, or {}.
func entry(tree: Array, trait_id: String) -> Dictionary:
	_refresh(tree)
	return _by_id.get(trait_id, {})


## A number that changes when the tree is another array or changed size, for work kept
## from its entries.
func version(tree: Array) -> int:
	_refresh(tree)
	return _version


## Whether the trait opens the biome, by opened_by, as data/biomes.json names its openers,
## or by its own "opens", as a generated trait does. The same as
## TraitEffects.openers().has(), without a pass over the whole tree.
func opens(trait_id: String, biome_id: String, tree: Array, opened_by: Dictionary) -> bool:
	if opened_by.get(biome_id, []).has(trait_id):
		return true
	return entry(tree, trait_id).get("opens", []).has(biome_id)


## How many times the ids protect against the predator kind, an entry of
## data/predators.json: once for each id in its "protected_by", once for each whose own
## "protects" names it. The same as counting the ids in TraitEffects.protectors().
func protections(ids: Array, kind: Dictionary, tree: Array) -> int:
	var count := 0
	for id: String in ids:
		if kind["protected_by"].has(id):
			count += 1
		if entry(tree, id).get("protects", []).has(kind["id"]):
			count += 1
	return count


func _refresh(tree: Array) -> void:
	if is_same(_tree, tree) and _size == tree.size():
		return
	_by_id = {}
	for each: Dictionary in tree:
		if not _by_id.has(each["id"]):
			_by_id[each["id"]] = each
	_tree = tree
	_size = tree.size()
	_version += 1
