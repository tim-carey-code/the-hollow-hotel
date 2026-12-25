extends Node
## Autoload "CloudSaves": bridges the deterministic CloudSync rules to the browser Firebase bridge.

signal changed

var model: CloudSync
var enabled := false
var notice := ""
var sending_link := false
var lock_denied := false
var memory_only := false
var lock_ok := false
var _requests: Dictionary = {}
var _next_request := 0
var _owner := ""
var _setup_uid := ""
var _last_uid := ""
var _prepared: Dictionary = {}
var _prepared_uid := ""
var _manual_flush := false
var _status_id := 0
var _status_dirty := false
var _poll_timer := 0.0
var _send_blocked_until := 0
var last_checkpoint_result := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	model = CloudSync.new()
	_owner = CloudSync._uuid()
	enabled = Platform.cloud_enabled()
	if not enabled:
		return
	model.slot_read_requested.connect(_on_slot_read_requested)
	model.write_requested.connect(_on_write_requested)
	model.apply_remote_requested.connect(_on_apply_remote_requested)
	model.state_changed.connect(_on_model_changed)
	_request_status()

func _process(delta: float) -> void:
	if not enabled:
		return
	_poll_timer += delta
	if _poll_timer >= 0.05:
		_poll_timer = 0.0
		for ev: Variant in Platform.cloud_poll():
			if ev is Dictionary:
				var event: Dictionary = ev
				if event.has("event"):
					_on_bridge_event(str(event["event"]))
				elif event.has("id"):
					_handle_response(int(event["id"]), event)
	if lock_ok and model.active_for_current_user() and not model.in_flight and model.pending_payload != "":
		var now := Time.get_ticks_msec()
		var req := model.begin_write(now, _manual_flush)
		if not req.is_empty():
			_manual_flush = false

func _dispatch(action: String, args: Dictionary, meta: Dictionary = {}) -> bool:
	if not enabled:
		return false
	_next_request += 1
	var rid := _next_request
	_requests[rid] = {"action": action, "meta": meta}
	if not Platform.cloud_dispatch(rid, action, args):
		_requests.erase(rid)
		return false
	return true

func _request_status() -> void:
	if not enabled:
		return
	if _status_id != 0:
		_status_dirty = true
		return
	_next_request += 1
	_status_id = _next_request
	_requests[_status_id] = {"action": "status", "meta": {"kind": "status"}}
	if not Platform.cloud_dispatch(_status_id, "status", {}):
		_requests.erase(_status_id)
		_status_id = 0

func _on_bridge_event(event: String) -> void:
	if event == "auth_changed":
		_request_status()

