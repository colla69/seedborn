## How the story names another region of the start region's biome (issue #224). Seed 42
## woke in the Plains, and its book read "Next to the Deep Caves lay the Plains, and it was
## closed to them.": the reader took that land for the one where life began.
##
##   HomeLands.wanted_name(game, 7)   # "other Plains" when life began in another Plains
extends RefCounted

## The thread of a land next to theirs that is closed to them, in data/threads.json.
const WANT := "want"
const OTHER := "other "


## The name of the region in the lines of the thread thread_id: wanted_name() in a want,
## its name in every other thread.
static func name_in(thread_id: String, game: RefCounted, region_id: int) -> String:
	if thread_id == WANT:
		return wanted_name(game, region_id)
	return game._region_names[region_id]


## The name of the region as a land they want, closed to them: "other Plains" for another
## region of the start region's biome, its name otherwise.
static func wanted_name(game: RefCounted, region_id: int) -> String:
	var regions: Array = game.region_map.regions
	var name: String = game._region_names[region_id]
	if (
		region_id != game.start_region
		and regions[region_id]["biome"] == regions[game.start_region]["biome"]
	):
		return OTHER + name
	return name


## The region's name without what wanted_name() put before it: "Plains" for "other Plains".
static func bare_name(told_name: String) -> String:
	return told_name.trim_prefix(OTHER)
