## The story of a seed: its planet, what its life is built from, then each starting trait,
## each with the cause behind it. Every cause comes from a "requires" in data/traits.json
## or data/chemistries.json, so the story changes only when the generators or the data change.
##
##   for line in Story.tell(42, true): print(line)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

## One word per level, from LEVEL_MIN to LEVEL_MAX.
const LEVEL_WORDS := {
	"temperature": ["frozen", "cold", "mild", "warm", "hot"],
	"light": ["dark", "dim", "twilit", "bright", "blinding"],
	"gravity": ["floaty", "springy", "medium", "heavy", "crushing"],
	"radiation": ["shielded", "calm", "glowing", "harsh", "searing"],
	"atmosphere": ["airless", "thin-aired", "fair-aired", "thick-aired", "soupy-aired"],
}
const LIQUID_WORDS := {
	"water": "water seas",
	"ammonia": "ammonia seas",
	"methane": "methane seas",
	"molten_rock": "lava seas",
	"none": "no seas",
}
const ANYWHERE := "possible anywhere"
const NOTHING_ELSE_FITS := "because no other chemistry fits the planet"


static func tell(world_seed: int, mild: bool) -> PackedStringArray:
	var planet := PlanetGenerator.generate(world_seed, mild)
	var chemistry := ChemistryPicker.chemistry(world_seed, planet)
	var chemistry_id: String = chemistry["id"]
	var lines := PackedStringArray([_planet_line(planet), _chemistry_line(chemistry, planet)])
	for entry: Dictionary in TraitPicker.starting_traits(world_seed, planet, chemistry_id):
		lines.append(_trait_line(entry, planet, chemistry_id))
	return lines


static func _planet_line(planet: Planet) -> String:
	var parts := PackedStringArray()
	for dial: String in Planet.LEVEL_DIALS:
		var level: int = planet.get(dial)
		parts.append("%s (%s %d)" % [LEVEL_WORDS[dial][level], dial, level])
	parts.append(LIQUID_WORDS[planet.liquid])
	parts.append("rich in %s" % ", ".join(planet.geology))
	return "Planet: %s." % ", ".join(parts)


static func _chemistry_line(chemistry: Dictionary, planet: Planet) -> String:
	var head := "%s life" % chemistry["name"]
	var requires: Dictionary = chemistry["requires"]
	# Only the fallback chemistry is picked on a planet that does not meet its requires.
	if not Conditions.meets(planet.to_dict(), requires):
		return "%s — %s." % [head, NOTHING_ELSE_FITS]
	return "%s — because %s." % [head, _causes(requires, planet, chemistry["id"])]


## Why the planet allows the trait: "because …", or ANYWHERE when it requires nothing.
static func trait_cause(entry: Dictionary, planet: Planet, chemistry_id: String) -> String:
	var requires: Dictionary = entry["requires"]
	if requires.is_empty():
		return ANYWHERE
	return "because %s" % _causes(requires, planet, chemistry_id)


static func _trait_line(entry: Dictionary, planet: Planet, chemistry_id: String) -> String:
	var head := "%s (%s)" % [entry["name"], entry["kind"]]
	return "%s — %s." % [head, trait_cause(entry, planet, chemistry_id)]


static func _causes(requires: Dictionary, planet: Planet, chemistry_id: String) -> String:
	var causes := PackedStringArray()
	for dial: String in requires:
		causes.append(_cause(dial, requires[dial], planet, chemistry_id))
	return " and ".join(causes)


static func _cause(
	dial: String, condition: Dictionary, planet: Planet, chemistry_id: String
) -> String:
	if dial == Conditions.CHEMISTRY_DIAL:
		return "life is %s" % chemistry_id
	if dial == Planet.LIQUID_DIAL:
		return "there are no seas" if planet.liquid == "none" else "the seas are %s" % planet.liquid
	if dial == Planet.GEOLOGY_DIAL:
		var matched: Array = condition["any"].filter(
			func(material: String) -> bool: return planet.geology.has(material)
		)
		return "the planet is rich in %s" % ", ".join(matched)
	var level: int = planet.get(dial)
	if condition.has("min") and condition.has("max"):
		return "%s is %d (needs %d to %d)" % [dial, level, condition["min"], condition["max"]]
	if condition.has("min"):
		return "%s is %d (needs %d or more)" % [dial, level, condition["min"]]
	return "%s is %d (needs %d or less)" % [dial, level, condition["max"]]
