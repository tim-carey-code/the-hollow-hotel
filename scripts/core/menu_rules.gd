class_name MenuRules
## Scene-free menu options and default-focus indices, so the pause stack can be
## asserted without loading UI scenes (tests/run.gd).

static func pause_options(clock_speed: String, reduce_flashes: bool, reduce_shake: bool) -> Array[String]:
	return [
		"Save game",
		"Export save file",
		"Import save file",
		"Reduce flashes: " + ("ON" if reduce_flashes else "off"),
		"Reduce screen shake: " + ("ON" if reduce_shake else "off"),
		"Sound and settings",
		"Clock speed: " + clock_speed.capitalize(),
		"Look in your satchel",
		"Quit to title",
		"Resume",
	]

static func pause_default_index(options: Array) -> int:
	return options.find("Resume")

static func quit_confirm_options() -> Array[String]:
	return ["Save and quit", "Cancel"]

static func quit_confirm_default_index(options: Array) -> int:
	return options.find("Cancel")
