class_name GameState
extends RefCounted
## All hotel rules and persistent state. No scene or UI dependencies: every method
## returns a Dictionary {ok: bool, msg: String, ...} so UI and tests share one path.

signal changed
signal message(text: String)
signal request_paid(guest: String, amount: int)

const SLOTS: Array[String] = ["bed", "lamp", "wall"]
const ITEM_SOURCES := {"candle": "on the candle shelf in the lobby", "tea": "at the tea kettle in the lobby"}

var day := 1
var minute := Balance.DAY_START
var fired_today: Array[String] = []
var phase: int:
	get: return Clock.phase_at(minute)
	set(value): Clock.jump(self, Balance.PHASE_STARTS[clampi(value, 0, Balance.NIGHT)])
var cash := Balance.START_CASH
var rooms: Dictionary = {}
var stays: Dictionary = {}
var paid_stays: Array = []
var stay_counter := 0
var arrival: Dictionary = {"guest": "", "status": "none"}
var arrival2: Dictionary = {"guest": "", "status": "none"}   # second daily arrival (once Room 107 is open)
var errand_day := 0
var last_settled_day := 0
var carrying := ""
var clues: Array = []
var flags: Dictionary = {}
var relics: Array = []
var owned_furniture: Array = ["plain_bed", "oil_lamp", "blank_wall", "reading_lamp", "seascape"]
var met: Array = []
var relationships: Dictionary = {}  # reserved for Phase 4: guest_id -> {affinity, stage}
var memory_stage := "none"  # none | active | resolved
var hauntings: Dictionary = {"porter": {"stage": "none", "choice": "", "tonight": false}}
var partner := ""            # id of the committed partner ("" = none); one at a time
var wings: Dictionary = {}   # wing id -> {state: sealed|restored, parts: []}
var staff: Dictionary = {}   # staff id -> {hired, off_day}
var festivals_seen: Array = []
var endgame: Dictionary = {"stage": "none", "legacy": ""}
var stars_best := 1
# The Porter's fields forward into the generic haunting state, so Phase 4 code and tests keep working.
var porter_stage: String:
	get: return Haunting.st(self, "porter")["stage"]
	set(value): Haunting.st(self, "porter")["stage"] = value
var porter_choice: String:
	get: return Haunting.st(self, "porter")["choice"]
	set(value): Haunting.st(self, "porter")["choice"] = value
var porter_tonight: bool:
	get: return Haunting.st(self, "porter")["tonight"]
	set(value): Haunting.st(self, "porter")["tonight"] = value
var haunt_tonight := false
var location: Dictionary = {"map": "lobby", "x": 320.0, "y": 210.0}
const DEFAULT_SETTINGS := {"clock_speed": "normal"}   # comfort and sound settings live in Prefs
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var epilogue_shown := false
var intro_seen := false
var satchel: Dictionary = {}   # 6c: finds by kind, at most Balance.SATCHEL_CAP each
var shore: Dictionary = {"day": 0, "taken": [], "bottles_read": []}
var guest_stories: Dictionary = {}  # 6d: story guest id -> {visit, again, next_visit, scene}
var guest_log: Dictionary = {}      # 6d: guest id -> last arrival day
var lost_property: Array = []       # 6d: items left at reception, at most one of each

func _ok(msg: String = "", extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true, "msg": msg}
	r.merge(extra)
	if msg != "":
		message.emit(msg)
	changed.emit()
	return r

func _fail(msg: String) -> Dictionary:
	message.emit(msg)
	return {"ok": false, "msg": msg}

func new_game() -> void:
	day = 1
	cash = Balance.START_CASH
	stays = {}
	paid_stays = []
	stay_counter = 0
	errand_day = 0
	arrival2 = {"guest": "", "status": "none"}
	last_settled_day = 0
	carrying = ""
	clues = []
	flags = {}
	relics = []
	owned_furniture = ["plain_bed", "oil_lamp", "blank_wall", "reading_lamp", "seascape"]
	met = []
	relationships = {}
	memory_stage = "none"
	hauntings = {"porter": {"stage": "none", "choice": "", "tonight": false}}
	partner = ""
	wings = {}
	staff = {}
	festivals_seen = []
	endgame = {"stage": "none", "legacy": ""}
	stars_best = 1
	haunt_tonight = false
	location = {"map": "lobby", "x": 320.0, "y": 210.0}
	epilogue_shown = false
	intro_seen = false
	satchel = {}
	shore = {"day": 0, "taken": [], "bottles_read": []}
	guest_stories = {}
	guest_log = {}
	lost_property = []
	rooms = {
		"room_101": {"condition": "ready", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "reading_lamp", "wall": "seascape"}},
		"room_103": {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}},
		"room_105": {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}},
		"room_107": {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}},
		"room_109": {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}},
		"room_111": {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}},
	}
	relationships = {Romance.ID: Romance.default_state()}
	_start_day()
	changed.emit()

func _start_day() -> void:
	minute = Balance.DAY_START
	fired_today.clear()
	Rel.maybe_introduce(self)
	var gid := Guests.for_day(self, day, 1)
	arrival = {"guest": gid, "status": "none"}
	arrival2 = {"guest": "", "status": "none"}
	if rooms.has("room_107") and rooms["room_107"]["condition"] != "locked" and Ferry.boat_runs(day):
		var g2 := Guests.for_day(self, day, 2, gid)
		if g2 != "":
			arrival2 = {"guest": g2, "status": "none"}
	haunt_tonight = false
	Haunting.clear_tonight(self)
	Staff.morning(self)
	for id: String in stays:
		var s: Dictionary = stays[id]
		if s["status"] == "active" and int(s["checkout_day"]) <= day:
			s["status"] = "pending_checkout"
	Requests.refresh(self)

