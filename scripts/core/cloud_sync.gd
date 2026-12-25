class_name CloudSync
extends RefCounted
## Deterministic account-scoped save sync rules. Network and browser storage are injected by CloudSaves.

signal slot_read_requested(request: Dictionary)
signal write_requested(request: Dictionary)
signal apply_remote_requested(payload: String)
signal state_changed

const DEBOUNCE_MS := 2000
const MAX_WAIT_MS := 10000

var signed_in := false
var verified := false
var uid := ""
var email := ""
var phase := "guest"   # guest, unverified, loading, empty, ready, offline, blocked, conflict, not_pilot, needs_signin, error
var revision := 0
var cloud_payload := ""
var cloud_updated_at := 0
var cloud_previous: Dictionary = {}
var blocked_reason := ""
var recovery_payload := ""
var conflict_current: Dictionary = {}

var run_uid := ""
var pending_payload := ""
var pending_base := 0
var pending_write_id := ""
var pending_since_ms := -1
var pending_changed_ms := -1
var pending_durable := false
var pending_cache_status := "none"  # none | writing | durable | failed
var in_flight := false
var attempt: Dictionary = {}
var last_error := ""
var retry_count := 0

var _generation := 0
var _next_id := 0
var _read_request: Dictionary = {}
var _uncertain: Dictionary = {}
var _retry_at_ms := 0
var _apply_after_recovery := false

func _new_id() -> int:
	_next_id += 1
	return _next_id

static func _uuid() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40
	bytes[8] = (bytes[8] & 0x3f) | 0x80
	var h := ""
	for b: int in bytes:
		h += "%02x" % b
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]

func _clear_run() -> void:
	run_uid = ""
	pending_payload = ""
	pending_base = revision
	pending_write_id = ""
	pending_since_ms = -1
	pending_changed_ms = -1
	pending_durable = false
	pending_cache_status = "none"
	in_flight = false
	attempt = {}
	_uncertain = {}
	_retry_at_ms = 0
	retry_count = 0
	_apply_after_recovery = false

func reset_guest() -> void:
	_generation += 1
	signed_in = false
	verified = false
	uid = ""
	email = ""
	phase = "guest"
	revision = 0
	cloud_payload = ""
	cloud_updated_at = 0
	cloud_previous = {}
	blocked_reason = ""
	recovery_payload = ""
	conflict_current = {}
	_read_request = {}
	_apply_after_recovery = false
	last_error = ""
	_clear_run()
	state_changed.emit()

func accept_auth(auth: Dictionary) -> void:
	if not bool(auth.get("signedIn", false)):
		if phase != "guest":
			reset_guest()
		return
	var new_verified := bool(auth.get("verified", false))
	var new_uid := str(auth.get("uid", ""))
	var new_email := str(auth.get("email", ""))
	if signed_in and verified and new_verified and uid == new_uid and phase not in ["needs_signin", "offline", "not_pilot", "error", "loading"]:
		email = new_email
		state_changed.emit()
		return
	if signed_in and verified and new_verified and uid == new_uid and phase == "loading":
		email = new_email
		return
	if signed_in and verified and new_verified and uid == new_uid and phase in ["needs_signin", "offline", "not_pilot", "error"]:
		# Session expiry, temporary network failure or revoked/error access paused writes
		# without discarding unsynced progress. Keep pending and its original write ID
		# while re-checking the server slot.
		_generation += 1
		email = new_email
		phase = "loading"
		revision = 0
		cloud_payload = ""
		cloud_updated_at = 0
		cloud_previous = {}
		blocked_reason = ""
		recovery_payload = ""
		conflict_current = {}
		last_error = ""
		_read_request = {}
		_apply_after_recovery = false
		in_flight = false
		attempt = {}
		_request_slot()
		state_changed.emit()
		return
	_generation += 1
	signed_in = true
	verified = new_verified
	uid = new_uid
	email = new_email
	phase = "loading" if new_verified and new_uid != "" else ("unverified" if new_uid != "" else "guest")
	revision = 0
	cloud_payload = ""
	cloud_updated_at = 0
	cloud_previous = {}
	blocked_reason = ""
	recovery_payload = ""
	conflict_current = {}
	last_error = ""
	_read_request = {}
	_apply_after_recovery = false
	_clear_run()
	if phase == "loading":
		_request_slot()
	state_changed.emit()

