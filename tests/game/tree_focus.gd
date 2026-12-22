## For tests that open the skill tree on a trait: its card must show on the screen, whole
## in the scroll area and above the open sheet.
##
##   var problems := TreeFocus.card_problems(screen, id)
##   assert_true(problems.is_empty(), "; ".join(problems))
extends RefCounted


## Each way the card of trait_id misses the screen, one line each. Empty if it shows.
static func card_problems(screen: Control, trait_id: String) -> Array[String]:
	var found: Array[String] = []
	var card := screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Control
	var rect := card.get_global_rect()
	var area := (screen.get_node("%Scroll") as Control).get_global_rect()
	if not area.encloses(rect):
		found.append("%s: card %s not inside the scroll area %s" % [trait_id, rect, area])
	var sheet := screen.get_node("%Sheet") as Control
	if not sheet.visible:
		found.append("%s: no sheet open" % trait_id)
	elif rect.end.y > sheet.get_global_rect().position.y:
		var sheet_top := sheet.get_global_rect().position.y
		found.append(
			"%s: card bottom %d below the sheet top %d" % [trait_id, rect.end.y, sheet_top]
		)
	return found
