## What a set of held traits makes of a species or a rival: the traits that act, their
## stats, niche, upkeep and the lands they open. The rules ask for these thousands of
## times a turn, and they change only with the traits, so each set of traits is worked out
## once. Everything a sheet holds is read-only and shared; duplicate it to change it.
##
##   var sheet: StatSheets.Sheet = game.sheets.of(game, game.unlocked)
##   sheet.stats  # {"fertility": 7, ...}, without the bonus of bonds, see bond.gd
extends RefCounted

const Niche := preload("res://src/game/niche.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## The most sets kept: the species, the rivals, and each trait the tree could add.
const MAX_SHEETS := 256

## How many sheets were worked out, for the tests that guard the work.
var built := 0

## Held trait ids, in order → their Sheet.
var _sheets: Dictionary = {}
var _tree_version := -1


class Sheet:
	extends RefCounted
	## The held traits that act, in their order: those no held trait reshapes away.
	var ids: Array[String]
	## The tree entries of ids, {} for an id outside this game's tree.
	var entries: Array
	## The entries of ids that are in this game's tree.
	var known: Array
	var stats: Dictionary
	## The stats of Niche.of(), highest first.
	var niche: Array[String]
	var upkeep: int
	## The biomes a held trait opens by its own "opens", as keys. A reshaped trait counts.
	var opens: Dictionary = {}


func of(game: RefCounted, held: Array) -> Sheet:
	var version: int = game.tree_index.version(game.tree)
	if version != _tree_version:
		_sheets = {}
		_tree_version = version
	var sheet: Sheet = _sheets.get(held)
	if sheet == null:
		if _sheets.size() >= MAX_SHEETS:
			_sheets = {}
		sheet = _build(game, held)
		_sheets[held.duplicate()] = sheet
	return sheet


## Whether one of the held traits opens the biome, by game.opened_by or by its own "opens".
func opens(game: RefCounted, held: Array, biome_id: String) -> bool:
	if game.opened_by.get(biome_id, []).any(held.has):
		return true
	return of(game, held).opens.has(biome_id)


func _build(game: RefCounted, held: Array) -> Sheet:
	built += 1
	var sheet := Sheet.new()
	var reshaped := {}
	for id: String in held:
		var held_entry: Dictionary = game.tree_index.entry(game.tree, id)
		reshaped[held_entry.get(TraitCatalog.RESHAPES, "")] = true
		for biome_id: String in held_entry.get("opens", []):
			sheet.opens[biome_id] = true
	for id: String in held:
		if reshaped.has(id):
			continue
		sheet.ids.append(id)
		var entry: Dictionary = game.tree_index.entry(game.tree, id)
		sheet.entries.append(entry)
		if not entry.is_empty():
			sheet.known.append(entry)
		sheet.upkeep += int(entry.get(TraitCatalog.UPKEEP, 0))
	sheet.stats = TraitStats.of(sheet.entries)
	sheet.niche = Niche.of(sheet.stats)
	for list: Array in [sheet.ids, sheet.entries, sheet.known, sheet.niche]:
		list.make_read_only()
	sheet.stats.make_read_only()
	sheet.opens.make_read_only()
	return sheet
