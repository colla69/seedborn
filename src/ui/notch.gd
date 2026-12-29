## The height of the phone's notch or status bar over the top of the view, so a screen can
## keep its top buttons out from under it.
##
##   var top := MARGIN + Notch.height(self)
extends RefCounted


## The notch's height in the viewport pixels of item. Only a phone reports one.
static func height(item: CanvasItem) -> float:
	if not OS.has_feature("mobile") or not item.is_inside_tree():
		return 0.0
	var window := DisplayServer.window_get_size()
	if window.y <= 0:
		return 0.0
	var safe_top := float(DisplayServer.get_display_safe_area().position.y)
	return maxf(safe_top, 0.0) * item.get_viewport_rect().size.y / float(window.y)
