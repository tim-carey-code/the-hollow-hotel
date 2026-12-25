extends SceneTree
## tools/audit_bindings.gd — headless binding audit (exit code 1 on any problem).
##   godot --headless --path . --script res://tools/audit_bindings.gd
## Every gameplay action in the project InputMap must have BOTH a keyboard (or mouse)
## binding and a gamepad binding, no two actions may share an exact event, and the
## actions the game needs at runtime must be defined in project.godot (not only
## registered by the Game autoload, which tests running under --script never load).
## `advance` is E2E-only and registered at runtime, so it is not audited here.

const REQUIRED := [&"move_left", &"move_right", &"move_up", &"move_down",
	&"interact", &"cancel", &"ledger", &"requests"]

func _initialize() -> void:
	var problems := PackedStringArray()
	for action: StringName in REQUIRED:
		if not InputMap.has_action(action):
			problems.append("%s: action missing from project.godot [input]" % action)
	var actions: Array = InputMap.get_actions().filter(
		func(a): return not String(a).begins_with("ui_"))
	for i in actions.size():
		var action: StringName = actions[i]
		var events: Array = InputMap.action_get_events(action)
		if not events.any(func(e): return e is InputEventKey or e is InputEventMouseButton):
			problems.append("%s: no keyboard or mouse binding" % action)
		if not events.any(func(e): return e is InputEventJoypadButton or e is InputEventJoypadMotion):
			problems.append("%s: no gamepad binding" % action)
		for other: StringName in actions.slice(i + 1):
			for e: InputEvent in events:
				for o: InputEvent in InputMap.action_get_events(other):
					if e.is_match(o, true):
						problems.append("%s and %s share %s" % [action, other, e.as_text()])
	for p: String in problems:
		printerr("BINDING: ", p)
	print("Binding audit: %d actions, %d problems" % [actions.size(), problems.size()])
	quit(1 if problems.size() > 0 else 0)