# ---------- queries ----------

func phase_name() -> String:
	return Balance.PHASE_NAMES[phase]

func clock() -> String:
	return Clock.format_time(minute)

func is_night() -> bool:
	return phase == Balance.NIGHT

func room_condition(room_id: String) -> String:
	return rooms[room_id]["condition"]

func ready_rooms() -> Array:
	var out: Array = []
	for id: String in rooms:
		if rooms[id]["condition"] == "ready":
			out.append(id)
	return out

func pending_checkouts() -> Array:
	var out: Array = []
	for id: String in stays:
		if stays[id]["status"] == "pending_checkout":
			out.append(id)
	return out

func stay_in_room(room_id: String) -> Dictionary:
	var sid: String = rooms[room_id]["stay_id"]
	return stays.get(sid, {})

func room_traits(room_id: String) -> Array:
	var out: Array = []
	for slot: String in SLOTS:
		var t: String = Content.furniture(rooms[room_id]["furniture"][slot]).get("trait", "")
		if t != "":
			out.append(t)
	return out

## Unfulfilled requests of guests currently staying: [{guest, item, room, room_name}]
func open_requests() -> Array:
	var out: Array = []
	for sid: String in stays:
		var st: Dictionary = stays[sid]
		if not st["status"] in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in st.get("requests", []):
			if not e.get("state", "") in Requests.OPEN_STATES:
				continue
			var d := Requests.def(e["id"])
			if d.is_empty():
				continue
			out.append({"guest": Content.guest(st["guest"])["name"], "item": d.get("item", ""), "room": st["room"],
				"room_name": String(st["room"]).replace("_", " ").capitalize(), "id": e["id"], "state": e["state"], "kind": d.get("kind", "")})
	return out

func errand_available() -> bool:
	return errand_day != day

func haunt_ready() -> bool:
	return bool(flags.get("photo_placed", false)) and memory_stage != "resolved" and rooms["room_103"]["condition"] != "locked"

func room_vacant(room_id: String) -> bool:
	return rooms[room_id]["condition"] != "occupied" and rooms[room_id]["condition"] != "locked"

func can_enter_memory() -> bool:
	return haunt_tonight and is_night() and memory_stage != "resolved" and room_vacant("room_103")

func objective() -> String:
	var wake := Requests.pending_wake_line(self)
	if wake != "":
		return wake
	if not pending_checkouts().is_empty():
		return "A guest is ready to check out. Speak to them at the desk."
	if arrival["status"] == "waiting":
		return "A guest is waiting. Speak to them to choose a room."
	var night_haunt := Haunting.night_objective(self)
	if night_haunt != "":
		return night_haunt
	var day_haunt := Haunting.day_objective(self)
	if day_haunt != "":
		return day_haunt
	if carrying == "luggage":
		var lslot := Ferry.carrying_slot(self)
		var lroom := Ferry.luggage_room(self, lslot) if lslot > 0 else ""
		if lroom != "":
			return "Take the suitcase up to %s." % lroom.replace("_", " ").capitalize()
		if lslot > 0 and arrival_slot(lslot)["status"] == "waiting":
			return "The suitcase's owner is waiting at the desk. Check them in first."
		return "Nobody is expecting this suitcase. Put it back on the harbour trolley."
	if carrying == "fish":
		return "Serve the fish at dinner in the dining room (17:00-20:00) for a fish supper."
	if carrying != "":
		var carried: String = Content.item_name(carrying)
		var held_line := Requests.carrying_line(self, carrying)
		if held_line != "":
			return held_line
		for rid: String in Rel.present_ids(self):
			if Rel.room(self, rid) != "" and carrying in Rel.def(rid).get("gifts", {}):
				return "You could give %s to %s as a gift. They are in %s." % [carried, Rel.first_name(rid), Rel.room(self, rid).replace("_", " ").capitalize()]
		var fetch_line := ""
		for r: Dictionary in Requests.board_rows(self):
			if r["kind"] == "fetch" and String(r["item"]) != "":
				fetch_line = "%s wants %s, not %s. Put it back and fetch the right one." % [r["guest"], Content.item_name(r["item"]), carried]
				break
		if fetch_line != "":
			return fetch_line
		if Requests.any_line(self) == "":
			return "No guest has asked for %s. Put it back where you found it." % carried
		return "No guest has asked for %s. Put it back where you found it." % carried
	var urgent := Requests.urgent_line(self)
	if urgent != "":
		return urgent
	var ro := Rel.objective(self)
	if ro != "" and memory_stage == "resolved":
		return ro
	var fo := Calendar.festival(day)
	if fo == "lantern" and phase == Balance.EVENING and not festivals_seen.has("lantern_y%d" % Calendar.year(day)):
		return "It is the Lantern Festival. Evening in the town square: write a name on a lantern."
	var po := Porter.objective(self)
	if po != "":
		return po
	if memory_stage == "resolved":
		return "Eleanor rests. Keep the hotel running: guests, repairs, decor."
	if memory_stage == "active":
		return "Examine the room's memories. Speak to Eleanor when ready, or use the door to step back."
	if can_enter_memory():
		return "Something is wrong in Room 103. Check the mirror."
	if haunt_tonight:
		return "Room 103 is occupied tonight. Keep it free and Eleanor will come tomorrow night."
	if bool(flags.get("photo_placed", false)):
		return "Visit Room 103 at 21:00. Rest on the lobby bench if you like."
	if bool(flags.get("photo_taken", false)):
		if rooms["room_103"]["condition"] == "locked":
			return "Earn %d coins to repair Room 103, then place the photograph there." % Balance.ROOM_103_REPAIR
		return "Place the photograph on Room 103's bedside table."
	if not clues.has("clue_ledger"):
		return "Read the guest ledger on the reception desk."
	if not clues.has("clue_photo"):
		return "Examine the damaged wallpaper in the lobby."
	if arrival["status"] == "none" and minute < Balance.ARRIVAL_TIME:
		return "Look around the hotel. Guests arrive at the desk at 13:30."
	if phase == Balance.NIGHT:
		return "Retire to the owner's quarters (door at the left) to end the day."
	var other := Requests.any_line(self)
	if other != "":
		return other
	for id: String in rooms:
		var c: String = rooms[id]["condition"]
		if c == "dirty":
			return "Clean %s, then restock it." % id.replace("_", " ").capitalize()
		if c == "needs_prep":
			return "Restock %s." % id.replace("_", " ").capitalize()
	if cash >= Balance.ROOM_103_REPAIR and rooms["room_103"]["condition"] == "locked":
		return "You can afford to repair Room 103 now."
	return "Explore, rest on the lobby bench, or retire to the owner's quarters."