func _handle_response(rid: int, ev: Dictionary) -> void:
	var rec_raw: Variant = _requests.get(rid, null)
	if not rec_raw is Dictionary:
		return
	_requests.erase(rid)
	var rec: Dictionary = rec_raw
	var action := str(rec.get("action", ""))
	var meta: Dictionary = rec.get("meta", {})
	if action == "status":
		_status_id = 0
		_handle_status(ev)
		if _status_dirty:
			_status_dirty = false
			_request_status()
		return
	var ok := bool(ev.get("ok", false))
	var result: Dictionary = ev.get("result", {}) if ev.get("result", {}) is Dictionary else {}
	var err: Dictionary = ev.get("error", {}) if ev.get("error", {}) is Dictionary else {}
	match action:
		"read_slot":
			if str(meta.get("kind", "")) == "resolve_cloud":
				_handle_resolve_cloud(ev, result, err, meta)
			else:
				var wrapped := {"ok": ok, "slot": result.get("slot", {})} if ok else {"ok": false, "error": err}
				model.on_slot_read(int(meta.get("model_request_id", -1)), wrapped)
				if model.phase in ["empty", "ready", "blocked"]:
					_after_verified_load()
		"write_slot":
			var wrapped_w := {"ok": true, "revision": int(result.get("revision", 0))} if ok else {"ok": false, "error": err}
			model.on_write_result(int(meta.get("model_request_id", -1)), str(meta.get("uid", "")), wrapped_w, Time.get_ticks_msec())
			if model.uid == str(meta.get("uid", "")):
				if ok and model.pending_payload == "":
					notice = ""
				_cache_current()
		"cache_read":
			if str(meta.get("uid", "")) != model.uid or _setup_uid != model.uid:
				return
			memory_only = not ok or not bool(result.get("available", false))
			if not memory_only:
				model.on_cache_read({"available": true, "record": result.get("record", null)}, Time.get_ticks_msec())
			lock_ok = true
			_reattach_active_run_if_same_account()
			changed.emit()
		"cache_put":
			if model.uid == str(meta.get("uid", "")):
				model.on_cache_ack(str(meta.get("write_id", "")), bool(result.get("available", false)))
		"lock_acquire":
			var lock_uid := str(meta.get("uid", ""))
			if lock_uid != model.uid or _setup_uid != lock_uid:
				if bool(result.get("persistent", false)) and bool(result.get("acquired", false)):
					_dispatch("lock_release", {"uid": lock_uid, "owner": _owner})
				return
			var acquired := bool(result.get("acquired", false))
			lock_denied = not acquired
			memory_only = not bool(result.get("persistent", false))
			lock_ok = acquired and memory_only
			if lock_ok:
				_reattach_active_run_if_same_account()
			if acquired and not memory_only:
				if not _dispatch("cache_read", {"uid": lock_uid, "owner": _owner}, {"uid": lock_uid}):
					memory_only = true
					lock_ok = true
					_reattach_active_run_if_same_account()
			changed.emit()
		"send_link":
			sending_link = false
			if ok:
				notice = "Check your email and open the sign-in link. It expires soon and works once."
				_send_blocked_until = Time.get_ticks_msec() + 60000
			else:
				notice = str(err.get("message", "Could not send a sign-in link."))
			changed.emit()
		"sign_out":
			if not ok:
				notice = str(err.get("message", "Could not sign out."))
				changed.emit()
				return
			_release_lock(_last_uid)
			_setup_uid = ""
			lock_ok = false
			lock_denied = false
			_prepared = {}
			_prepared_uid = ""
			model.accept_auth({"signedIn": false})
			notice = ""
			changed.emit()

func _handle_resolve_cloud(ev: Dictionary, result: Dictionary, err: Dictionary, meta: Dictionary) -> void:
	if str(meta.get("uid", "")) != model.uid or model.phase != "conflict":
		return
	if not bool(ev.get("ok", false)):
		notice = str(err.get("message", "Cloud saves are unavailable."))
		changed.emit()
		return
	var slot_raw: Variant = result.get("slot", {})
	var slot: Dictionary = slot_raw if slot_raw is Dictionary else {}
	if not bool(slot.get("exists", false)):
		notice = "The cloud save is no longer available. Try again."
		changed.emit()
		return
	if int(slot.get("revision", -1)) != int(model.conflict_current.get("revision", -2)):
		model.conflict_current = slot
		notice = "The cloud save changed again. Check the newer save and choose again."
		changed.emit()
		return
	if model.resolve_conflict_use_cloud().is_empty():
		notice = "The cloud save could not be read. Restore its previous copy or use a JSON backup."
		changed.emit()
		return
	_manual_flush = false
	notice = ""
	_cache_current()
	changed.emit()

func _handle_status(ev: Dictionary) -> void:
	var result: Dictionary = ev.get("result", {}) if ev.get("result", {}) is Dictionary else {}
	if not bool(ev.get("ok", false)):
		var err: Dictionary = ev.get("error", {}) if ev.get("error", {}) is Dictionary else {}
		notice = str(err.get("message", "Cloud saves are unavailable."))
		changed.emit()
		return
	var new_uid := str(result.get("uid", "")) if bool(result.get("signedIn", false)) else ""
	if model.signed_in and model.uid != "" and model.uid != new_uid:
		_cache_current(model.uid, model.cache_record())
		_release_lock(model.uid)
	if new_uid != _last_uid:
		_setup_uid = ""
		lock_ok = false
		lock_denied = false
		memory_only = false
	_last_uid = new_uid
	if _prepared_uid != "" and _prepared_uid != new_uid:
		_prepared = {}
		_prepared_uid = ""
	model.accept_auth(result)

func _cache_current(override_uid: String = "", override_record: Dictionary = {}) -> void:
	if not enabled:
		return
	var uid_to_store := override_uid if override_uid != "" else model.uid
	if uid_to_store == "":
		return
	var record: Dictionary = override_record if not override_record.is_empty() else model.cache_record()
	record["uid"] = uid_to_store
	var write_id := str(record.get("pending_write_id", ""))
	var is_current := uid_to_store == model.uid and model.pending_payload != "" and write_id == model.pending_write_id
	if not lock_ok or memory_only:
		if is_current:
			model.on_cache_ack(write_id, false)
		return
	if is_current:
		model.mark_cache_writing()
	var sent := _dispatch("cache_put", {"uid": uid_to_store, "owner": _owner, "record": record}, {
		"kind": "cache_put", "uid": uid_to_store, "write_id": write_id,
	})
	if not sent and is_current:
		model.on_cache_ack(write_id, false)

