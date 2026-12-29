## The plain rules of the part-tree screen, src/game/part_tree_screen.gd, apart from its
## nodes so tests reach them headless: which window of the creature's picture the screen
## shows, why an empty part has no card, what a group wants, what glows gold and the way
## when nothing does.
##
##   var whole := PartTreeRules.whole_window(creature["places"]["animal"], view, gap)
##   var eyes: Rect2 = creature["places"]["eyes"]
##   var area := PartTreeRules.area_of(eyes, "eyes", creature["places"])
##   var close := PartTreeRules.close_window(eyes, area, whole, view, gap)
##   var at_two := PartTreeRules.zoom_window(2.0, eyes, area, whole, view, gap)
extends RefCounted

const CreaturePlaces := preload("res://src/render/creature_places.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")

const TREE_IDS: Array[String] = ["body", "senses", "metabolism"]

## The whole animal leaves this many pixels free across the view, and its feet stand this
## far under the bottom of the gap.
const WHOLE_SIDE_ROOM := 36.0
const FEET_UNDER_GAP := 66.0
## The view is this many times as wide as the area a close-up shows: room around it across.
const AREA_ROOM_ACROSS := 1.25
## The gap is this many times as high as the area a close-up shows: room above and under it.
const AREA_ROOM_DOWN := 1.1
## A close-up zooms at most this many times as close as the whole animal, so it still shows
## the area round the part, as the owner asked on 29 Dec 2026.
const MOST_CLOSE_ZOOM := 1.6
## The ends of the zoom bar, as multiples of the whole animal, as the owner asked on
## 29 Dec 2026: a little farther than the whole animal, and much closer than a close-up.
const LEAST_ZOOM := 0.7
const MOST_ZOOM := 3.0
## The side of a tile's picture is at least this share of the picture.
const TILE_LEAST_SIDE := 0.28
## Part buttons in a row, unless a tab has four parts.
const PARTS_PER_ROW := 3

const NO_FOOD_TEXT := "First choose what it eats."
const NO_GUT_TEXT := "First it needs a food and a gut."
const FULL_TEXT := "This part is fully grown."
const NOTHING_TEXT := "Nothing grows here now. Another part may open it."


## The window of the picture that shows the whole animal in a view of view pixels: as big as
## fits across the view and from the top of gap to under its bottom, centred across, its
## feet FEET_UNDER_GAP under the gap. animal is its place in shares of the picture, gap the
## free area of the screen in the view's pixels. The window has the shape of the view.
static func whole_window(animal: Rect2, view: Vector2, gap: Rect2) -> Rect2:
	var k := minf(
		(view.x - WHOLE_SIDE_ROOM) / animal.size.x, (gap.size.y + FEET_UNDER_GAP) / animal.size.y
	)
	var feet := gap.end.y + FEET_UNDER_GAP
	var at := Vector2(animal.get_center().x - view.x / 2.0 / k, animal.end.y - feet / k)
	return Rect2(at, view / k)


## The window that shows area close, with room around it across and down, but at least as
## close as whole and at most MOST_CLOSE_ZOOM times as close. The middle of the area lies in
## the middle across and in the middle of gap; the window then shifts just as far as it must
## to bring the middle of place, the part's own place, into the gap.
static func close_window(
	place: Rect2, area: Rect2, whole: Rect2, view: Vector2, gap: Rect2
) -> Rect2:
	var zoom := close_zoom(area, whole, view, gap)
	return _window_on(place, area, zoom * view.x / whole.size.x, view, gap)


## The zoom close_window() picks, as a multiple of whole: from 1 to MOST_CLOSE_ZOOM.
static func close_zoom(area: Rect2, whole: Rect2, view: Vector2, gap: Rect2) -> float:
	var whole_k := view.x / whole.size.x
	var fit := minf(
		view.x / (AREA_ROOM_ACROSS * area.size.x), gap.size.y / (AREA_ROOM_DOWN * area.size.y)
	)
	return clampf(fit / whole_k, 1.0, MOST_CLOSE_ZOOM)


