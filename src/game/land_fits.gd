## The species' growth fit in many regions at once: fit depends on a region only through
## its biome, so a pass over the map works it out once per biome. Make a new one for each
## pass, and after any change to the species.
##
##   var fits := LandFits.new(game)
##   fits.at(3)  # the same as game.fit(3)
extends RefCounted

var _game: RefCounted
## Biome id → the fit there.
var _by_biome: Dictionary = {}


func _init(game: RefCounted) -> void:
	_game = game


func at(region_id: int) -> int:
	var biome: String = _game.region_map.regions[region_id]["biome"]
	if not _by_biome.has(biome):
		_by_biome[biome] = _game.fit(region_id)
	return _by_biome[biome]