# ---------- time ----------

func advance_phase() -> Dictionary:
	if phase >= Balance.NIGHT:
		return _fail("The night is here. Retire to the owner's quarters to end the day.")
	return Clock.jump(self, Balance.PHASE_STARTS[phase + 1])

## Clock calls this only after recording the event against this day. Mutations also
## check their own state: e.g. an already seated/left guest cannot arrive again.
func on_clock_event(id: String) -> Array[String]:
	var notes: Array[String] = []
	match id:
		"boat":
			notes.append("The ferry's horn sounds from the harbour.")
		"arrivals":
			for slot: int in [1, 2]:
				var guest := arrival_slot(slot)
				if guest["status"] == "none" and guest["guest"] != "":
					guest["status"] = "waiting"
					Ferry.on_arrival(self, slot)
					notes.append("A guest arrives at the front desk." if slot == 1 else "A second guest arrives.")
		"asks_afternoon", "asks_evening":
			notes.append_array(Requests.refresh(self, id))
		"evening":
			var seated := Staff.evening(self)
			if seated > 0:
				notes.append("Miss Finch seats %d arriving guest%s." % [seated, "" if seated == 1 else "s"])
			if Calendar.festival(day) != "":
				notes.append("Tonight: %s." % Calendar.festival_name(Calendar.festival(day)))
		"night":
			if Ferry.send_up(self) > 0:
				notes.append("The harbour boy takes the last of the luggage up the hill.")
			if not haunt_tonight and haunt_ready():
				haunt_tonight = true
			if not porter_tonight and Porter.unlocked(self):
				porter_tonight = true
				notes.append("A thin line of light shows under the linen cupboard door.")
			notes.append_array(Haunting.on_night(self))
		"late":
			var warning := Haunting.late_note(self)
			if warning != "":
				notes.append(warning)
		"guest_leaves":
			if arrival["status"] == "waiting" and not (Staff.holds_candidates(self) and Rel.ids().has(arrival["guest"])):
				_guest_leaves()
				notes.append("The waiting guest gave up and left.")
			if arrival2["status"] == "waiting":
				arrival2["status"] = "left"
	return notes

func arrival_slot(n: int) -> Dictionary:
	return arrival if n == 1 else arrival2

func _guest_leaves() -> void:
	## An unserved guest leaves without penalty. Vivienne and story guests are rescheduled.
	var gid := String(arrival["guest"])
	if Rel.ids().has(gid):
		Rel.on_missed(self, gid)
	elif GuestStory.story_stay(self, gid, day) and not Staff.holds_candidates(self):
		GuestStory.on_missed(self, gid)
	arrival["status"] = "left"

func doze_off() -> Dictionary:
	if minute != Balance.DAY_END or last_settled_day >= day:
		return _fail("It isn't time to doze off.")
	location = {"map": "owner", "x": 290.0, "y": 184.0}
	return sleep("You wake in your own bed. Someone put a blanket over you.")

func sleep(wake_message: String = "") -> Dictionary:
	## End the day exactly once: settle checkouts, start the next day.
	if last_settled_day >= day:
		return _fail("The day has already been closed.")
	last_settled_day = day
	var settled := 0
	for sid: String in pending_checkouts():
		var r := checkout(sid)
		if r["ok"]:
			settled += 1
	var missed := Haunting.pending_tonight(self)   # still waiting at the end of the night; nothing is lost
	Ferry.end_of_day(self)
	if arrival["status"] == "waiting":
		_guest_leaves()
	if arrival2["status"] == "waiting":
		var gid2 := String(arrival2["guest"])
		if GuestStory.story_stay(self, gid2, day) and not Staff.holds_candidates(self):
			GuestStory.on_missed(self, gid2)
		arrival2["status"] = "left"
	if memory_stage == "active":
		memory_stage = "none"
	var wages := Staff.pay_wages(self)
	cash += Endgame.nightly_perk(self)
	day += 1
	_start_day()
	var msg := "Day %d begins." % day if wake_message.is_empty() else wake_message
	if Calendar.is_market_day(day):
		msg += " Today: market in the square."
	return _ok(msg, {"settled": settled, "wages": wages, "missed": missed, "scenes": GuestStory.owed_scenes(self)})

# ---------- guests and rooms ----------

