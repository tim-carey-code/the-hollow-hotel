class_name MenuRules
## Scene-free menu options and default-focus indices, so the pause stack can be
## asserted without loading UI scenes (tests/run.gd).

static func pause_options(clock_speed: String, reduce_flashes: bool, reduce_shake: bool, cloud_enabled: bool = false) -> Array[String]:
	var out: Array[String] = [
		"Save game",
		"Export save file",
		"Import save file",
		"Reduce flashes: " + ("ON" if reduce_flashes else "off"),
		"Reduce screen shake: " + ("ON" if reduce_shake else "off"),
		"Sound and settings",
		"Clock speed: " + clock_speed.capitalize(),
		"Look in your satchel",
	]
	if cloud_enabled:
		out.append("Cloud Saves")
	out.append_array(["Quit to title", "Resume"])
	return out

static func pause_default_index(options: Array) -> int:
	return options.find("Resume")

static func quit_confirm_options() -> Array[String]:
	return ["Save and quit", "Cancel"]

static func quit_confirm_default_index(options: Array) -> int:
	return options.find("Cancel")

static func loud_label(reduce_loud: bool) -> String:
	return "Reduce sudden loud sounds: " + ("ON" if reduce_loud else "off")

static func title_labels(has_save: bool, reduce_loud: bool, cloud_enabled: bool = false) -> Array[String]:
	var out: Array[String] = []
	if has_save:
		out.append("Continue")
	out.append("New Game")
	out.append("Sound and settings")
	out.append(loud_label(reduce_loud))
	out.append("Credits")
	if cloud_enabled:
		out.append("Cloud Saves")
	out.append("Import Save File")
	return out

static func title_default_index(_has_save: bool) -> int:
	return 0

static func title_import_index(has_save: bool, reduce_loud: bool = false, cloud_enabled: bool = false) -> int:
	return title_labels(has_save, reduce_loud, cloud_enabled).find("Import Save File")
