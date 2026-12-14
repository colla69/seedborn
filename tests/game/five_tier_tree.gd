## A made-up tree of 92 traits for tests of a large tree: the seed, five tiers of 30 traits
## for each kind with a fusion, a reshape and a pair of opposites far apart, and the Spark
## of Mind.
##
##   game.tree = FiveTierTree.make()
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const PER_TIER: Array[int] = [1, 2, 4, 8, 8, 8]


static func make() -> Array:
	var tree: Array = [_made_up_trait("seed", 0, "origin", [])]
	for kind: String in ["body", "sense", "metabolism"]:
		for tier: int in range(1, PER_TIER.size()):
			for index: int in PER_TIER[tier]:
				var parent := (
					"seed"
					if tier == 1
					else "%s_%d_%d" % [kind, tier - 1, index % PER_TIER[tier - 1]]
				)
				tree.append(_made_up_trait("%s_%d_%d" % [kind, tier, index], tier, kind, [parent]))
	var by_id := {}
	for entry: Dictionary in tree:
		by_id[entry["id"]] = entry
	by_id["body_3_1"]["after"] = ["body_2_1", "sense_2_1"]
	by_id["body_3_1"][TraitCatalog.FUSION] = true
	by_id["sense_4_2"][TraitCatalog.STEP] = TraitCatalog.RESHAPE
	by_id["sense_4_2"][TraitCatalog.RESHAPES] = by_id["sense_4_2"]["after"][0]
	by_id["body_1_0"]["excludes"] = ["metabolism_5_7"]
	by_id["metabolism_5_7"]["excludes"] = ["body_1_0"]
	tree.append(_made_up_trait("spark", TraitCatalog.SPARK_TIER, "origin", ["body_5_0"]))
	return tree


static func _made_up_trait(id: String, tier: int, kind: String, after: Array) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": kind,
		"tier": tier,
		"after": after,
		"excludes": [],
		"requires": {},
	}