func assign_guest(room_id: String, slot: int = 1) -> Dictionary:
	var arrival: Dictionary = arrival_slot(slot)
	if arrival["status"] != "waiting":
		return _fail("No guest is waiting.")
	if not rooms.has(room_id) or rooms[room_id]["condition"] != "ready":
		return _fail("That room isn't ready.")
	var gid: String = arrival["guest"]
	var g := Content.guest(gid)
	stay_counter += 1
	var sid := "stay_%d" % stay_counter
	var matched: bool = room_traits(room_id).has(g["pref"])
	stays[sid] = {"guest": gid, "room": room_id, "checkin_day": day, "checkout_day": day + 1,
		"matched": matched, "requests": [], "paid": false, "status": "active"}
	guest_log[gid] = day
	Requests.prepare(self, stays[sid])
	var opened := Requests.refresh(self, "checkin")
	rooms[room_id]["condition"] = "occupied"
	rooms[room_id]["stay_id"] = sid
	arrival["status"] = "seated"
	arrival["stay"] = sid
	if not met.has(gid):
		met.append(gid)
	if not relationships.has(gid):
		relationships[gid] = {"affinity": 0, "stage": "acquaintance"}
	var msg := "%s checks in to %s." % [g["name"], room_id.replace("_", " ").capitalize()]
	var first := Requests.first_open(stays[sid])
	if not first.is_empty():
		var fd := Requests.def(first["id"])
		if fd.get("kind", "") == "fetch":
			msg += " They would like %s." % Content.data()["items"].get(fd.get("item", ""), fd.get("item", ""))
	if not opened.is_empty():
		msg += " " + " ".join(opened)
	return _ok(msg, {"stay_id": sid, "matched": matched, "opened": opened})

func take_item(item: String) -> Dictionary:
	if carrying != "":
		return _fail("Your hands are full.")
	carrying = item
	return _ok("You pick up %s." % Content.item_name(item))

func put_back_item() -> Dictionary:
	if carrying == "":
		return _fail("You aren't carrying anything.")
	if carrying == "luggage":
		return _fail("Put the suitcase back on the harbour trolley.")
	var item := carrying
	carrying = ""
	return _ok("You put %s back." % Content.data()["items"].get(item, item))

## Leave the item in your hands in lost property at the reception desk.
func leave_in_lost_property() -> Dictionary:
	if carrying == "":
		return _fail("You aren't carrying anything.")
	if carrying == "luggage":
		return _fail("The suitcase goes back on the harbour trolley.")
	if lost_property.has(carrying):
		return _fail("Lost property already has one of those.")
	var item := carrying
	lost_property.append(item)
	carrying = ""
	return _ok("You leave %s in lost property." % Content.data()["items"].get(item, item))

func take_from_lost_property(item: String) -> Dictionary:
	if carrying != "":
		return _fail("Your hands are full.")
	if not lost_property.has(item):
		return _fail("Lost property doesn't have that.")
	lost_property.erase(item)
	carrying = item
	return _ok("You take %s from lost property." % Content.data()["items"].get(item, item))

func deliver_item(room_id: String) -> Dictionary:
	var s := stay_in_room(room_id)
	if s.is_empty():
		return _fail("Nobody is staying here.")
	if carrying == "":
		return _fail("That isn't what they asked for.")
	var r := Requests.deliver(self, s, carrying)
	if not r["ok"]:
		return _fail(r["msg"])
	carrying = ""
	var notes := Requests.refresh(self)
	var msg: String = r["msg"]
	if not notes.is_empty():
		msg += " " + " ".join(notes)
	return _ok(msg, {"paid": r["paid"], "request_id": r["id"]})

func stay_net(stay_id: String) -> int:
	return Balance.STAY_REVENUE - Balance.PREP_COST + (Balance.TIP if stays[stay_id]["matched"] else 0)

func checkout(stay_id: String) -> Dictionary:
	if not stays.has(stay_id):
		return _fail("Unknown stay.")
	var s: Dictionary = stays[stay_id]
	if s["paid"] or paid_stays.has(stay_id) or s["status"] == "settled":
		return _fail("That stay is already settled.")
	if s["status"] != "pending_checkout":
		return _fail("That guest isn't leaving yet.")
	if Requests.wake_pending(self, s):
		return _fail("%s asked for a knock before nine — they're not down yet." % Content.guest(s["guest"])["name"])
	var net := stay_net(stay_id)
	var handover := Requests.on_checkout(self, s)
	var story := GuestStory.on_checkout(self, s)
	net += int(handover["paid"])
	s["paid"] = true
	s["status"] = "settled"
	paid_stays.append(stay_id)
	cash += net
	var room_id: String = s["room"]
	if rooms[room_id]["stay_id"] == stay_id:
		rooms[room_id]["stay_id"] = ""
		rooms[room_id]["condition"] = "dirty"
	if Rel.ids().has(s["guest"]):
		Rel.on_checkout(self, s["guest"])
	var name: String = Content.guest(s["guest"])["name"]
	var tip := " (preference matched, +%d tip)" % Balance.TIP if s["matched"] else ""
	var msg := "%s checks out: +%d coins%s." % [name, net, tip]
	if not (handover["notes"] as Array).is_empty():
		msg += " " + " ".join(handover["notes"])
	var keepsake := String(story.get("keepsake", ""))
	if keepsake != "":
		var kname := Content.item_name(keepsake) if Content.data().get("items", {}).has(keepsake) \
			else String(Content.furniture(keepsake).get("name", keepsake.replace("_", " ").capitalize()))
		msg += " Left behind: %s." % kname
	var opened := Requests.refresh(self)
	if not opened.is_empty():
		msg += " " + " ".join(opened)
	return _ok(msg, {"net": net, "handover": handover["paid"], "scene": String(story.get("scene", "")), "keepsake": keepsake})