func _after_verified_load() -> void:
	if model.uid == "" or _setup_uid == model.uid:
		return
	_setup_uid = model.uid
	_dispatch("lock_acquire", {"uid": model.uid, "owner": _owner}, {"kind": "lock_acquire", "uid": model.uid})

func _release_lock(uid: String) -> void:
	if uid == "":
		return
	_dispatch("lock_release", {"uid": uid, "owner": _owner}, {"kind": "lock_release"})
	lock_ok = false
	lock_denied = false
	memory_only = false

func _on_model_changed() -> void:
	changed.emit()

func _on_slot_read_requested(req: Dictionary) -> void:
	_dispatch("read_slot", {"uid": str(req.get("uid", ""))}, {
		"kind": "read_slot", "model_request_id": int(req.get("id", -1)), "uid": str(req.get("uid", "")),
	})

func _on_write_requested(req: Dictionary) -> void:
	_cache_current()
	_dispatch("write_slot", {
		"uid": str(req.get("uid", "")),
		"baseRevision": int(req.get("base_revision", 0)),
		"writeId": str(req.get("write_id", "")),
		"payload": str(req.get("payload", "")),
	}, {
		"kind": "write_slot", "model_request_id": int(req.get("id", -1)), "uid": str(req.get("uid", "")),
	})

