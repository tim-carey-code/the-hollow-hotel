class_name Clock
extends RefCounted
## Hotel time and schedules. No scene dependencies: waits, rests and tests share the same event path.

const EVENTS := [
	[Balance.SHOP_OPEN, "shop_open"],
	[Balance.BOAT_TIME, "boat"],
	[Balance.ARRIVAL_TIME, "arrivals"],
	[Balance.REQUESTS_AFTERNOON, "asks_afternoon"],
	[Balance.EVENING_START, "evening"],
	[Balance.SHOP_CLOSE, "shop_close"],
	[Balance.REQUESTS_EVENING, "asks_evening"],
	[Balance.NIGHT_START, "night"],
	[Balance.GUEST_LEAVES, "guest_leaves"],
	[Balance.FESTIVAL_SHOP_CLOSE, "festival_shop_close"],
	[Balance.HAUNT_WARN, "late"],
	[Balance.DAY_END, "doze"],
]

static func phase_at(minute: int) -> int:
	for i: int in range(Balance.NIGHT, 0, -1):
		if minute >= Balance.PHASE_STARTS[i]:
			return i
	return 0

static func format_time(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0) % 24, minute % 60]

static func can_tick(blocked: bool, focused: bool, visible: bool) -> bool:
	return not blocked and focused and visible

static func tick(s: GameState, minutes: int) -> Dictionary:
	if minutes <= 0:
		return {"ok": true, "msg": "", "events": [], "day_ended": false}
	return jump(s, s.minute + minutes)

static func jump(s: GameState, target_minute: int) -> Dictionary:
	var start := s.minute
	var target := clampi(target_minute, Balance.DAY_START, Balance.DAY_END)
	var fired: Array[String] = []
	var notes: Array[String] = []
	for event: Array in EVENTS:
		var when: int = event[0]
		var id: String = event[1]
		if when > target:
			break
		# A stable save never contains 01:00, but a loaded boundary minute can still settle.
		if (when <= start and not (id == "doze" and target == start)) or s.fired_today.has(id) or not _scheduled(s.day, id):
			continue
		s.minute = when
		s.fired_today.append(id)
		fired.append(id)
		if id == "doze":
			var result := s.doze_off()
			result["events"] = fired
			result["day_ended"] = result["ok"]
			return result
		notes.append_array(s.on_clock_event(id))
	s.minute = target
	notes.append_array(Requests.refresh(s))
	var extra := {"events": fired, "day_ended": false, "night": s.is_night(), "haunt": s.haunt_tonight, "porter": s.porter_tonight}
	if target != start:
		return s._ok(" ".join(notes), extra)
	return {"ok": true, "msg": "", "events": fired, "day_ended": false}

## Migration records passed events without changing the saved world's state.
static func events_through(day: int, minute: int) -> Array[String]:
	var out: Array[String] = []
	for event: Array in EVENTS:
		if int(event[0]) <= minute and _scheduled(day, event[1]):
			out.append(event[1])
	return out

static func _scheduled(day: int, id: String) -> bool:
	if id == "boat":
		return Ferry.boat_runs(day)
	if id == "shop_close":
		return Calendar.festival(day) != "lantern"
	if id == "festival_shop_close":
		return Calendar.festival(day) == "lantern"
	return true

static func _shop_close(day: int) -> int:
	return Balance.FESTIVAL_SHOP_CLOSE if Calendar.festival(day) == "lantern" else Balance.SHOP_CLOSE

static func shop_open(s: GameState) -> bool:
	return s.minute >= Balance.SHOP_OPEN and s.minute < _shop_close(s.day)

static func _parse_time(time: String) -> int:
	var minute := int(time.get_slice(":", 0)) * 60 + int(time.get_slice(":", 1))
	return minute + 1440 if minute < Balance.DAY_START else minute

## A schedule slot is [from, to); times after midnight belong to the business day.
## A "shop_hours" slot extends to festival closing time on the Lantern Festival.
static func where(s: GameState, npc_id: String) -> Dictionary:
	for slot: Dictionary in Content.data().get("schedules", {}).get(npc_id, []):
		var start := _parse_time(slot["from"])
		var end := _shop_close(s.day) if slot.get("shop_hours", false) else _parse_time(slot["to"])
		if s.minute >= start and s.minute < end:
			return slot.duplicate()
	return {}