func clean_room(room_id: String) -> Dictionary:
	if rooms[room_id]["condition"] != "dirty":
		return _fail("Nothing to clean.")
	rooms[room_id]["condition"] = "needs_prep"
	return _ok("The room is clean. It still needs restocking.")

func restock_room(room_id: String) -> Dictionary:
	if rooms[room_id]["condition"] != "needs_prep":
		return _fail("Nothing to restock.")
	rooms[room_id]["condition"] = "ready"
	return _ok("The room is ready for a guest.")

func repair_cost(room_id: String) -> int:
	if room_id == "room_111" and not Wings.restored(self, "west_wing"):
		return 0
	return {"room_103": Balance.ROOM_103_REPAIR, "room_105": Balance.ROOM_105_REPAIR, "room_111": Balance.ROOM_111_REPAIR}.get(room_id, 0)

func repair_room(room_id: String) -> Dictionary:
	if repair_cost(room_id) == 0 or rooms[room_id]["condition"] != "locked":
		return _fail("Nothing to repair.")
	var cost := repair_cost(room_id)
	if cash < cost:
		return _fail("Repairs cost %d coins. You have %d." % [cost, cash])
	cash -= cost
	rooms[room_id]["condition"] = "dirty"
	return _ok("%s is repaired. -%d coins." % [room_id.replace("_", " ").capitalize(), cost])

## Shop purchases: furniture goes into the owned list, consumables go into your hands.
func shop_buy(shop: String, item: String) -> Dictionary:
	var price: int = int(Content.data()["shop"][shop].get(item, -1))
	if price < 0:
		return _fail("They don't sell that.")
	if not Clock.shop_open(self):
		return _fail("The shop is closed.")
	var is_furniture: bool = Content.data()["furniture"].has(item)
	if is_furniture and owned_furniture.has(item):
		return _fail("You already own that.")
	if not is_furniture and carrying != "":
		return _fail("Your hands are full.")
	if cash < price:
		return _fail("That costs %d coins. You have %d." % [price, cash])
	cash -= price
	if is_furniture:
		owned_furniture.append(item)
		return _ok("Bought: %s. Place it from any room's decor menu. -%d coins." % [Content.furniture(item)["name"], price])
	carrying = item
	return _ok("You buy %s. -%d coins." % [Content.item_name(item), price])

func do_errand() -> Dictionary:
	if errand_day == day:
		return _fail("No more errands today.")
	errand_day = day
	cash += Balance.ERRAND_REWARD
	return _ok("You run a small errand for the town: +%d coins." % Balance.ERRAND_REWARD)

const SERVICES := {
	"tea": ["library", Balance.TEA_START, Balance.EVENING_START],
	"dinner": ["kitchen", Balance.EVENING_START, Balance.DINNER_END],
}

func service_available(service: String) -> bool:
	if not SERVICES.has(service):
		return false
	var hours: Array = SERVICES[service]
	return Wings.restored(self, hours[0]) and minute >= int(hours[1]) and minute < int(hours[2]) and int(flags.get(service + "_service_day", 0)) != day

func serve(service: String) -> Dictionary:
	if not service_available(service):
		return _fail("Afternoon tea is served once a day, from 14:00 to 17:00." if service == "tea" else "Dinner is served once a day, from 17:00 to 20:00.")
	flags[service + "_service_day"] = day
	if service == "dinner" and carrying == "fish":
		carrying = ""
		var diners := 0
		for sid: String in stays:
			if stays[sid]["status"] in ["active", "pending_checkout"]:
				diners += 1
		var bonus := Balance.FISH_DINNER_BONUS * diners
		cash += bonus
		return _ok("You serve Nell's fish at dinner. +%d coins from %d delighted guest%s." % [bonus, diners, "" if diners == 1 else "s"], {"bonus": bonus})
	return _ok("You set out afternoon tea in the library." if service == "tea" else "You serve dinner in the dining room.")

func set_furniture(room_id: String, item_id: String) -> Dictionary:
	if rooms[room_id]["condition"] == "occupied":
		return _fail("Guests are staying here.")
	var item := Content.furniture(item_id)
	if item.is_empty():
		return _fail("Unknown item.")
	if not owned_furniture.has(item_id):
		if item.get("keepsake", false):
			return _fail("%s belongs to the haunting, not the furniture shop." % item["name"])
		if item.get("shop", false):
			return _fail("%s is only sold at the antique shop in town." % item["name"])
		if cash < int(item["cost"]):
			return _fail("%s costs %d coins." % [item["name"], item["cost"]])
		cash -= int(item["cost"])
		owned_furniture.append(item_id)
	rooms[room_id]["furniture"][item["slot"]] = item_id
	return _ok("%s placed." % item["name"])

# ---------- clues, haunting ----------

func inspect_clue(clue_id: String) -> Dictionary:
	## Records a clue once; returns first=false on repeat inspections.
	if clues.has(clue_id):
		return {"ok": true, "first": false, "msg": ""}
	clues.append(clue_id)
	if clue_id == "clue_photo":
		flags["photo_taken"] = true
	changed.emit()
	return {"ok": true, "first": true, "msg": ""}

func place_photo() -> Dictionary:
	if not bool(flags.get("photo_taken", false)):
		return _fail("You have nothing to place here.")
	if rooms["room_103"]["condition"] == "locked":
		return _fail("Room 103 is locked.")
	if bool(flags.get("photo_placed", false)):
		return _fail("The photograph is already here.")
	flags["photo_placed"] = true
	return _ok("You set the photograph on the bedside table.")

func begin_memory() -> Dictionary:
	if not can_enter_memory():
		return _fail("Nothing happens.")
	memory_stage = "active"
	return _ok("")

func leave_memory() -> Dictionary:
	if memory_stage == "active":
		memory_stage = "none"
	return _ok("You step back into the present. Your clues are kept.")

