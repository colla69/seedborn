## What a set of held traits makes of a species or a rival: the traits that act, their
## stats, niche and upkeep. The rules ask for these thousands of times a turn, and they
## change only with the traits, so each set of traits is worked out once. Everything a
## sheet holds is read-only and shared; duplicate it to change it.
##
## A held id is looked up in game.trait_entries, which holds the entries of
## held_traits.gd, and in a test also made-up ones. The lookup is built again whenever
## game.trait_entries is another array or changed size, as a test that appends one does.
##
##   var sheet: StatSheets.Sheet = game.sheets.of(game, game.unlocked)
##   sheet.stats  # {"fertility": 7, ...}, without the bonus of bonds, see bond.gd
extends RefCounted

const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## The most sets kept: the species, the rivals, and each trait a test could add.
const MAX_SHEETS := 256
## Each point of upkeep adds this percent to what growth costs.
const UPKEEP_GROWTH_PERCENT := 1
## A reshape step names in this field the held trait whose ability it replaces.
const RESHAPES := "reshapes"
const UPKEEP := "upkeep"

## How many sheets were worked out, for the tests that guard the work.
var built := 0

## Held trait ids, in order → their Sheet.
var _sheets: Dictionary = {}
var _entries: Array = []
var _entries_size := -1
var _by_id: Dictionary = {}


class Sheet:
	extends RefCounted
	## The held traits that act, in their order: those no held trait reshapes away.
	var ids: Array[String]
	## The entries of ids, {} for an id without one.
	var entries: Array
	## The entries of ids that are known.
	var known: Array
	var stats: Dictionary
	## The stats of Niche.of(), highest first.
	var niche: Array[String]
	var upkeep: int


## What growth is multiplied by under this much upkeep: 1.0 without upkeep.
static func growth_factor(upkeep_points: int) -> float:
	return 100.0 / (100 + UPKEEP_GROWTH_PERCENT * upkeep_points)


func of(game: RefCounted, held: Array) -> Sheet:
	_refresh(game.trait_entries)
	var sheet: Sheet = _sheets.get(held)
	if sheet == null:
		if _sheets.size() >= MAX_SHEETS:
			_sheets = {}
		sheet = _build(held)
		_sheets[held.duplicate()] = sheet
	return sheet


## The entry of the held id in game.trait_entries, the first one with that id, or {}.
func entry(game: RefCounted, id: String) -> Dictionary:
	_refresh(game.trait_entries)
	return _by_id.get(id, {})


func _build(held: Array) -> Sheet:
	built += 1
	var sheet := Sheet.new()
	var reshaped := {}
	for id: String in held:
		reshaped[_by_id.get(id, {}).get(RESHAPES, "")] = true
	for id: String in held:
		if reshaped.has(id):
			continue
		sheet.ids.append(id)
		var found: Dictionary = _by_id.get(id, {})
		sheet.entries.append(found)
		if not found.is_empty():
			sheet.known.append(found)
		sheet.upkeep += int(found.get(UPKEEP, 0))
	sheet.stats = TraitStats.of(sheet.entries)
	sheet.niche = Niche.of(sheet.stats)
	for list: Array in [sheet.ids, sheet.entries, sheet.known, sheet.niche]:
		list.make_read_only()
	sheet.stats.make_read_only()
	return sheet


func _refresh(entries: Array) -> void:
	if is_same(_entries, entries) and _entries_size == entries.size():
		return
	_by_id = {}
	for each: Dictionary in entries:
		if not _by_id.has(each["id"]):
			_by_id[each["id"]] = each
	_entries = entries
	_entries_size = entries.size()
	_sheets = {}
