extends Node
## Autoload "Game": owns the GameState, saving, input actions and the E2E debug feed.

var state := GameState.new()
var ui_open := 0
var start_mode := "new"      # new | continue
var debug_world: Dictionary = {}
var _e2e := false
var _timer := 0.0

signal toast(text: String)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_actions()
	state.message.connect(func(t: String) -> void: toast.emit(t))
	state.new_game()
	_e2e = Platform.e2e_enabled()

func _ensure_actions() -> void:
	for pair: Array in [["advance", KEY_TAB], ["ledger", KEY_J]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var ev := InputEventKey.new()
			ev.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], ev)

func busy() -> bool:
	return ui_open > 0

func new_game() -> void:
	state.new_game()

func load_game() -> bool:
	var d := SaveManager.read()
	if d.is_empty():
		return false
	return state.from_dict(d)

func import_text(text: String) -> bool:
	var d := SaveManager.parse(text)
	if d.is_empty() or not state.from_dict(d):
		return false
	save()
	return true

func save() -> void:
	SaveManager.write(state.to_dict())

func _process(delta: float) -> void:
	if not _e2e:
		return
	_timer += delta
	if _timer < 0.1:
		return
	_timer = 0.0
	var d := state.to_dict()
	d["ui_open"] = ui_open
	d["world"] = debug_world
	Platform.publish_debug(d)