func resolve_memory(choice_correct: bool) -> Dictionary:
	if memory_stage == "resolved":
		return _fail("Eleanor has already moved on.")
	if memory_stage != "active":
		return _fail("There is no memory to resolve.")
	if not clues.has("clue_letter"):
		return _fail("Read the letter first.")
	if not choice_correct:
		return {"ok": true, "correct": false, "msg": ""}
	memory_stage = "resolved"
	haunt_tonight = false
	flags["stairwell_revealed"] = true
	if not relics.has("silver_key"):
		relics.append("silver_key")
	if not clues.has("clue_floorplan"):
		clues.append("clue_floorplan")
	return _ok("Eleanor's story is complete. A floor plan appears in the ledger.", {"correct": true})

# ---------- ledger view ----------

func ledger_lines() -> Array[String]:
	var out: Array[String] = []
	out.append("Day %d (%s), %s. Coins: %d" % [day, Calendar.label(day), phase_name(), cash])
	out.append("")
	out.append("GUESTS")
	var any := false
	var ids: Array = stays.keys()
	if ids.size() > 5:
		out.append("  (%d earlier stays not shown)" % (ids.size() - 5))
		ids = ids.slice(ids.size() - 5)
	for sid: String in ids:
		var s: Dictionary = stays[sid]
		any = true
		out.append("  %s. %s, Day %d (%s)" % [Content.guest(s["guest"])["name"], s["room"].replace("_", " ").capitalize(), s["checkin_day"], s["status"].replace("_", " ")])
	if not any:
		out.append("  (none yet)")
	for r: Dictionary in open_requests():
		var item := String(r.get("item", ""))
		if item == "":
			out.append("  Request: %s in %s (%s)" % [r["guest"], r["room_name"], r.get("kind", "")])
		else:
			out.append("  Request: %s in %s wants %s" % [r["guest"], r["room_name"], Content.item_name(item)])
	var tomorrow := Guests.for_day(self, day + 1, 1)
	if tomorrow != "":
		out.append("  Expected tomorrow: %s (prefers %s)" % [Content.guest(tomorrow)["name"], Content.guest(tomorrow)["pref"]])
	if not (rooms.has("room_107") and rooms["room_107"]["condition"] != "locked"):
		out.append("  The west wing has a second guest room: a second guest a day needs the west wing open (Room 107).")
	elif tomorrow != "" and Ferry.boat_runs(day + 1):
		var second := Guests.for_day(self, day + 1, 2, tomorrow)
		if second != "":
			out.append("  Expected tomorrow (second room): %s (prefers %s)" % [Content.guest(second)["name"], Content.guest(second)["pref"]])
	out.append("")
	out.append("STRANGE ENTRIES")
	if clues.has("clue_ledger"):
		out.append("  Eleanor Hale signs in every evening. Room 103. The room is always empty.")
	else:
		out.append("  (read the ledger book on the desk)")
	for c: String in clues:
		match c:
			"clue_photo": out.append("  A photograph of a woman at a piano, found behind the lobby wallpaper.")
			"clue_letter": out.append("  A letter she never sent, found in the memory of Room 103.")
			"clue_floorplan": out.append("  Floor plan: a sealed stairwell behind the lobby wall.")
			"clue_porter": out.append("  Night porter A. Quill kept a round that never ended. It ends at a cellar door.")
			"clue_cellar_orders": out.append("  The cellar was sealed on the storm night on orders, not by accident.")
			"clue_lamps_ritual": out.append("  The lamps were lit to keep something quiet, not to guide guests.")
	if relics.has("silver_key"):
		out.append("  Relic: a silver room key.")
	if relics.has("lamp_key"):
		out.append("  Relic: the night porter's lamp-key.")
	if Porter.on_duty(self) and not Clock.where(self, "ambrose").is_empty():
		out.append("  Night porter Ambrose Quill is on duty. \"%s\"" % Porter.night_hint(self))
	out.append("")
	out.append("JOURNAL")
	if met.is_empty():
		out.append("  You have not met anyone yet.")
	for gid: String in met:
		var stage := "acquaintance"
		if Rel.ids().has(gid):
			var rr := Rel.v(self, gid)
			stage = Rel.stage_name(rr)
			if rr["presence"] == "stay" and (rr["missed"] or not Rel.is_present(self, gid)):
				stage += " (returns around day %d)" % int(rr["next_visit"])
			if partner == gid:
				stage += " (your partner)"
		out.append("  %s: %s" % [Content.guest(gid)["name"], stage])
	return out

# ---------- persistence ----------

func to_dict() -> Dictionary:
	Wings.stars(self)   # keep the high-water mark current whenever state is read or saved
	return {"version": Balance.SAVE_VERSION, "day": day, "minute": minute, "fired_today": fired_today.duplicate(), "cash": cash, "rooms": rooms.duplicate(true),
		"stays": stays.duplicate(true), "paid_stays": paid_stays.duplicate(), "stay_counter": stay_counter,
		"arrival": arrival.duplicate(), "arrival2": arrival2.duplicate(), "errand_day": errand_day, "last_settled_day": last_settled_day,
		"carrying": carrying, "clues": clues.duplicate(), "flags": flags.duplicate(), "relics": relics.duplicate(),
		"owned_furniture": owned_furniture.duplicate(), "met": met.duplicate(), "relationships": relationships.duplicate(true),
		"memory_stage": memory_stage, "haunt_tonight": haunt_tonight, "hauntings": hauntings.duplicate(true), "partner": partner,
		"wings": wings.duplicate(true), "staff": staff.duplicate(true), "festivals_seen": festivals_seen.duplicate(), "endgame": endgame.duplicate(), "stars_best": stars_best, "location": location.duplicate(),
		"settings": settings.duplicate(), "epilogue_shown": epilogue_shown, "intro_seen": intro_seen,
		"satchel": satchel.duplicate(), "shore": shore.duplicate(true),
		"guest_stories": guest_stories.duplicate(true), "guest_log": guest_log.duplicate(),
		"lost_property": lost_property.duplicate()}

