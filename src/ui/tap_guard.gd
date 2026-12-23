## Keeps a button disabled for a moment after it shows, so a tap already on its way, meant
## for whatever lay there before, does nothing.
##
##   TapGuard.hold(%NewGameButton)
extends RefCounted

const TAP_GUARD_SECONDS := 1.0
const TIMER_NAME := "TapGuardTimer"


## Disables button now and enables it TAP_GUARD_SECONDS later. The timer is the button's
## child, so it goes with the button when the screen is freed earlier. The button must be
## inside the tree.
static func hold(button: BaseButton) -> void:
	button.disabled = true
	var old := button.get_node_or_null(TIMER_NAME)
	if old != null:
		button.remove_child(old)
		old.queue_free()
	var timer := Timer.new()
	timer.name = TIMER_NAME
	timer.one_shot = true
	timer.wait_time = TAP_GUARD_SECONDS
	timer.timeout.connect(_release.bind(button, timer))
	button.add_child(timer)
	timer.start()


static func _release(button: BaseButton, timer: Timer) -> void:
	button.disabled = false
	button.remove_child(timer)
	timer.queue_free()
