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


## The entry of the trait in tree, the first one with its id, or {}.
func entry(tree: Array, trait_id: String) -> Dictionary:
	if not is_same(_tree, tree) or _size != tree.size():
		_by_id = {}
		for each: Dictionary in tree:
			if not _by_id.has(each["id"]):
				_by_id[each["id"]] = each
		_tree = tree
		_size = tree.size()
	return _by_id.get(trait_id, {})


## Whether the trait opens the biome, by opened_by, as data/biomes.json names its openers,
## or by its own "opens", as a generated trait does. The same as
## TraitEffects.openers().has(), without a pass over the whole tree.
func opens(trait_id: String, biome_id: String, tree: Array, opened_by: Dictionary) -> bool:
	if opened_by.get(biome_id, []).has(trait_id):
		return true
	return entry(tree, trait_id).get("opens", []).has(biome_id)
