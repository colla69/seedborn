## The text an event banner shows when pressed: what the event is, what it changes and
## why it can happen on this planet.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")


static func text(game: GameState, event: Dictionary) -> String:
	var type: Dictionary = game.event_types[event["event_id"]]
	var lines: Array[String] = [
		type["name"],
		type["description"],
		(
			"%s for %s"
			% [
				ConditionIcons.changes(type["modifiers"]),
				GameState.years_text(int(type["duration"]))
			]
		),
	]
	var cause := _cause_text(game, type["requires"])
	if not cause.is_empty():
		lines.append(cause)
	return "\n".join(lines)


## Such as "because radiation is 3", from the planet dials the requires names. Empty when
## the event can strike on any planet.
static func _cause_text(game: GameState, requires: Dictionary) -> String:
	var planet_dials: Dictionary = game.planet.to_dict()
	var parts: Array[String] = []
	for dial: String in _cause_dials(requires, planet_dials):
		parts.append("%s is %s" % [dial, _dial_text(planet_dials[dial])])
	if parts.is_empty():
		return ""
	return "because %s" % " and ".join(parts)


## The dials requires names, with only the first met option of an any_of.
static func _cause_dials(requires: Dictionary, planet_dials: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for key: String in requires:
		if key != Conditions.ANY_OF:
			found.append(key)
			continue
		for option: Dictionary in requires[key]:
			if Conditions.meets(planet_dials, option):
				found.append_array(_cause_dials(option, planet_dials))
				break
	return found


static func _dial_text(value: Variant) -> String:
	if value is Array:
		return "/".join(value)
	return str(value)