## The window at zoom, a multiple of whole from LEAST_ZOOM to MOST_ZOOM, as the zoom bar
## asks. Below 1, whole grows around the point of the picture at the middle of gap. From the
## zoom of close_window() on, it is the sum of close_window() at this zoom, so the middle of
## place stays in the gap. Between 1 and that zoom it lies between the two, so nothing jumps.
static func zoom_window(
	zoom: float, place: Rect2, area: Rect2, whole: Rect2, view: Vector2, gap: Rect2
) -> Rect2:
	var whole_k := view.x / whole.size.x
	var k := zoom * whole_k
	if zoom <= 1.0:
		var middle := whole.position + gap.get_center() / whole_k
		return Rect2(middle - gap.get_center() / k, view / k)
	var close := close_zoom(area, whole, view, gap)
	if zoom >= close:
		return _window_on(place, area, k, view, gap)
	var share := (zoom - 1.0) / (close - 1.0)
	var close_at := _window_on(place, area, close * whole_k, view, gap).position
	return Rect2(whole.position.lerp(close_at, share), view / k)


## The window k pixels to a share of the picture that shows the middle of area in the middle
## across and in the middle of gap, shifted just as far as it must to bring the middle of
## place into the gap.
static func _window_on(place: Rect2, area: Rect2, k: float, view: Vector2, gap: Rect2) -> Rect2:
	var at := area.get_center() - Vector2(view.x / 2.0, gap.get_center().y) / k
	var seen := (place.get_center() - at) * k
	at += (seen - seen.clamp(gap.position, gap.end)) / k
	return Rect2(at, view / k)


## The area a close-up shows for place, the place of part or of a trait on it, in places
## of the creature: the place merged with the region it overlaps most, the head, the lower
## body (both limbs) or the rear. The place alone when it overlaps none, or when the part
## lies in the trunk or all over the body.
static func area_of(place: Rect2, part: String, places: Dictionary) -> Rect2:
	var rows: String = CreaturePlaces.ROWS_OF_PART.get(part, CreaturePlaces.ALL)
	if rows == CreaturePlaces.TRUNK or rows == CreaturePlaces.ALL:
		return place
	var best := Rect2()
	var most := 0.0
	for region: Rect2 in _regions(places):
		var overlap := place.intersection(region).get_area()
		if overlap > most:
			most = overlap
			best = region
	return place.merge(best) if most > 0.0 else place


## The head, the lower body and the rear, each that has a size.
static func _regions(places: Dictionary) -> Array[Rect2]:
	var lower := Rect2()
	for limb: String in [PartGrowth.FRONT, PartGrowth.BACK]:
		var box: Rect2 = places.get(limb, Rect2())
		if box.has_area():
			lower = lower.merge(box) if lower.has_area() else box
	var regions: Array[Rect2] = []
	for region: Rect2 in [
		places.get(CreaturePlaces.HEAD, Rect2()), lower, places.get(CreaturePlaces.TAIL, Rect2())
	]:
		if region.has_area():
			regions.append(region)
	return regions


## Where a point of the picture, in its shares, lands in a view view_width pixels wide that
## shows window.
static func on_view(point: Vector2, window: Rect2, view_width: float) -> Vector2:
	return (point - window.position) * view_width / window.size.x


## How many part buttons stand in a row for a tab of count parts: four stand two by two,
## any other count three in a row, as #710 asks.
static func parts_per_row(count: int) -> int:
	return 2 if count == 4 else PARTS_PER_ROW


## The square window of a tile's picture around the place a trait shows, at least
## TILE_LEAST_SIDE wide.
static func tile_window(place: Rect2) -> Rect2:
	var side := maxf(maxf(place.size.x, place.size.y), TILE_LEAST_SIDE)
	return Rect2(place.get_center() - Vector2(side, side) / 2.0, Vector2(side, side))


## Why a part shows no card, in the order of "Empty parts" in research/concept.md: no food
## yet for a gut, no food and gut yet for an energy, a part that is full, or another part
## that has to grow first.
static func empty_text(growth: RefCounted, part: String) -> String:
	var held_on := {}
	for id: String in growth.held():
		held_on[growth.part_of(id)] = true
	if part == PartGrowth.GUT and not held_on.has(PartGrowth.FOOD):
		return NO_FOOD_TEXT
	if (
		part == PartGrowth.ENERGY
		and not (held_on.has(PartGrowth.FOOD) and held_on.has(PartGrowth.GUT))
	):
		return NO_GUT_TEXT
	if growth.is_full(part):
		return FULL_TEXT
	return NOTHING_TEXT


## The abilities the group in biome is missing: one of what its land asks to live there,
## when the traits do not give it yet. Empty at home and where it lives by its traits.
static func wanted_abilities(game: RefCounted, biome: String) -> Array[String]:
	var wanted: Array[String] = []
	if biome == "" or biome == game.region_map.regions[game.start_region]["biome"]:
		return wanted
	var needs: Array = ThreeTrees.land(biome).get("live", [])
	if game.three.growth.abilities(biome).any(needs.has):
		return wanted
	wanted.assign(needs)
	return wanted