func _on_apply_remote_requested(payload: String) -> void:
	var parsed := SaveManager.parse(payload)
	if parsed.is_empty():
		return
	_prepared = parsed
	_prepared_uid = model.uid
	_cache_current()
	# Never hot-swap a room. A conflict resolved to the cloud copy returns to the title,
	# where Continue reads the validated snapshot.
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path.ends_with("Hotel.tscn"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")

func checkpoint_for_game(payload: String, manual: bool = false) -> bool:
	if not enabled:
		last_checkpoint_result = "disabled"
		return false
	if not model.active_for_current_user():
		last_checkpoint_result = "not_active:" + model.phase
		return false
	if not model.checkpoint(payload, Time.get_ticks_msec(), manual):
		last_checkpoint_result = "invalid:" + model.phase
		return false
	last_checkpoint_result = "queued" if model.pending_payload != "" else "unchanged"
	_cache_current()
	if manual:
		_manual_flush = true
	return true

func save_is_safe() -> bool:
	if not active_for_current_user() or not model.has_unsynced():
		return true
	return model.pending_durable

func wait_for_save_safety(timeout_ms: int = 2000) -> bool:
	## Let the asynchronous device cache (or a fast cloud write) confirm the
	## checkpoint before the quit flow decides whether to warn the player.
	var deadline := Time.get_ticks_msec() + maxi(0, timeout_ms)
	while true:
		if save_is_safe():
			return true
		if model.pending_cache_status == "failed" and not model.in_flight and model.last_error != "":
			return false
		if Time.get_ticks_msec() >= deadline:
			return save_is_safe()
		await get_tree().process_frame
	return save_is_safe()

func status_key() -> String:
	if lock_denied:
		return "locked"
	return model.status_key()

func status_text() -> String:
	if lock_denied:
		return "Cloud saves are open in another tab. Close that tab before playing signed in here."
	return model.status_text()

func is_signed_in() -> bool:
	return model.signed_in and model.verified and model.uid != ""

func active_for_current_user() -> bool:
	return enabled and model.active_for_current_user()

func is_cloud_scope() -> bool:
	return enabled and is_signed_in() and model.phase in ["loading", "empty", "ready", "blocked", "conflict", "needs_signin", "error"]

func can_continue() -> bool:
	return enabled and is_cloud_scope() and lock_ok and model.phase in ["empty", "ready"] and (model.pending_payload != "" or model.cloud_payload != "")

func replacement_target() -> Array:
	return [model.uid, model.revision, model.pending_write_id]

func needs_new_game_confirmation() -> bool:
	return is_cloud_scope() and (model.revision > 0 or model.has_unsynced())

func start_new_game() -> bool:
	if not enabled or not is_cloud_scope() or not lock_ok:
		return false
	if model.phase not in ["empty", "ready"]:
		return false
	_prepared = {}
	_prepared_uid = ""
	return model.start_new_run(true)

func prepare_continue() -> Dictionary:
	if not enabled or not is_cloud_scope():
		return {"ok": false, "msg": "Sign in to continue a cloud save."}
	if lock_denied:
		return {"ok": false, "msg": status_text()}
	if not lock_ok:
		return {"ok": false, "msg": "Still checking your cloud save. Try again in a moment."}
	var parsed := model.start_cloud_continue()
	if parsed.is_empty():
		if model.phase in ["empty"]:
			return {"ok": false, "msg": "There is no cloud save to continue yet."}
		return {"ok": false, "msg": "The cloud save could not be opened. Open Cloud Saves to see why."}
	_prepared = parsed
	_prepared_uid = model.uid
	return {"ok": true, "msg": ""}

func take_prepared_load() -> Dictionary:
	if _prepared_uid == "" or _prepared_uid != model.uid:
		_prepared = {}
		_prepared_uid = ""
		return {}
	var out := _prepared
	_prepared = {}
	_prepared_uid = ""
	return out

func guest_save_snapshot() -> Dictionary:
	# SaveManager.read falls back to the previous file and migrates older versions.
	var parsed := SaveManager.read()
	if parsed.is_empty():
		return {}
	return {"day": int(parsed.get("day", 1)), "dict": parsed}

func has_guest_save() -> bool:
	return not guest_save_snapshot().is_empty()

func _in_hotel_scene() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path.ends_with("Hotel.tscn")

func _reattach_active_run_if_same_account() -> void:
	## After signing out and back into the same account, the Hotel scene still
	## holds the run UID. Rebind it only after the lock/slot handshake succeeds.
	if not enabled or not _in_hotel_scene() or model.uid == "" or Game.run_cloud_uid != model.uid:
		return
	if not model.active_for_current_user():
		model.resume_run_for_account()
		changed.emit()

func _in_active_hotel_run() -> bool:
	return model.active_for_current_user() and _in_hotel_scene()

func has_guest_save_for_upload() -> bool:
	return is_cloud_scope() and lock_ok and model.phase in ["empty", "ready"] and not _in_active_hotel_run() and not model.has_unsynced() and has_guest_save()

func guest_day() -> int:
	var snap := guest_save_snapshot()
	return int(snap.get("day", 0))

func _format_saved_time(unix_seconds: int) -> String:
	if unix_seconds <= 0:
		return ""
	var dt := Time.get_datetime_dict_from_unix_time(unix_seconds)
	return "%04d-%02d-%02d %02d:%02d UTC" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]

func cloud_saved_label() -> String:
	if model.cloud_updated_at <= 0:
		return ""
	return _format_saved_time(int(model.cloud_updated_at / 1000))

func conflict_cloud_saved_label() -> String:
	var millis := int(model.conflict_current.get("updatedAt", 0))
	if millis <= 0:
		return ""
	return _format_saved_time(int(millis / 1000))

func guest_saved_label() -> String:
	for path: String in [SaveManager.CURRENT, SaveManager.PREV]:
		if FileAccess.file_exists(path):
			var modified := FileAccess.get_modified_time(path)
			if modified > 0:
				return _format_saved_time(int(modified))
	return ""

func cloud_day() -> int:
	var raw := model.cloud_payload
	if model.pending_payload != "":
		raw = model.pending_payload
	var parsed := SaveManager.parse(raw)
	return int(parsed.get("day", 0))

func conflict_cloud_day() -> int:
	var parsed := SaveManager.parse(str(model.conflict_current.get("payload", "")))
	return int(parsed.get("day", 0))

func local_day() -> int:
	var parsed := SaveManager.parse(model.pending_payload if model.pending_payload != "" else model.cloud_payload)
	return int(parsed.get("day", 0))

func upload_guest_save() -> bool:
	if not has_guest_save_for_upload():
		return false
	var snap := guest_save_snapshot()
	if snap.is_empty():
		return false
	var g := GameState.new()
	if not g.from_dict(snap["dict"]):
		return false
	var canonical := JSON.stringify(g.to_dict())
	if not model.start_new_run(true):
		return false
	if not model.checkpoint(canonical, Time.get_ticks_msec(), true):
		return false
	if _in_hotel_scene() and Game.run_cloud_uid == "":
		Game.run_cloud_uid = model.uid
	_cache_current()
	_manual_flush = true
	notice = "Uploading this device's save…"
	changed.emit()
	return true