func reload_account() -> void:
	if not signed_in or not verified or uid == "":
		return
	_generation += 1
	phase = "loading"
	revision = 0
	cloud_payload = ""
	cloud_updated_at = 0
	cloud_previous = {}
	blocked_reason = ""
	recovery_payload = ""
	conflict_current = {}
	last_error = ""
	_read_request = {}
	_apply_after_recovery = false
	_clear_run()
	_request_slot()
	state_changed.emit()

func _request_slot() -> void:
	var request := {"id": _new_id(), "uid": uid, "generation": _generation}
	_read_request = request
	slot_read_requested.emit(request.duplicate())

func on_slot_read(request_id: int, result: Dictionary) -> bool:
	if _read_request.is_empty() or int(_read_request.get("id", -1)) != request_id:
		return false
	if int(_read_request.get("generation", -1)) != _generation or str(_read_request.get("uid", "")) != uid:
		return false
	_read_request = {}
	if not bool(result.get("ok", false)):
		var err: Dictionary = result.get("error", {})
		last_error = str(err.get("code", "unavailable"))
		if last_error == "not-pilot":
			phase = "not_pilot"
		elif last_error == "account-changed" or last_error == "not-signed-in":
			phase = "needs_signin"
		elif last_error == "unavailable":
			phase = "offline"
		else:
			phase = "error"
		state_changed.emit()
		return true
	var slot_raw: Variant = result.get("slot", {})
	var slot: Dictionary = slot_raw if slot_raw is Dictionary else {}
	last_error = ""
	conflict_current = {}
	if not bool(slot.get("exists", false)):
		revision = 0
		cloud_payload = ""
		cloud_updated_at = 0
		cloud_previous = {}
		blocked_reason = ""
		recovery_payload = ""
		phase = "empty"
		state_changed.emit()
		return true
	revision = int(slot.get("revision", 0))
	cloud_payload = str(slot.get("payload", ""))
	cloud_updated_at = int(slot.get("updatedAt", 0))
	var prev_raw: Variant = slot.get("previous", null)
	cloud_previous = prev_raw if prev_raw is Dictionary else {}
	if SaveManager.parse(cloud_payload).is_empty():
		phase = "blocked"
		blocked_reason = "The current cloud save is unreadable."
		recovery_payload = ""
		if not cloud_previous.is_empty():
			var old_payload := str(cloud_previous.get("payload", ""))
			if not SaveManager.parse(old_payload).is_empty():
				recovery_payload = old_payload
	else:
		blocked_reason = ""
		recovery_payload = ""
		phase = "ready"
	state_changed.emit()
	return true

func active_for_current_user() -> bool:
	return signed_in and verified and uid != "" and run_uid == uid

func start_cloud_continue() -> Dictionary:
	if not signed_in or not verified or uid == "" or phase not in ["ready", "empty"]:
		return {}
	if pending_payload != "":
		var pending_parsed := SaveManager.parse(pending_payload)
		if not pending_parsed.is_empty():
			run_uid = uid
			_apply_after_recovery = false
			return pending_parsed
	if phase == "ready" and cloud_payload != "":
		var parsed := SaveManager.parse(cloud_payload)
		if not parsed.is_empty():
			run_uid = uid
			_apply_after_recovery = false
			return parsed
	return {}

func resume_run_for_account() -> bool:
	## Reattach an in-memory Hotel run after signing back into the same account.
	if not signed_in or not verified or uid == "" or phase not in ["ready", "empty"]:
		return false
	run_uid = uid
	return true

func start_new_run(confirmed: bool = false) -> bool:
	if not signed_in or not verified or uid == "" or phase not in ["empty", "ready"]:
		return false
	if in_flight or ((revision > 0 or has_unsynced()) and not confirmed):
		return false
	_clear_run()
	run_uid = uid
	pending_base = revision
	phase = "ready" if revision > 0 else "empty"
	last_error = ""
	state_changed.emit()
	return true

