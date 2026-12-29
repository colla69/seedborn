# gdlint: disable=max-public-methods
# ThreeTreeGame, the screens and the rivals each ask the growth something of their own.
## One species' traits on the parts of the animal, by "How a tree grows" in
## research/concept.md and the rules of research/growing-sketch.html. It holds no points:
## the caller pays.
##
##   var growth := PartGrowth.new("coil", planet.to_dict())
##   var first: Dictionary = growth.choices("body")[0]
##   growth.take(first["id"], growth.cost(first["id"], first["part"]), first["part"])
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

## The price of the first, second... trait grown in one part, the last for all later ones
## (balance of issue #688).
const PART_COSTS: Array[int] = [3, 6, 10, 16, 25]
## Every trait the species has ever grown, in any part, adds this to the price.
const PER_GROWN := 2
const MAX_HEIGHT := 5
const HELD_PER_LEVEL := 2
const SPARK_EP := 420
const SENSES_FOR_SPARK := 4
const PROGRESS_TEXT := "%d of %d"
## A text names at most this many traits that give an ability, so it fits a phone.
const MOST_NAMED := 3

const FRONT := "front"
const BACK := "back"
const LIMBS: Array[String] = [FRONT, BACK]
const FOOD := "food"
const GUT := "gut"
const ENERGY := "energy"
## The parts that must fit together: a gut suits the food, an energy needs a gut.
const CHAIN: Array[String] = [FOOD, GUT, ENERGY]
const BREATH := "breath"
const METABOLISM := "metabolism"
const BODY := "body"
const SENSES := "senses"

const NEEDS_PLANET := "planet"
const NEEDS_EATS := "eats"
const NEEDS_ANY_OF := "any_of"

## How a choice came to be open, in its "why".
const GROWS_FROM := "grows_from"
const BRIDGE := "bridge"
const EVERYONE := "everyone"
const PLAN := "plan"

const HOLD := "hold"
const LATE_SENSE := "late_sense"
const LATE_ENERGY := "late_energy"
const HOLD_TEXT := "Something to hold with"
const FOUR_SENSES_TEXT := "Four senses"
const LATE_SENSE_TEXT := "A late sense"
const LATE_ENERGY_TEXT := "A late energy"
const SPARK_EP_TEXT := "420 EP"
const HELD_TEXT := "%s held"
const NOT_YET_TEXT := "Not yet"
const PARTS_SPARK_HOW_TEXT := (
	"It needs something to hold with, %d traits on the Senses tree, one of the last senses, "
	+ "such as %s, one of the last energy traits, such as %s, and %d EP."
)
## The traits the help page names as a late sense and a late energy.
const LATE_SENSE_EXAMPLE := "star_sight"
const LATE_ENERGY_EXAMPLE := "ageless_blood"

var _dials: Dictionary
var _animal: Animal


## plan is the body plan of the starting drop: walker, coil, star or bell. dials are the
## planet's, from Planet.to_dict().
func _init(plan: String, dials: Dictionary) -> void:
	_dials = dials
	_animal = Animal.new(plan, dials)


