extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## The widest number a hex can show: "9.9k" has the most characters, "999" none narrower.
const WIDEST_NUMBERS: Array[int] = [999, 9999, 9900, 8800, 10000]


func test_short_number_is_plain_below_a_thousand_then_rounds_down_to_thousands() -> void:
	assert_eq(HexBoard.short_number(0), "0")
	assert_eq(HexBoard.short_number(950), "950")
	assert_eq(HexBoard.short_number(999), "999")
	assert_eq(HexBoard.short_number(1000), "1k")
	assert_eq(HexBoard.short_number(1099), "1k", "rounds down and drops .0")
	assert_eq(HexBoard.short_number(8200), "8.2k")
	assert_eq(HexBoard.short_number(8299), "8.2k", "rounds down")
	assert_eq(HexBoard.short_number(9999), "9.9k", "never shows more than there is")
	assert_eq(HexBoard.short_number(10000), "10k")
	assert_eq(HexBoard.short_number(99999), "99k")


## On a 720 px wide board, every number fits inside a full circle, and in a shared
## region it fits its half of the hex, so the two numbers never overlap.
func test_the_widest_number_fits_a_full_circle_and_half_a_shared_hex() -> void:
	var board: Control = HexBoard.new()
	board.size = Vector2(720, 2000)
	var radius: float = board.call("_radius")
	var font := ThemeDB.fallback_font
	var circle := 2.0 * radius * HexBoard.MAX_CIRCLE
	var half_hex := 2.0 * HexBoard.SHARED_SHIFT * radius
	for number: int in WIDEST_NUMBERS:
		var text := HexBoard.short_number(number)
		var width := (
			font
			. get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HexBoard.NUMBER_SIZE)
			. x
		)
		assert_true(width < circle, "%s is %.0f px, the circle %.0f" % [text, width, circle])
		assert_true(width < half_hex, "%s is %.0f px, half a hex %.0f" % [text, width, half_hex])
	board.free()