static func validate(d: Variant) -> String:
	## Returns "" when d is a loadable save, else the reason it isn't.
	if not d is Dictionary:
		return "not an object"
	var dd: Dictionary = d
	for k: String in ["version", "day", "cash", "rooms", "stays", "arrival"]:
		if not dd.has(k):
			return "missing " + k
	if not _whole_number(dd["version"]) or int(dd["version"]) < 1:
		return "bad version"
	if int(dd["version"]) > Balance.SAVE_VERSION:
		return "save is from a newer version"
	var old := int(dd["version"]) < 4
	var time: Variant = dd.get("phase" if old else "minute")
	if not _whole_number(dd["day"]) or int(dd["day"]) < 1 or not _whole_number(time):
		return "bad clock"
	if old and (int(time) < 0 or int(time) > Balance.NIGHT):
		return "bad clock"
	if not old:
		if int(time) < Balance.DAY_START or int(time) > Balance.DAY_END or not dd.get("fired_today") is Array:
			return "bad clock"
		for id: Variant in dd["fired_today"]:
			if not id is String:
				return "bad clock event"
	if not _whole_number(dd["cash"]) or int(dd["cash"]) < 0:
		return "bad cash"
	if not dd["rooms"] is Dictionary or not dd["rooms"].has("room_101") or not dd["rooms"].has("room_103"):
		return "bad rooms"
	if not dd["stays"] is Dictionary or not dd["arrival"] is Dictionary or not dd.get("settings", {}) is Dictionary:
		return "bad save data"
	var shape := _shape_error(dd)
	if shape != "":
		return shape
	return ""

static func _whole_number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and floorf(value) == value)

## Full type check for the optional fields. Legacy saves may omit fields; anything
## present must have the right shape before from_dict touches state.
static func _shape_error(dd: Dictionary) -> String:
	for k: String in ["arrival2", "flags", "relationships", "hauntings", "wings", "staff", "endgame", "location", "shore", "satchel", "guest_stories", "guest_log"]:
		if dd.has(k) and not dd[k] is Dictionary:
			return "bad " + k
	for k: String in ["paid_stays", "clues", "relics", "owned_furniture", "met", "festivals_seen", "lost_property"]:
		if dd.has(k) and not dd[k] is Array:
			return "bad " + k
	for k: String in ["clues", "relics", "owned_furniture", "met", "paid_stays", "festivals_seen", "lost_property"]:
		if dd.has(k):
			for item: Variant in dd[k]:
				if not item is String:
					return "bad " + k
	if dd.has("fired_today") and not dd["fired_today"] is Array:
		return "bad clock"
	for k: String in ["carrying", "memory_stage", "partner"]:
		if dd.has(k) and not dd[k] is String:
			return "bad " + k
	for k: String in ["haunt_tonight", "epilogue_shown", "intro_seen"]:
		if dd.has(k) and not dd[k] is bool:
			return "bad " + k
	for k: String in ["stay_counter", "errand_day", "last_settled_day", "stars_best"]:
		if dd.has(k) and not _whole_number(dd[k]):
			return "bad " + k
	if dd.has("rooms"):
		for rid: Variant in dd["rooms"]:
			if not dd["rooms"][rid] is Dictionary:
				return "bad rooms"
			var room: Dictionary = dd["rooms"][rid]
			if not room.get("condition", "") is String or not room.get("stay_id", "") is String \
					or not room.get("furniture", {}) is Dictionary:
				return "bad rooms"
	if dd.has("stays"):
		for sid: Variant in dd["stays"]:
			if not dd["stays"][sid] is Dictionary:
				return "bad stays"
			var st: Dictionary = dd["stays"][sid]
			if st.has("requests") and not st["requests"] is Array:
				return "bad requests"
	if dd.has("satchel"):
		for item: Variant in dd["satchel"]:
			if not item is String or not _whole_number(dd["satchel"][item]):
				return "bad satchel"
	if dd.has("shore"):
		var shore_d: Dictionary = dd["shore"]
		if shore_d.has("day") and not _whole_number(shore_d["day"]):
			return "bad shore"
		if shore_d.has("taken") and not shore_d["taken"] is Array:
			return "bad shore"
		if shore_d.has("bottles_read") and not shore_d["bottles_read"] is Array:
			return "bad shore"
	if dd.has("guest_stories"):
		for gid: Variant in dd["guest_stories"]:
			if not dd["guest_stories"][gid] is Dictionary:
				return "bad guest_stories"
			var story: Dictionary = dd["guest_stories"][gid]
			if not story.get("again", false) is bool or not story.get("scene", "") is String:
				return "bad guest_stories"
			for key: String in ["visit", "next_visit"]:
				if story.has(key) and (not _whole_number(story[key]) or int(story[key]) < 0):
					return "bad guest_stories"
	if dd.has("guest_log"):
		for gid: Variant in dd["guest_log"]:
			if not dd["guest_log"][gid] is int and not dd["guest_log"][gid] is float:
				return "bad guest_log"
			if not _whole_number(dd["guest_log"][gid]):
				return "bad guest_log"
	if dd.has("relationships"):
		for cid: Variant in dd["relationships"]:
			if not dd["relationships"][cid] is Dictionary:
				return "bad relationships"
	if dd.has("hauntings"):
		for hid: Variant in dd["hauntings"]:
			if not dd["hauntings"][hid] is Dictionary:
				return "bad hauntings"
	return ""