func import_into_cloud(text: String, replace_existing: bool) -> Dictionary:
	if not enabled or not is_cloud_scope() or not lock_ok or model.phase not in ["empty", "ready"]:
		return {}
	var parsed := SaveManager.parse(text)
	if parsed.is_empty():
		return {}
	if model.revision > 0 and not replace_existing:
		return {}
	var g := GameState.new()
	if not g.from_dict(parsed):
		return {}
	var canonical := JSON.stringify(g.to_dict())
	if not model.start_new_run(true):
		return {}
	if not model.checkpoint(canonical, Time.get_ticks_msec(), true):
		return {}
	_prepared = parsed
	_prepared_uid = model.uid
	_cache_current()
	_manual_flush = true
	notice = "Uploading the imported save…"
	changed.emit()
	return parsed

func send_link(email: String) -> bool:
	if not enabled or sending_link:
		return false
	if Time.get_ticks_msec() < _send_blocked_until:
		notice = "A sign-in link was just sent. Wait a minute before requesting another."
		changed.emit()
		return false
	if email.strip_edges() == "":
		notice = "Enter the email address for your cloud save account."
		changed.emit()
		return false
	sending_link = true
	notice = "Sending sign-in link…"
	_dispatch("send_link", {"email": email.strip_edges()}, {"kind": "send_link"})
	changed.emit()
	return true

func resend() -> bool:
	_send_blocked_until = 0
	sending_link = false
	if model.signed_in and model.email != "":
		return send_link(model.email)
	return false

func sign_out(force: bool = false) -> bool:
	if not enabled or not is_signed_in():
		return false
	if model.has_unsynced() and not force:
		notice = "This account has changes waiting to sync. Upload them, or confirm signing out."
		changed.emit()
		return false
	_cache_current()
	notice = ""
	_dispatch("sign_out", {}, {"kind": "sign_out"})
	return true

func retry() -> void:
	notice = ""
	if lock_denied:
		_setup_uid = ""
		model.reload_account()
	elif model.phase == "blocked":
		model.reload_account()
	elif model.phase in ["needs_signin", "offline", "not_pilot", "error"]:
		_request_status()
	elif model.phase == "ready" and model.pending_payload != "":
		_manual_flush = true
	changed.emit()

func refresh_status() -> void:
	if enabled:
		_request_status()

func flush(manual: bool = true) -> void:
	if manual:
		_manual_flush = true
	changed.emit()

func resolve_keep_device() -> bool:
	if not model.resolve_conflict_keep_device(Time.get_ticks_msec()):
		return false
	_cache_current()
	_manual_flush = true
	changed.emit()
	return true

func resolve_use_cloud() -> bool:
	if model.phase != "conflict" or model.conflict_current.is_empty():
		return false
	notice = ""
	return _dispatch("read_slot", {"uid": model.uid}, {"kind": "resolve_cloud", "uid": model.uid})

func recover_previous() -> bool:
	if not lock_ok or model.has_unsynced():
		return false
	if not model.recover_previous(Time.get_ticks_msec()):
		return false
	_cache_current()
	_manual_flush = true
	changed.emit()
	return true

func has_unsynced() -> bool:
	return model.has_unsynced()

func pending_durable() -> bool:
	return model.pending_durable

func debug_state() -> Dictionary:
	return {
		"enabled": enabled,
		"status": status_key(),
		"phase": model.phase,
		"signed_in": is_signed_in(),
		"uid": model.uid,
		"email": model.email,
		"revision": model.revision,
		"pending": model.pending_payload != "",
		"pending_durable": model.pending_durable,
		"pending_cache_status": model.pending_cache_status,
		"in_flight": model.in_flight,
		"run_active": model.active_for_current_user(),
		"last_checkpoint": last_checkpoint_result,
		"local_clock": str(Game.state.settings.get("clock_speed", "")) if Game.state != null else "",
		"lock_ok": lock_ok,
		"lock_denied": lock_denied,
		"memory_only": memory_only,
		"cloud_day": cloud_day(),
		"guest_day": guest_day(),
		"notice": notice,
		"lock_persistent": lock_ok and not memory_only,
	}
