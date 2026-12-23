## The drawers of the Body parts, such as fins, legs or a shell, by part id. A drawer is a
## Callable that CreaturePainter calls with (painter, behind, front, places, palette, part):
## it adds shapes to behind (under the trunk) or front (over it), at the places of the
## plan, such as places["legs"], and never asks which plan it is on.
extends RefCounted


## Part id → its drawer. The issue for the Body parts fills it.
static func drawers() -> Dictionary:
	return {}
