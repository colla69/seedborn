## The map's one light, from the top left. A cliff lights its high side by it, and props
## shade themselves by it.
##   var alpha := 0.3 + 0.7 * MapLight.facing(Vector2.UP)
extends RefCounted

## The way the light travels: from the top left to the bottom right. Vector2(1, 1)
## normalized, which a constant cannot call.
const DIRECTION := Vector2.ONE / sqrt(2.0)


## 0 for a face turned away from the light, 1 for a face turned to it.
static func facing(normal: Vector2) -> float:
	return (1.0 - normal.normalized().dot(DIRECTION)) / 2.0