func from_dict(d: Dictionary) -> bool:
	if validate(d) != "":
		return false
	if int(d["version"]) < Balance.SAVE_VERSION:
		d = SaveManager.migrate(d)
		if validate(d) != "":
			return false
	# Decode into a temporary state so a failed load can never mutate the live run.
	var candidate := GameState.new()
	if not candidate._load_dict(d):
		return false
	_adopt(candidate)
	changed.emit()
	return true

func _load_dict(d: Dictionary) -> bool:
	if validate(d) != "":
		return false
	day = int(d["day"])
	minute = int(d["minute"])
	fired_today.assign(d["fired_today"])
	cash = int(d["cash"])
	rooms = (d["rooms"] as Dictionary).duplicate(true)
	stays = (d["stays"] as Dictionary).duplicate(true)
	paid_stays = d.get("paid_stays", []).duplicate()
	stay_counter = int(d.get("stay_counter", stays.size()))
	arrival = (d["arrival"] as Dictionary).duplicate()
	arrival2 = (d.get("arrival2", {"guest": "", "status": "none"}) as Dictionary).duplicate()
	errand_day = int(d.get("errand_day", 0))
	last_settled_day = int(d.get("last_settled_day", 0))
	carrying = d.get("carrying", "")
	clues = d.get("clues", []).duplicate()
	flags = d.get("flags", {}).duplicate()
	relics = d.get("relics", []).duplicate()
	owned_furniture = d.get("owned_furniture", owned_furniture).duplicate()
	met = d.get("met", []).duplicate()
	relationships = d.get("relationships", {}).duplicate(true)
	memory_stage = d.get("memory_stage", "none")
	haunt_tonight = bool(d.get("haunt_tonight", false))
	hauntings = (d.get("hauntings", {}) as Dictionary).duplicate(true)
	Haunting.st(self, "porter")
	partner = String(d.get("partner", ""))
	wings = (d.get("wings", {}) as Dictionary).duplicate(true)
	staff = (d.get("staff", {}) as Dictionary).duplicate(true)
	festivals_seen = d.get("festivals_seen", []).duplicate()
	endgame = (d.get("endgame", {"stage": "none", "legacy": ""}) as Dictionary).duplicate()
	stars_best = int(d.get("stars_best", 1))
	for extra: String in ["room_107", "room_109", "room_111"]:
		if not rooms.has(extra):
			rooms[extra] = {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}}
	if not rooms.has("room_105"):
		rooms["room_105"] = {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}}
	for cid: String in relationships.keys():
		if Rel.ids().has(cid):
			Rel.ensure(self, cid)
	Romance.ensure(self)
	location = d.get("location", location).duplicate()
	settings = DEFAULT_SETTINGS.duplicate()
	settings["clock_speed"] = d.get("settings", {}).get("clock_speed", "normal")   # older saves also held comfort settings
	if settings["clock_speed"] not in ["normal", "relaxed"]:
		settings["clock_speed"] = "normal"
	epilogue_shown = bool(d.get("epilogue_shown", false))
	intro_seen = bool(d.get("intro_seen", false))
	satchel = {}
	for item: String in (d.get("satchel", {}) as Dictionary):
		var n := int(d["satchel"][item])
		if n > 0:
			satchel[item] = mini(n, Balance.SATCHEL_CAP)
	shore = {"day": 0, "taken": [], "bottles_read": []}
	shore.merge((d.get("shore", {}) as Dictionary).duplicate(true), true)
	guest_stories = (d.get("guest_stories", {}) as Dictionary).duplicate(true)
	guest_log = (d.get("guest_log", {}) as Dictionary).duplicate()
	lost_property = []
	for item: Variant in d.get("lost_property", []):
		if item is String and not lost_property.has(item):
			lost_property.append(item)
	# Sanitize request entries: unknown ids and unknown states are ignored.
	for sid: String in stays:
		var st: Dictionary = stays[sid]
		var raw: Variant = st.get("requests", [])
		var clean: Array = []
		if raw is Array:
			for entry: Variant in raw:
				if not entry is Dictionary:
					continue
				var id := str(entry.get("id", ""))
				var state := str(entry.get("state", ""))
				if not Requests.def(id).is_empty() and state in Requests.STATES:
					clean.append({"id": id, "state": state})
		st["requests"] = clean
	return true

func _adopt(other: GameState) -> void:
	day = other.day
	minute = other.minute
	fired_today.assign(other.fired_today)
	cash = other.cash
	rooms = other.rooms
	stays = other.stays
	paid_stays = other.paid_stays
	stay_counter = other.stay_counter
	arrival = other.arrival
	arrival2 = other.arrival2
	errand_day = other.errand_day
	last_settled_day = other.last_settled_day
	carrying = other.carrying
	clues = other.clues
	flags = other.flags
	relics = other.relics
	owned_furniture = other.owned_furniture
	met = other.met
	relationships = other.relationships
	memory_stage = other.memory_stage
	hauntings = other.hauntings
	partner = other.partner
	wings = other.wings
	staff = other.staff
	festivals_seen = other.festivals_seen
	endgame = other.endgame
	stars_best = other.stars_best
	haunt_tonight = other.haunt_tonight
	location = other.location
	settings = other.settings
	epilogue_shown = other.epilogue_shown
	intro_seen = other.intro_seen
	satchel = other.satchel
	shore = other.shore
	guest_stories = other.guest_stories
	guest_log = other.guest_log
	lost_property = other.lost_property
