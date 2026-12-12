## Records of the species' total population: the first time the total reaches a mark of
## MARKS, the species gets POINTS. Each mark is about double the last, so this source of
## points flattens fast. A mark pays once a game, see GameState.records_passed.
##
##   game.records_passed = Records.passed(game.total_population())
extends RefCounted

const MARKS: Array[int] = [1000, 2000, 5000, 10000, 20000, 50000, 100000, 200000, 500000, 1000000]
const POINTS := 3


## How many of MARKS the total reaches.
static func passed(total: int) -> int:
	var count := 0
	for mark: int in MARKS:
		if total >= mark:
			count += 1
	return count
