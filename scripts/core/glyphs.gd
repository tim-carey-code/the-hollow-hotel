class_name Glyphs
extends RefCounted
## Device-aware prompt labels (Steam Deck / gamepad work). The Game autoload's
## _input hook calls note_device() on every event; HUD and dialogue text ask
## label() so a pad player sees pad labels without a restart. Keyboard labels
## must stay byte-identical to the pre-gamepad strings — e2e ui_audit asserts
## "Requests 0 (R)" and friends.

const KEYBOARD := "keyboard"
const GAMEPAD := "gamepad"

static var last_device := KEYBOARD

static func note_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		last_device = GAMEPAD
	elif event is InputEventKey or event is InputEventMouse:
		last_device = KEYBOARD

static func using_pad() -> bool:
	return last_device == GAMEPAD

## Short prompt label for an action, e.g. label(&"interact") == "E" or "A".
static func label(action: StringName) -> String:
	match action:
		&"interact":
			return "A" if using_pad() else "E"
		&"cancel":
			return "B" if using_pad() else "Esc"
		&"ledger":
			return "R1" if using_pad() else "J"
		&"requests":
			return "L1" if using_pad() else "R"
		&"scroll":
			return "stick or D-pad" if using_pad() else "W/S or mouse wheel"
	return ""
