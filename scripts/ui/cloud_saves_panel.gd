class_name CloudSavesPanel
extends CanvasLayer
## "Cloud Saves" dialog for the title and pause menus: `await CloudSavesPanel.open(parent)`.

signal closed

var _panel: PanelContainer
var _account_label: Label
var _status_label: Label
var _info_label: Label
var _email_row: HBoxContainer
var _email_edit: LineEdit
var _buttons_box: VBoxContainer
var _buttons: Array[Button] = []
var _labels: Array[String] = []
var _keys: Array[String] = []
var _refresh_count := 0
var _confirm_signout := false
var _released := false
var _ui_released := false

static func open(parent: Node) -> void:
	var page := CloudSavesPanel.new()
	parent.add_child(page)
	await page.closed
	page.queue_free()

func _ready() -> void:
	layer = 46
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.ui_open += 1
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.055, 0.08, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.theme = UiTheme.make()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 390
	v.add_theme_constant_override("separation", 7)
	_panel.add_child(v)
	var title := Label.new()
	title.text = "Cloud Saves"
	UiTheme.set_font(title, 16)
	title.add_theme_color_override("font_color", Color("#F4C77D"))
	v.add_child(title)
	_account_label = Label.new()
	_account_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_account_label)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(370, 0)
	_status_label.add_theme_color_override("font_color", Color("#83C0BA"))
	v.add_child(_status_label)
	_info_label = Label.new()
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(370, 0)
	v.add_child(_info_label)
	_email_row = HBoxContainer.new()
	v.add_child(_email_row)
	var email_label := Label.new()
	email_label.text = "Email"
	_email_row.add_child(email_label)
	_email_edit = LineEdit.new()
	_email_edit.placeholder_text = "you@example.com"
	_email_edit.custom_minimum_size.x = 285
	_email_edit.max_length = 254
	_email_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_email_edit.text_submitted.connect(func(_text: String) -> void: _send_link())
	_email_edit.focus_entered.connect(_publish)
	_email_row.add_child(_email_edit)
	_buttons_box = VBoxContainer.new()
	_buttons_box.add_theme_constant_override("separation", 3)
	v.add_child(_buttons_box)
	var hint := Label.new()
	hint.text = "Sign-in is passwordless. Only enrolled accounts can save to the cloud."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(370, 0)
	hint.add_theme_color_override("font_color", Color("#A9B8B4"))
	v.add_child(hint)
	CloudSaves.changed.connect(_refresh)
	_refresh()

func _focus_after_frame(control: Control) -> void:
	await get_tree().process_frame
	if is_inside_tree() and is_instance_valid(control) and control.is_inside_tree():
		control.grab_focus()

func _add_button(text: String, cb: Callable, key: String = "") -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	_buttons_box.add_child(b)
	_buttons.append(b)
	_labels.append(text)
	_keys.append(key)
	b.focus_entered.connect(_publish)