## What glows gold for the wanted abilities: "ids", each trait that can grow now and gives
## one, to its tree; and "way", when none does, the traits to grow until one does, from
## way_to(), else empty.
static func gold_of(growth: RefCounted, wanted: Array[String], biome: String) -> Dictionary:
	var ids := {}
	var way: Array[String] = []
	if wanted.is_empty():
		return {"ids": ids, "way": way}
	for tree_id: String in TREE_IDS:
		for choice: Dictionary in growth.choices(tree_id):
			var gives := (choice["abilities"] as Array).any(wanted.has)
			if gives and not PartTraits.is_useless_in(choice["id"], biome):
				ids[choice["id"]] = tree_id
	if ids.is_empty():
		way = growth.way_to(wanted)
	return {"ids": ids, "way": way}


## The ability a need of the Spark asks for, or "" for a need that is no ability.
static func ability_of_need(text: String) -> String:
	match text:
		PartGrowth.HOLD_TEXT:
			return PartGrowth.HOLD
		PartGrowth.LATE_SENSE_TEXT:
			return PartGrowth.LATE_SENSE
		PartGrowth.LATE_ENERGY_TEXT:
			return PartGrowth.LATE_ENERGY
	return ""


## The choices of the tree as tiles: each with "shown_part", the part it stands in. A trait
## that fits both limbs, while there are none, grows on the front but stands in both.
static func tree_entries(growth: RefCounted, tree_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var on_back := {}
	for choice: Dictionary in growth.choices(tree_id):
		var entry := choice.duplicate()
		entry["shown_part"] = choice["part"]
		found.append(entry)
		if choice["part"] == PartGrowth.BACK:
			on_back[choice["id"]] = true
	if not PartTraits.parts_of(tree_id).has(PartGrowth.BACK):
		return found
	var limbs: Dictionary = growth.limbs()
	for entry: Dictionary in found.duplicate():
		var fits_both: bool = (entry["parts"] as Array).has(PartGrowth.BACK)
		if (
			entry["part"] == PartGrowth.FRONT
			and fits_both
			and limbs[PartGrowth.BACK] == ""
			and not on_back.has(entry["id"])
		):
			var back := entry.duplicate()
			back["shown_part"] = PartGrowth.BACK
			found.append(back)
	return found


## The answers of the group in biome on the tree, as looks of ThreeTreeCard: an offer, or the
## answer held, for each danger, with "shed_id" the answer held, or "".
static func answer_looks(groups: RefCounted, biome: String, tree_id: String) -> Array[Dictionary]:
	var dangers: Array[String] = []
	for danger: String in groups.branch_steps(tree_id):
		dangers.append(danger)
	var offers: Dictionary = {}
	for offer: Dictionary in groups.offers(biome):
		if offer["tree"] == tree_id:
			offers[offer["danger"]] = offer
			if not dangers.has(offer["danger"]):
				dangers.append(offer["danger"])
	dangers.sort()
	var looks: Array[Dictionary] = []
	for danger: String in dangers:
		var level: int = groups.held_level(biome, danger, tree_id)
		var held_id := ""
		if level > 0:
			held_id = ThreeTrees.answer(danger, tree_id, level)["id"]
		if offers.has(danger):
			var offer: Dictionary = offers[danger]
			var look := _answer_look(offer["trait"], biome, ThreeTreeCard.OFFER)
			look["open"] = offer["open"]
			look["reason"] = offer["reason"]
			look["shed_id"] = held_id
			looks.append(look)
		elif held_id != "":
			var answer := _answer_look(held_id, biome, ThreeTreeCard.ANSWER)
			answer["fades"] = groups.fades_soon(biome, danger, tree_id)
			answer["shed_id"] = held_id
			looks.append(answer)
	return looks


## Half of what the answer cost, as shed() gives it back: an answer sheds all its levels.
static func shed_back(trait_id: String) -> int:
	var found := ThreeTrees.trait_by_id(trait_id)
	var paid := 0
	for level: int in range(1, int(found.get("level", 0)) + 1):
		paid += GroupAnswers.LEVEL_COST[level]
	return floori(paid / 2.0)


static func _answer_look(id: String, biome: String, role: String) -> Dictionary:
	return {
		"id": id,
		"biome": biome,
		"role": role,
		"name": ThreeTrees.trait_by_id(id)["name"],
		"open": true,
		"reason": "",
	}