func checkpoint(payload: String, now_ms: int, _manual: bool = false) -> bool:
	if not active_for_current_user():
		return false
	if SaveManager.parse(payload).is_empty():
		return false
	if pending_payload == "":
		if payload == cloud_payload and phase == "ready":
			last_error = ""
			state_changed.emit()
			return true
		pending_payload = payload
		pending_since_ms = now_ms
		pending_changed_ms = now_ms
		pending_base = revision
		pending_write_id = _uuid()
		pending_durable = false
		pending_cache_status = "none"
		last_error = ""
		_retry_at_ms = 0
		state_changed.emit()
		return true
	if pending_payload == payload:
		return true
	# Preserve an uncertain request separately: it must be retried with its original
	# write ID before newer progress is sent.
	pending_payload = payload
	pending_changed_ms = now_ms
	pending_write_id = _uuid()
	pending_durable = false
	pending_cache_status = "none"
	last_error = ""
	_retry_at_ms = 0
	state_changed.emit()
	return true

func _due(now_ms: int, manual: bool) -> bool:
	if pending_payload == "" or in_flight:
		return false
	if phase not in ["empty", "ready"] or not active_for_current_user():
		return false
	if now_ms < _retry_at_ms:
		return false
	if manual:
		return true
	if pending_changed_ms >= 0 and now_ms - pending_changed_ms >= DEBOUNCE_MS:
		return true
	return pending_since_ms >= 0 and now_ms - pending_since_ms >= MAX_WAIT_MS

func begin_write(now_ms: int, manual: bool = false) -> Dictionary:
	if not _due(now_ms, manual):
		return {}
	var write_id := pending_write_id
	var payload := pending_payload
	var base := pending_base
	if not _uncertain.is_empty():
		write_id = str(_uncertain.get("write_id", write_id))
		payload = str(_uncertain.get("payload", payload))
		base = int(_uncertain.get("base_revision", base))
	attempt = {
		"id": _new_id(),
		"uid": uid,
		"generation": _generation,
		"write_id": write_id,
		"base_revision": base,
		"payload": payload,
	}
	in_flight = true
	write_requested.emit(attempt.duplicate())
	return attempt.duplicate()

func _on_request_error(request_id: int, result: Dictionary, now_ms: int) -> bool:
	if not in_flight or attempt.is_empty() or int(attempt.get("id", -1)) != request_id:
		return false
	if int(attempt.get("generation", -1)) != _generation or str(attempt.get("uid", "")) != uid:
		in_flight = false
		attempt = {}
		return false
	in_flight = false
	var err_raw: Variant = result.get("error", {})
	var err: Dictionary = err_raw if err_raw is Dictionary else {}
	var code := str(err.get("code", "unavailable"))
	last_error = code
	if code == "revision-conflict":
		_uncertain = {}
		var cur_raw: Variant = err.get("current", {})
		conflict_current = cur_raw if cur_raw is Dictionary else {}
		phase = "conflict"
		attempt = {}
		state_changed.emit()
		return true
	if code == "not-signed-in" or code == "account-changed":
		phase = "needs_signin"
		_uncertain = attempt.duplicate()
		attempt = {}
		state_changed.emit()
		return true
	if code == "not-pilot" or code == "email-not-verified":
		phase = "not_pilot"
		attempt = {}
		state_changed.emit()
		return true
	if code == "invalid-payload" or code == "invalid-write-id":
		phase = "error"
		attempt = {}
		state_changed.emit()
		return true
	_uncertain = attempt.duplicate()
	attempt = {}
	retry_count += 1
	var backoff_ms := 1000 * int(pow(2, min(retry_count, 5)))
	_retry_at_ms = now_ms + min(30000, backoff_ms)
	state_changed.emit()
	return true