## The traits of the tree that can grow now, part by part in the order of the data. Each is
## the trait with its "part", "open" (true), "reason" (""), "replaces" (the id it takes the
## place of, or "") and "why": {"kind": GROWS_FROM, BRIDGE, EVERYONE or PLAN, "id": the
## trait that opens it, or ""}. A trait that fits both limbs comes once per limb; with no
## limbs yet it comes once, on the front.
func choices(tree_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for part: String in PartTraits.parts_of(tree_id):
		for entry: Dictionary in PartTraits.on_part(part):
			if part == BACK and _animal.grows_on_both_limbs(entry):
				continue
			var why := _animal.origin(part, entry)
			if why.is_empty():
				continue
			var choice := entry.duplicate()
			choice["part"] = part
			choice["open"] = true
			choice["reason"] = ""
			choice["replaces"] = _animal.replaced(part, entry["id"])
			choice["why"] = why
			found.append(choice)
	return found


## Grows an open trait. An empty part means the first part where it is open.
func take(trait_id: String, _paid: int, part: String = "") -> void:
	var where := _part_for(trait_id, part)
	assert(
		not _animal.origin(where, PartTraits.trait_by_id(trait_id)).is_empty(),
		"%s is not open" % trait_id
	)
	_animal.grow(where, trait_id)


## The price of the trait in the part: COSTS by the traits ever grown there, the last
## price for all later ones, plus PER_GROWN for each trait the species has ever grown.
func cost(trait_id: String, part: String = "") -> int:
	var where := _part_for(trait_id, part)
	if where == "":
		where = PartTraits.trait_by_id(trait_id)["parts"][0]
	return _animal.price(where)


## The trait of the parts with this id, or else the answer, or an empty Dictionary. Read
## it, do not change it.
func trait_of(trait_id: String) -> Dictionary:
	var found := PartTraits.trait_by_id(trait_id)
	return found if not found.is_empty() else ThreeTrees.trait_by_id(trait_id)


## What the trait of the parts, or else the answer, does to the stats.
func stats_of(trait_id: String) -> Dictionary:
	if PartTraits.trait_by_id(trait_id).is_empty():
		return ThreeTrees.stats(trait_id)
	return PartTraits.stats(trait_id)


## Whether the planet lets the trait of the parts, or else the answer, grow.
func can_grow(trait_id: String) -> bool:
	if PartTraits.trait_by_id(trait_id).is_empty():
		return ThreeTrees.can_grow(trait_id, _dials)
	return _animal._planet_lets_grow(PartTraits.trait_by_id(trait_id))


## Whether the trait of the parts, or else the answer, is useless in the biome.
func is_useless_in(trait_id: String, biome: String) -> bool:
	if PartTraits.trait_by_id(trait_id).is_empty():
		return ThreeTrees.is_useless_in(trait_id, biome)
	return PartTraits.is_useless_in(trait_id, biome)


## From now on every planet need counts as met, for the Debug page that draws each trait,
## also the ones no single planet grows together.
func meet_every_planet_need() -> void:
	_animal._any_planet = true


## A growth with the same traits that grows on without changing this one.
func copy() -> RefCounted:
	var twin: RefCounted = load("res://src/evolution/part_growth.gd").new(_animal._plan, _dials)
	twin._animal = _animal._copy()
	return twin


## One level for every HELD_PER_LEVEL traits held in the tree, rounded up, at most
## MAX_HEIGHT.
func height(tree_id: String) -> int:
	var count := 0
	for id: String in held():
		if PartTraits.trait_by_id(id)["tree"] == tree_id:
			count += 1
	return mini(ceili(count / float(HELD_PER_LEVEL)), MAX_HEIGHT)


## All held trait ids, each once, part by part in the order of the data. What another
## trait took the place of is left out.
func held() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_animal.held_set().keys())
	return ids


## The names of the open choices that give one of the wanted abilities in the biome. When
## none does, the name of the trait at the end of way_to(wanted).
func names_giving(wanted: Array, biome: String) -> Array[String]:
	var names: Array[String] = []
	for tree: String in PartTraits.trees():
		for choice: Dictionary in choices(tree):
			var gives := (choice["abilities"] as Array).any(wanted.has)
			if (
				gives
				and not PartTraits.is_useless_in(choice["id"], biome)
				and not names.has(choice["name"])
			):
				names.append(choice["name"])
	if names.is_empty():
		var wanted_ids: Array[String] = []
		wanted_ids.assign(wanted)
		var way := way_to(wanted_ids)
		if not way.is_empty():
			names.append(PartTraits.trait_by_id(way.back())["name"])
	return names


