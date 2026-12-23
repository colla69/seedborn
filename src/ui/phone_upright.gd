## Whether a phone is held sideways in the web build. On a phone the game is upright
## only (research/concept.md, 23 Dec 2026). A browser cannot lock the orientation, so the
## page script in html/head_include of the "Web" preset in export_presets.cfg keeps the
## upright size while the phone is sideways, covers the game with a page that asks to turn
## the phone back, and sets window.__seedbornSideways. The map holds its clock meanwhile.
##
##   if PhoneUpright.is_sideways():
##       return false
extends RefCounted

## Stands in for the page in a headless test: true acts as a phone held sideways.
static var stand_in_sideways := false

static var _window: JavaScriptObject = null


## True while the page says the phone is sideways. False in every build but the web one.
static func is_sideways() -> bool:
	if stand_in_sideways:
		return true
	if not OS.has_feature("web"):
		return false
	if _window == null:
		_window = JavaScriptBridge.get_interface("window")
	# Undefined on a page that is not a phone, where the script does nothing.
	return _window.get("__seedbornSideways") == true