func on_write_result(request_id: int, result_uid: String, result: Dictionary, now_ms: int) -> bool:
	if not in_flight or attempt.is_empty():
		return false
	if int(attempt.get("id", -1)) != request_id or str(attempt.get("uid", "")) != result_uid:
		return false
	if int(attempt.get("generation", -1)) != _generation or uid != result_uid:
		in_flight = false
		attempt = {}
		return false
	if not bool(result.get("ok", false)):
		return _on_request_error(request_id, result, now_ms)
	var acked_payload := str(attempt.get("payload", ""))
	var acked_id := str(attempt.get("write_id", ""))
	in_flight = false
	attempt = {}
	_uncertain = {}
	revision = int(result.get("revision", revision + 1))
	cloud_payload = acked_payload
	cloud_updated_at = int(result.get("updated_at", Time.get_unix_time_from_system() * 1000))
	last_error = ""
	retry_count = 0
	_retry_at_ms = 0
	phase = "ready"
	if pending_payload == acked_payload:
		pending_payload = ""
		pending_write_id = ""
		pending_since_ms = -1
		pending_changed_ms = -1
		pending_durable = false
		pending_cache_status = "none"
		pending_base = revision
	else:
		pending_base = revision
		if pending_write_id == acked_id or pending_write_id == "":
			pending_write_id = _uuid()
		pending_durable = false
	if _apply_after_recovery:
		_apply_after_recovery = false
		apply_remote_requested.emit(acked_payload)
	state_changed.emit()
	return true

func resolve_conflict_keep_device(now_ms: int) -> bool:
	if phase != "conflict" or conflict_current.is_empty():
		return false
	revision = int(conflict_current.get("revision", revision))
	pending_base = revision
	pending_write_id = _uuid()
	_uncertain = {}
	conflict_current = {}
	phase = "ready"
	last_error = ""
	_retry_at_ms = 0
	retry_count = 0
	_apply_after_recovery = false
	pending_changed_ms = now_ms - DEBOUNCE_MS
	state_changed.emit()
	return true

func resolve_conflict_use_cloud() -> Dictionary:
	if phase != "conflict" or conflict_current.is_empty():
		return {}
	var raw := str(conflict_current.get("payload", ""))
	var parsed := SaveManager.parse(raw)
	if parsed.is_empty():
		return {}
	revision = int(conflict_current.get("revision", 0))
	cloud_payload = raw
	cloud_updated_at = int(conflict_current.get("updatedAt", 0))
	var prev_raw: Variant = conflict_current.get("previous", null)
	cloud_previous = prev_raw if prev_raw is Dictionary else {}
	pending_payload = ""
	pending_write_id = ""
	pending_since_ms = -1
	pending_changed_ms = -1
	pending_durable = false
	pending_cache_status = "none"
	pending_base = revision
	_uncertain = {}
	conflict_current = {}
	last_error = ""
	_apply_after_recovery = false
	phase = "ready"
	apply_remote_requested.emit(raw)
	state_changed.emit()
	return parsed

func on_cache_read(result: Dictionary, now_ms: int) -> bool:
	if not signed_in or not verified or uid == "" or phase not in ["empty", "ready"]:
		return false
	if not bool(result.get("available", false)):
		return false
	var rec_raw: Variant = result.get("record", null)
	if not rec_raw is Dictionary:
		return false
	var rec: Dictionary = rec_raw
	if rec.has("uid") and str(rec.get("uid", "")) != uid:
		return false
	var raw := str(rec.get("pending_payload", ""))
	if raw == "" or SaveManager.parse(raw).is_empty():
		return false
	if cloud_payload != "" and raw == cloud_payload:
		return false
	pending_payload = raw
	pending_base = int(rec.get("pending_base", revision))
	pending_write_id = str(rec.get("pending_write_id", ""))
	if pending_write_id == "":
		pending_write_id = _uuid()
	pending_since_ms = now_ms
	pending_changed_ms = now_ms
	# Reading from account-scoped IndexedDB after verified slot load means this
	# pending snapshot survived a reload; the bridge would have returned unavailable otherwise.
	pending_durable = true
	pending_cache_status = "durable"
	var uncertain_raw: Variant = rec.get("uncertain", {})
	if uncertain_raw is Dictionary:
		var saved_attempt: Dictionary = uncertain_raw
		if str(saved_attempt.get("uid", "")) == uid and str(saved_attempt.get("write_id", "")) != "" \
				and not SaveManager.parse(str(saved_attempt.get("payload", ""))).is_empty():
			_uncertain = saved_attempt
	state_changed.emit()
	return true