## What gives one of the wanted abilities in the biome, as {"ids", "way", "more"}: at most
## MOST_NAMED open choices that do, each once, with "way" false; when none does, the first
## MOST_NAMED traits of way_to(wanted), to grow in that order, with "way" true, and "more"
## true when the way goes on after them. "ids" is empty when nothing on this planet gives
## one.
func giving(wanted: Array, biome: String) -> Dictionary:
	var ids: Array[String] = []
	for tree: String in PartTraits.trees():
		for choice: Dictionary in choices(tree):
			var gives := (choice["abilities"] as Array).any(wanted.has)
			if (
				gives
				and not PartTraits.is_useless_in(choice["id"], biome)
				and not ids.has(choice["id"])
			):
				ids.append(choice["id"])
	if not ids.is_empty():
		return {"ids": ids.slice(0, MOST_NAMED), "way": false, "more": false}
	var wanted_ids: Array[String] = []
	wanted_ids.assign(wanted)
	var way := way_to(wanted_ids)
	ids.assign(way.slice(0, MOST_NAMED))
	return {"ids": ids, "way": not ids.is_empty(), "more": way.size() > MOST_NAMED}


## The abilities of the held traits that work in the biome, each once.
func abilities(biome: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in _working_in(biome):
		for ability: String in PartTraits.trait_by_id(id)["abilities"]:
			if not found.has(ability):
				found.append(ability)
	return found


## The stats of the held traits that work in the biome, as stat id to sum.
func stats(biome: String) -> Dictionary:
	var sums := {}
	for id: String in _working_in(biome):
		var changes := PartTraits.stats(id)
		for stat: String in changes:
			sums[stat] = sums.get(stat, 0) + changes[stat]
	return sums


## The needs of the Spark of Mind, each with its "text", whether it is "met" and its
## "progress".
func spark_needs(points: int) -> Array[Dictionary]:
	var senses := 0
	for id: String in held():
		if PartTraits.trait_by_id(id)["tree"] == SENSES:
			senses += 1
	return [
		_ability_need(HOLD_TEXT, HOLD),
		_need(
			FOUR_SENSES_TEXT,
			senses >= SENSES_FOR_SPARK,
			PROGRESS_TEXT % [mini(senses, SENSES_FOR_SPARK), SENSES_FOR_SPARK],
		),
		_ability_need(LATE_SENSE_TEXT, LATE_SENSE),
		_ability_need(LATE_ENERGY_TEXT, LATE_ENERGY),
		_need(
			SPARK_EP_TEXT,
			points >= SPARK_EP,
			PROGRESS_TEXT % [mini(points, SPARK_EP), SPARK_EP],
		),
	]


## What the Spark of Mind needs, as one sentence for the help page.
func spark_how() -> String:
	var sense: String = PartTraits.trait_by_id(LATE_SENSE_EXAMPLE)["name"]
	var energy: String = PartTraits.trait_by_id(LATE_ENERGY_EXAMPLE)["name"]
	return PARTS_SPARK_HOW_TEXT % [SENSES_FOR_SPARK, sense, energy, SPARK_EP]


## The held trait of the tree at this place in held(), counted from 1, or "".
func held_at(tree_id: String, step: int) -> String:
	var count := 0
	for id: String in held():
		if PartTraits.trait_by_id(id)["tree"] == tree_id:
			count += 1
			if count == step:
				return id
	return ""


## The body plan of the starting drop: walker, coil, star or bell.
func body_plan() -> String:
	return _animal._plan


## The trait held on each limb, "" where none is.
func limbs() -> Dictionary:
	return {FRONT: _animal.now(FRONT), BACK: _animal.now(BACK)}


## The first part that holds the trait now, or "".
func part_of(trait_id: String) -> String:
	return _animal.part_of(trait_id)


## Whether the part can grow no more traits.
func is_full(part: String) -> bool:
	return _animal.is_full(part)


## The shortest list of traits to grow until one of them gives one of the abilities, or
## empty. It searches breadth first, looks at each trait once and does not change the
## growth.
func way_to(wanted: Array[String]) -> Array[String]:
	var gives := func(entry: Dictionary) -> bool:
		return (entry["abilities"] as Array).any(wanted.has)
	return _animal.search(gives, Animal.by_id, {})


## The shortest list of traits to grow that ends with trait_id, or empty when no order of
## growing reaches it. Like way_to(), it does not change the growth.
func way_to_trait(trait_id: String) -> Array[String]:
	var is_it := func(entry: Dictionary) -> bool: return entry["id"] == trait_id
	return _animal.search(is_it, Animal.by_id, {})


## The ids of every trait some order of growing reaches from here. Like way_to() it looks
## at each trait once, but at a gut once for each food and at an energy once for each gut.
func reachable() -> Array[String]:
	var reached := {}
	var never := func(_entry: Dictionary) -> bool: return false
	_animal.search(never, Animal.by_id_and_chain, reached)
	var ids: Array[String] = []
	ids.assign(reached.keys())
	return ids


func _part_for(trait_id: String, part: String) -> String:
	if part != "":
		return part
	var entry := PartTraits.trait_by_id(trait_id)
	for where: String in entry["parts"]:
		if not _animal.origin(where, entry).is_empty():
			return where
	return ""


## The held traits that change stats and give abilities in the biome: not useless there,
## and not a gut or energy that no longer fits.
func _working_in(biome: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in held():
		if not PartTraits.is_useless_in(id, biome) and _animal.works(id):
			found.append(id)
	return found


func _ability_need(text: String, ability: String) -> Dictionary:
	for id: String in _working_in(""):
		if (PartTraits.trait_by_id(id)["abilities"] as Array).has(ability):
			return _need(text, true, HELD_TEXT % PartTraits.trait_by_id(id)["name"])
	return _need(text, false, NOT_YET_TEXT)


func _need(text: String, met: bool, progress: String) -> Dictionary:
	return {"text": text, "met": met, "progress": progress}


## The traits on the parts and the rules for what grows next, apart from what the game asks
## of PartGrowth, so the search can copy it.
class Animal:
	var _plan: String
	var _dials: Dictionary
	## Part id to every trait ever grown there, oldest first.
	var _parts: Dictionary = {}
	var _grown := 0
	## Held trait ids as keys, rebuilt after each growth.
	var _held: Dictionary = {}
	var _held_ready := false
	## Trait id to whether the planet lets it grow. Copies share it.
	var _planet_ok: Dictionary = {}
	## Whether every planet need counts as met.
	var _any_planet := false

	func _init(plan: String, dials: Dictionary) -> void:
		_plan = plan
		_dials = dials
		for tree: String in PartTraits.trees():
			for part: String in PartTraits.parts_of(tree):
				_parts[part] = [] as Array[String]

	func now(part: String) -> String:
		var grown: Array[String] = _parts[part]
		return "" if grown.is_empty() else grown.back()

	## Ids as keys. Limbs, food, gut and energy hold their last trait; every other part
	## holds all it has grown, except a trait whose swap family grew again after it.
	func held_set() -> Dictionary:
		if _held_ready:
			return _held
		_held = {}
		for part: String in _parts:
			var grown: Array[String] = _parts[part]
			if _is_one(part):
				if not grown.is_empty():
					_held[grown.back()] = true
				continue
			for index: int in grown.size():
				var family := PartTraits.swap_family(grown[index])
				var later := grown.slice(index + 1)
				if not later.any(family.has):
					_held[grown[index]] = true
		_held_ready = true
		return _held

	## The trait that growing id in the part takes the place of, or "".
	func replaced(part: String, id: String) -> String:
		if _is_one(part):
			return now(part)
		var family := PartTraits.swap_family(id)
		var holds := held_set()
		for grown: String in _parts[part]:
			if family.has(grown) and holds.has(grown):
				return grown
		return ""

	func price(part: String) -> int:
		var count: int = (_parts[part] as Array).size()
		return PART_COSTS[mini(count, PART_COSTS.size() - 1)] + PER_GROWN * _grown

	## A part of the Body and the breath are fully grown after five traits. The senses,
	## food, gut and energy can change for ever.
	func is_full(part: String) -> bool:
		var fills := PartTraits.tree_of(part) == BODY or part == BREATH
		return fills and (_parts[part] as Array).size() >= PART_COSTS.size()

	func part_of(id: String) -> String:
		if not held_set().has(id):
			return ""
		for part: String in _parts:
			if (_parts[part] as Array).has(id) and (not _is_one(part) or now(part) == id):
				return part
		return ""

	## Whether the first limb trait would grow on both limbs.
	func grows_on_both_limbs(entry: Dictionary) -> bool:
		return _no_limbs() and (entry["parts"] as Array).has(FRONT) and entry["parts"].has(BACK)

	## Whether a held trait gives its stats and abilities: false for a gut or energy that
	## no longer fits the food or gut.
	func works(id: String) -> bool:
		var part: String = PartTraits.trait_by_id(id)["parts"][0]
		return not CHAIN.has(part) or _allowed(PartTraits.trait_by_id(id))

	## {"kind", "id"}: why the trait can grow in the part now, or empty when it cannot.
	func origin(part: String, entry: Dictionary) -> Dictionary:
		if is_full(part) or not _allowed(entry):
			return {}
		if _is_one(part):
			return _origin_in_one(part, entry)
		return _origin_side_by_side(part, entry)

	## A part that holds one trait: the new one takes the place of the old.
	func _origin_in_one(part: String, entry: Dictionary) -> Dictionary:
		var here := now(part)
		if here == entry["id"]:
			return {}
		var other := _bridge(part, entry)
		if here == "":
			return _rooted(entry) if other == "" else _why(BRIDGE, other)
		if (entry["from"] as Array).has(here):
			return _why(GROWS_FROM, here)
		if other != "":
			return _why(BRIDGE, other)
		# A gut or energy that no longer fits may start over.
		return {} if _fits(part) else _rooted(entry)

	## A part that collects traits, apart from the swap families.
	func _origin_side_by_side(part: String, entry: Dictionary) -> Dictionary:
		var from: Array = entry["from"]
		var holds := held_set()
		if holds.has(entry["id"]):
			return {}
		var old := replaced(part, entry["id"])
		if old != "":
			if from.has(old):
				return _why(GROWS_FROM, old)
			var bridged := _bridge(part, entry)
			return {} if bridged == "" else _why(BRIDGE, bridged)
		for source: String in from:
			if source != PartTraits.EVERYONE and holds.has(source):
				var same_part: bool = PartTraits.trait_by_id(source)["parts"].has(part)
				return _why(GROWS_FROM if same_part else BRIDGE, source)
		return _rooted(entry)

	## The first limb trait grows on every limb it fits.
	func grow(part: String, id: String) -> void:
		var entry := PartTraits.trait_by_id(id)
		if LIMBS.has(part) and _no_limbs():
			for limb: String in entry["parts"]:
				(_parts[limb] as Array).append(id)
		else:
			(_parts[part] as Array).append(id)
		_grown += 1
		_held_ready = false

	## Breadth first from here, looking at each trait once: the ids to grow until one gives
	## one of the wanted abilities, or empty. seen collects every trait it looked at.
	## key_of(animal, id) decides when two growths count as the same look.
	func search(is_goal: Callable, key_of: Callable, reached: Dictionary) -> Array[String]:
		var seen := {}
		var line: Array[Animal] = [self]
		var ways: Array[Array] = [[] as Array[String]]
		var growable := _growable_here()
		var index := 0
		while index < line.size():
			var at := line[index]
			var way: Array[String] = ways[index]
			index += 1
			for part: String in growable:
				if at.is_full(part):
					continue
				for entry: Dictionary in growable[part]:
					var id: String = entry["id"]
					var key: String = key_of.call(at, id)
					if seen.has(key) or at.origin(part, entry).is_empty():
						continue
					seen[key] = true
					reached[id] = true
					var next: Array[String] = way.duplicate()
					next.append(id)
					if is_goal.call(entry):
						return next
					var grown := at._copy()
					grown.grow(part, id)
					line.append(grown)
					ways.append(next)
		return [] as Array[String]

	## Part id to the traits on it that this planet lets grow.
	func _growable_here() -> Dictionary:
		var found := {}
		for part: String in _parts:
			var entries: Array[Dictionary] = []
			for entry: Dictionary in PartTraits.on_part(part):
				if _planet_lets_grow(entry):
					entries.append(entry)
			found[part] = entries
		return found

	## Each trait once.
	static func by_id(_at: Animal, id: String) -> String:
		return id

	## Each trait once, but a gut once for each food and an energy once for each gut, since
	## what a gut or an energy opens depends on them.
	static func by_id_and_chain(at: Animal, id: String) -> String:
		var part: String = PartTraits.trait_by_id(id)["parts"][0]
		var index := CHAIN.find(part)
		if index <= 0:
			return id
		return "%s/%s" % [id, at.now(CHAIN[index - 1])]

	func _copy() -> Animal:
		var copy := Animal.new(_plan, _dials)
		for part: String in _parts:
			copy._parts[part] = (_parts[part] as Array[String]).duplicate()
		copy._grown = _grown
		copy._planet_ok = _planet_ok
		copy._any_planet = _any_planet
		return copy

	func _is_one(part: String) -> bool:
		return PartTraits.one_at_a_time().has(part)

	func _no_limbs() -> bool:
		return now(FRONT) == "" and now(BACK) == ""

	## Whether the planet and the animal meet what the trait needs. Every energy also
	## needs a gut.
	func _allowed(entry: Dictionary) -> bool:
		if entry["parts"][0] == ENERGY and now(GUT) == "":
			return false
		if not _planet_lets_grow(entry):
			return false
		var needs: Dictionary = entry.get("needs", {})
		for key: String in needs:
			if key != NEEDS_PLANET and not _meets(key, needs[key]):
				return false
		return true

	func _planet_lets_grow(entry: Dictionary) -> bool:
		if _any_planet:
			return true
		var id: String = entry["id"]
		if not _planet_ok.has(id):
			var planet: Dictionary = entry.get("needs", {}).get(NEEDS_PLANET, {})
			_planet_ok[id] = Conditions.meets(_dials, planet)
		return _planet_ok[id]

	## planet: what Conditions.meets() reads. eats: the held food eats one of them. gut,
	## food, front, back: the part holds one of the ids now. any_of: one of the listed
	## needs is met.
	func _meets(key: String, need: Variant) -> bool:
		match key:
			NEEDS_PLANET:
				return _any_planet or Conditions.meets(_dials, need)
			NEEDS_EATS:
				var food: Dictionary = PartTraits.trait_by_id(now(FOOD))
				return (food.get("eats", []) as Array).any((need as Array).has)
			NEEDS_ANY_OF:
				return (need as Array).any(_meets_all)
		return (need as Array).has(now(key))

	func _meets_all(needs: Dictionary) -> bool:
		for key: String in needs:
			if not _meets(key, needs[key]):
				return false
		return true

	## False when the food changed and this gut or energy no longer suits it.
	func _fits(part: String) -> bool:
		if not CHAIN.has(part) or now(part) == "":
			return true
		return _allowed(PartTraits.trait_by_id(now(part)))

	## A held trait of another part that opens this one, or "". Legs never open arms, and a
	## limb with Four Wings, Sky Wings or Tool Hands stays what it is.
	func _bridge(part: String, entry: Dictionary) -> String:
		if PartTraits.no_bridge_from().has(now(part)):
			return ""
		var holds := held_set()
		for source: String in entry["from"]:
			if source == PartTraits.EVERYONE or not holds.has(source):
				continue
			var source_parts: Array = PartTraits.trait_by_id(source)["parts"]
			if source_parts.has(part):
				continue
			if LIMBS.has(part) and LIMBS.has(source_parts[0]):
				continue
			return source
		return ""

	## Open to every animal, or by the plan: its first traits from the start, its more
	## traits while it holds a trait of the Body tree.
	func _rooted(entry: Dictionary) -> Dictionary:
		if (entry["from"] as Array).has(PartTraits.EVERYONE):
			return _why(EVERYONE, "")
		var start := PartTraits.starts(_plan)
		if (start["first"] as Array).has(entry["id"]):
			return _why(PLAN, "")
		if (start["more"] as Array).has(entry["id"]) and _holds_body():
			return _why(PLAN, "")
		return {}

	func _holds_body() -> bool:
		for id: String in held_set():
			if PartTraits.trait_by_id(id)["tree"] == BODY:
				return true
		return false

	func _why(kind: String, id: String) -> Dictionary:
		return {"kind": kind, "id": id}
