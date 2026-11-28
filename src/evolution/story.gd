## The story of a seed: its planet, then each starting trait with the cause behind it.
## Every cause comes from the trait's "requires" in data/traits.json, so the story
## changes only when the generators or the data change.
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


static func tell(world_seed: int, mild: bool) -> PackedStringArray:
	var planet := PlanetGenerator.generate(world_seed, mild)
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var lines := PackedStringArray([_planet_line(planet)])
	for entry: Dictionary in TraitPicker.starting_traits(world_seed, planet, chemistry_id):
		lines.append(_trait_line(entry, planet, chemistry_id))
	return lines


static func _planet_line(planet: Planet) -> String:
	var parts := PackedStringArray()
	for dial: String in Planet.LEVEL_DIALS:
		var level: int = planet.get(dial)
		parts.append("%s (%s %d)" % [LEVEL_WORDS[dial][level], dial, level])
	parts.append(LIQUID_WORDS[planet.liquid])
	return "Planet: %s." % ", ".join(parts)


static func _trait_line(entry: Dictionary, planet: Planet, chemistry_id: String) -> String:
	var head := "%s (%s)" % [entry["name"], entry["kind"]]
	var requires: Dictionary = entry["requires"]
	if requires.is_empty():
		return "%s — %s." % [head, ANYWHERE]
	var causes := PackedStringArray()
	for dial: String in requires:
		causes.append(_cause(dial, requires[dial], planet, chemistry_id))
	return "%s — because %s." % [head, " and ".join(causes)]


static func _cause(
	dial: String, condition: Dictionary, planet: Planet, chemistry_id: String
) -> String:
	if dial == Conditions.CHEMISTRY_DIAL:
		return "life is built from %s" % chemistry_id
	if dial == Planet.LIQUID_DIAL:
		return "there are no seas" if planet.liquid == "none" else "the seas are %s" % planet.liquid
	if dial == Planet.GEOLOGY_DIAL:
		return "the planet is rich in %s" % ", ".join(planet.geology)
	var level: int = planet.get(dial)
	if condition.has("min") and condition.has("max"):
		return "%s is %d (needs %d to %d)" % [dial, level, condition["min"], condition["max"]]
	if condition.has("min"):
		return "%s is %d (needs %d or more)" % [dial, level, condition["min"]]
	return "%s is %d (needs %d or less)" % [dial, level, condition["max"]]
