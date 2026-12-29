## A button lower than a thumb wants, whose tap area reaches REACH px past it on every side,
## such as a part button of the Evolve screen.
##
##   var button := ReachButton.new()
##   button.custom_minimum_size.y = 64
extends Button

const REACH := 4.0


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