func cache_record() -> Dictionary:
	return {
		"uid": uid,
		"revision": revision,
		"cloud_payload": cloud_payload,
		"cloud_updated_at": cloud_updated_at,
		"pending_payload": pending_payload,
		"pending_base": pending_base,
		"pending_write_id": pending_write_id,
		"pending_durable": pending_durable,
		"uncertain": attempt.duplicate() if in_flight else _uncertain.duplicate(),
	}

func mark_cache_writing() -> void:
	if pending_payload == "" or pending_durable:
		return
	if pending_cache_status != "writing":
		pending_cache_status = "writing"

func on_cache_ack(write_id: String, available: bool) -> bool:
	## Apply an asynchronous account-cache result only to the still-current write ID.
	if pending_payload == "" or write_id == "" or write_id != pending_write_id:
		return false
	if available:
		if pending_durable and pending_cache_status == "durable":
			return true
		pending_durable = true
		pending_cache_status = "durable"
		state_changed.emit()
	elif not pending_durable and pending_cache_status != "failed":
		pending_cache_status = "failed"
		state_changed.emit()
	return true

func set_pending_durable(ok: bool) -> void:
	var next := ok and pending_payload != ""
	var next_status := "durable" if next else ("failed" if pending_payload != "" and not next else "none")
	if pending_durable == next and pending_cache_status == next_status:
		return
	pending_durable = next
	pending_cache_status = next_status
	state_changed.emit()

func recover_previous(now_ms: int) -> bool:
	if phase != "blocked" or recovery_payload == "" or SaveManager.parse(recovery_payload).is_empty():
		return false
	run_uid = uid
	pending_payload = recovery_payload
	pending_base = revision
	pending_write_id = _uuid()
	pending_since_ms = now_ms
	pending_changed_ms = now_ms
	pending_durable = false
	pending_cache_status = "none"
	_uncertain = {}
	_retry_at_ms = 0
	retry_count = 0
	phase = "ready"
	blocked_reason = ""
	last_error = ""
	_apply_after_recovery = true
	state_changed.emit()
	return true

func has_unsynced() -> bool:
	return pending_payload != "" or in_flight

func status_key() -> String:
	if not signed_in:
		return "guest"
	if not verified:
		return "unverified"
	match phase:
		"loading": return "loading"
		"offline": return "offline"
		"blocked": return "blocked"
		"conflict": return "conflict"
		"not_pilot": return "not_pilot"
		"needs_signin": return "needs_signin"
		"error": return "error"
		"empty", "ready":
			if pending_payload != "":
				return "pending_durable" if pending_durable else "pending_memory"
			if last_error == "unavailable":
				return "offline"
			if cloud_payload == "":
				return "empty"
			return "synced"
	return "offline"

func status_text() -> String:
	match status_key():
		"guest": return "Playing as guest — saves stay on this device."
		"loading": return "Checking your cloud save…"
		"empty": return "Signed in. There is no cloud save yet."
		"synced": return "Synced to cloud."
		"pending_durable": return "Saved on this device · waiting to sync."
		"pending_memory": return "Not saved on this device · waiting to sync."
		"offline": return "Cloud saves are unavailable. Check your connection and try again."
		"blocked": return "The cloud save is unreadable. You can restore its previous copy or use a JSON backup."
		"conflict": return "The cloud save changed on another device. Choose which progress to keep."
		"not_pilot": return "This account is not enrolled for cloud saves. You can still play as a guest."
		"needs_signin": return "Sign in again to continue syncing. Unsaved progress is kept for this account."
		"unverified": return "Finish confirming your email link before using cloud saves."
		"error": return "Cloud saves could not use this snapshot. Export a JSON backup."
	return "Cloud status is unavailable."