func _refresh() -> void:
	if not is_inside_tree():
		return
	var signed_in := CloudSaves.is_signed_in()
	var was_email_focus := _email_edit.has_focus()
	var prior_key := ""
	var focused_owner := get_viewport().gui_get_focus_owner()
	for i in _buttons.size():
		if _buttons[i] == focused_owner and i < _keys.size():
			prior_key = _keys[i]
			break
	_account_label.text = ("Signed in as " + CloudSaves.model.email) if signed_in else "Guest account"
	_email_row.visible = not signed_in
	_status_label.text = CloudSaves.status_text()
	if CloudSaves.notice != "":
		_status_label.text = CloudSaves.notice if CloudSaves.status_text() == "" else CloudSaves.notice + "\n" + CloudSaves.status_text()
	var info: Array[String] = []
	if signed_in:
		var saved_cloud := CloudSaves.cloud_saved_label()
		if CloudSaves.model.phase == "conflict":
			var remote_day := CloudSaves.conflict_cloud_day()
			var remote_info := "Cloud save: Day %d" % remote_day if remote_day > 0 else "Cloud save: unreadable"
			var saved_conflict_cloud := CloudSaves.conflict_cloud_saved_label()
			if remote_day > 0 and saved_conflict_cloud != "":
				remote_info += " · saved " + saved_conflict_cloud
			info.append(remote_info)
			var local_info := "This device: Day %d" % CloudSaves.local_day()
			var saved_guest := CloudSaves.guest_saved_label()
			if saved_guest != "" and CloudSaves.model.pending_payload == "":
				local_info += " · saved " + saved_guest
			info.append(local_info)
		else:
			var cloud_day := CloudSaves.cloud_day()
			if cloud_day > 0:
				var line := "Account save: Day %d" % cloud_day
				if CloudSaves.model.pending_payload != "":
					line += " · waiting to sync"
				elif saved_cloud != "":
					line += " · saved " + saved_cloud
				info.append(line)
			elif CloudSaves.model.phase == "empty":
				info.append("No cloud save yet.")
		if CloudSaves.has_guest_save():
			var guest_line := "This device: Day %d" % CloudSaves.guest_day()
			var saved_guest2 := CloudSaves.guest_saved_label()
			if saved_guest2 != "" and CloudSaves.model.phase != "conflict":
				guest_line += " · saved " + saved_guest2
			info.append(guest_line)
	_info_label.text = "\n".join(info)
	_info_label.visible = not info.is_empty()

	for old in _buttons:
		old.queue_free()
	_buttons.clear()
	_labels.clear()
	_keys.clear()
	if not signed_in:
		_add_button("Sending sign-in link…" if CloudSaves.sending_link else "Send sign-in link", _send_link, "send_link")
	else:
		var phase := CloudSaves.model.phase
		if CloudSaves.lock_denied:
			_add_button("Try again", _retry_pressed, "retry")
		elif phase == "conflict":
			_add_button("Keep this device's save (Day %d)" % CloudSaves.local_day(), _keep_device_pressed, "keep_device")
			var remote_day := CloudSaves.conflict_cloud_day()
			_add_button("Use cloud save (Day %d)" % remote_day if remote_day > 0 else "Use cloud save", _use_cloud_pressed, "use_cloud")
		elif phase == "blocked":
			if CloudSaves.model.recovery_payload != "":
				_add_button("Restore previous cloud save", _recover_pressed, "recover")
			if CloudSaves.model.cloud_payload != "":
				_add_button("Export cloud data", _export_cloud, "export_cloud")
			_add_button("Try again", _retry_pressed, "retry")
		elif phase in ["empty", "ready"]:
			if CloudSaves.model.pending_payload != "" and CloudSaves.model.phase == "ready":
				_add_button("Sync now", _sync_now_pressed, "sync_now")
			if CloudSaves.has_guest_save_for_upload():
				var verb := "Replace cloud save with this device's save" if CloudSaves.model.revision > 0 else "Upload this device's save"
				_add_button("%s (Day %d)" % [verb, CloudSaves.guest_day()], _upload_pressed, "upload")
		elif phase in ["offline", "needs_signin", "not_pilot", "error"]:
			_add_button("Try again", _retry_pressed, "retry")
		if CloudSaves.has_unsynced() and _confirm_signout:
			_add_button("Sign out without syncing", _discard_signout, "discard_signout")
			_add_button("Cancel sign-out", _cancel_signout, "cancel_signout")
		elif CloudSaves.is_signed_in():
			_add_button("Sign out", _sign_out_pressed, "sign_out")
	_add_button("Back", _close, "back")
	_refresh_count += 1
	var focus_control: Control = null
	if _confirm_signout and _keys.has("cancel_signout"):
		focus_control = _buttons[_keys.find("cancel_signout")]
	elif was_email_focus and _email_row.visible:
		focus_control = _email_edit
	elif was_email_focus:
		# Sign-in completed while the email field owned focus: move to the first action.
		if not _buttons.is_empty():
			focus_control = _buttons[0]
	elif _refresh_count == 1:
		if not signed_in and _email_row.visible:
			focus_control = _email_edit
		elif not _buttons.is_empty():
			focus_control = _buttons[0]
	elif prior_key == "sign_out" and _keys.has("upload"):
		focus_control = _buttons[_keys.find("upload")]
	elif prior_key != "" and _keys.has(prior_key):
		focus_control = _buttons[_keys.find(prior_key)]
	elif _keys.has("back"):
		focus_control = _buttons[_keys.find("back")]
	elif not _buttons.is_empty():
		focus_control = _buttons[0]
	if focus_control != null:
		_focus_after_frame(focus_control)
	_publish()

func _retry_pressed() -> void:
	CloudSaves.retry()

func _keep_device_pressed() -> void:
	CloudSaves.resolve_keep_device()

func _use_cloud_pressed() -> void:
	CloudSaves.resolve_use_cloud()

func _recover_pressed() -> void:
	CloudSaves.recover_previous()

func _sync_now_pressed() -> void:
	CloudSaves.flush(true)

func _upload_pressed() -> void:
	CloudSaves.upload_guest_save()

func _discard_signout() -> void:
	_confirm_signout = false
	CloudSaves.sign_out(true)

func _cancel_signout() -> void:
	_confirm_signout = false
	_refresh()

func _send_link() -> void:
	CloudSaves.send_link(_email_edit.text)
	_publish()

func _sign_out_pressed() -> void:
	if not CloudSaves.sign_out(false):
		_confirm_signout = true
		_refresh()

func _export_cloud() -> void:
	if CloudSaves.model.cloud_payload != "":
		Platform.export_text("hollow-hotel-cloud-data.json", CloudSaves.model.cloud_payload)
		CloudSaves.notice = "Cloud data exported."
		CloudSaves.changed.emit()

func _publish() -> void:
	if not is_inside_tree():
		return
	var focus := -1
	var focused := get_viewport().gui_get_focus_owner()
	for i in _buttons.size():
		if _buttons[i] == focused:
			focus = i
			break
	Game.debug_world["cloud_page"] = {
		"state": CloudSaves.status_key(),
		"account": CloudSaves.model.email if CloudSaves.is_signed_in() else "",
		"status": _status_label.text,
		"info": _info_label.text,
		"buttons": _labels.duplicate(),
		"focus": focus,
		"email_focused": _email_edit.has_focus(),
		"confirm_signout": _confirm_signout,
	}

func _exit_tree() -> void:
	# A scene change (for example choosing the cloud copy during a conflict) frees this
	# page without pressing Back; release the UI lock and debug key in that case too.
	Game.debug_world.erase("cloud_page")
	if not _ui_released:
		_ui_released = true
		Game.ui_open = maxi(0, Game.ui_open - 1)

func _close() -> void:
	if not is_inside_tree() or _released:
		return
	_released = true
	set_process_input(false)
	Game.debug_world.erase("cloud_page")
	# Hold the UI lock one more frame so this key press cannot also reach the world.
	await get_tree().process_frame
	if not _ui_released:
		_ui_released = true
		Game.ui_open = maxi(0, Game.ui_open - 1)
	closed.emit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		_close()
