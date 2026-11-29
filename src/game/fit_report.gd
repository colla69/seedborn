## Why a region fits the species: which of its traits the region meets and which it does
## not, and what each missing one needs. Plain data, so it is tested headless.
##
##   FitReport.reasons(game, region_id)  # "Iron Shell fit · Gills need liquid water"
extends RefCounted

const Conditions := preload("res://src/evolution/conditions.gd")
const Planet := preload("res://src/world/planet.gd")


## The traits that fit the region, then each that does not with what it needs, as the
## reason for GameState.fit().
static func reasons(game: RefCounted, region_id: int) -> String:
	var region_dials := _dials(game, region_id)
	var sorted := traits(game, region_id)
	var parts: Array[String] = []
	if not sorted["met"].is_empty():
		parts.append("%s fit" % ", ".join(_names(sorted["met"])))
	for entry: Dictionary in sorted["unmet"]:
		parts.append("%s need %s" % [entry["name"], _need(region_dials, entry["requires"])])
	return " · ".join(parts)


## The species' traits the region meets now, and those it does not, as tree entries in
## {"met": Array, "unmet": Array}.
static func traits(game: RefCounted, region_id: int) -> Dictionary:
	var region_dials := _dials(game, region_id)
	var met: Array = []
	var unmet: Array = []
	for entry: Dictionary in game.species_traits():
		if Conditions.meets(region_dials, entry["requires"]):
			met.append(entry)
		else:
			unmet.append(entry)
	return {"met": met, "unmet": unmet}


static func _names(entries: Array) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in entries:
		names.append(entry["name"])
	return names


## The dials GameState.fit() checks the traits against.
static func _dials(game: RefCounted, region_id: int) -> Dictionary:
	var region_dials: Dictionary = game.dials(region_id)
	region_dials[Conditions.CHEMISTRY_DIAL] = game.chemistry["id"]
	return region_dials


## What the first unmet condition of requires asks for, such as "light 2+", or "" when
## the dials meet all of requires.
static func _need(dials: Dictionary, requires: Dictionary) -> String:
	for dial: String in requires:
		if Conditions.meets(dials, {dial: requires[dial]}):
			continue
		if dial == Conditions.ANY_OF:
			var options: Array[String] = []
			for option: Dictionary in requires[dial]:
				options.append(_need(dials, option))
			return " or ".join(options)
		return _condition_text(dial, requires[dial])
	return ""


static func _condition_text(dial: String, condition: Dictionary) -> String:
	if dial == Conditions.CHEMISTRY_DIAL or dial == Planet.GEOLOGY_DIAL:
		return " or ".join(condition["any"])
	if dial == Planet.LIQUID_DIAL:
		return "liquid %s" % " or ".join(condition["in"])
	var low: int = condition.get("min", Planet.LEVEL_MIN)
	var high: int = condition.get("max", Planet.LEVEL_MAX)
	if high == Planet.LEVEL_MAX:
		return "%s %d+" % [dial, low]
	if low == Planet.LEVEL_MIN:
		return "%s %d or less" % [dial, high]
	return "%s %d to %d" % [dial, low, high]
