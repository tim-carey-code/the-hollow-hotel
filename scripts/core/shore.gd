class_name Shore
## Tides, beachcombing, the satchel, bottles and Nell's stall (6c). Scene-free.
## The tide is derived from (day, minute) and never saved. Finds are chosen deterministically
## from (day, season, spot, tide), and the spots taken today are kept in `shore.taken`.

const TIDE_SPOTS: Array[String] = ["tide_a", "tide_b"]
const POOL_SPOT := "pool"
const ALL_YEAR: Array[String] = ["sea_glass", "cockle_shell", "driftwood", "gull_feather"]
const SEASONAL := {"autumn": "lantern_scrap", "winter": "amber", "spring": "gull_egg", "summer": "starfish"}

# ---------- tide ----------

## Minute of the day's first high water (07:00 on day 1, 50 minutes later each day).
static func first_high(day: int) -> int:
	var shift := posmod((day - 1) * Balance.TIDE_DAILY_SHIFT, Balance.TIDE_PERIOD)
	return Balance.TIDE_FIRST_HIGH + shift

## Minutes since the last high water (0..TIDE_PERIOD-1).
static func _phase(day: int, minute: int) -> int:
	return posmod(minute - first_high(day), Balance.TIDE_PERIOD)

static func is_low(day: int, minute: int) -> bool:
	return absi(_phase(day, minute) - Balance.TIDE_PERIOD / 2) <= Balance.TIDE_LOW_WINDOW

static func state(day: int, minute: int) -> String:
	return "low" if is_low(day, minute) else "high"

## The next turning point after `minute`: {kind: "high"|"low", minute}.
static func next_turn(day: int, minute: int) -> Dictionary:
	var p := _phase(day, minute)
	var half := Balance.TIDE_PERIOD / 2
	if p < half:
		return {"kind": "low", "minute": minute + half - p}
	return {"kind": "high", "minute": minute + Balance.TIDE_PERIOD - p}

static func tide_line(day: int, minute: int) -> String:
	var t := next_turn(day, minute)
	var now := "Low tide" if is_low(day, minute) else "The tide is in"
	return "%s. %s water at %s." % [now, "Low" if t["kind"] == "low" else "High", Clock.format_time(int(t["minute"]))]

## Short HUD form, e.g. "Low 14:10".
static func hud_label(day: int, minute: int) -> String:
	var t := next_turn(day, minute)
	return "%s %s" % ["Low" if t["kind"] == "low" else "High", Clock.format_time(int(t["minute"]))]

## The cave mouth under the point shows only at night at low water. Not a haunting; no warning.
static func cave_open(s: GameState) -> bool:
	return s.phase == Balance.NIGHT and is_low(s.day, s.minute)

# ---------- finds ----------

static func _st(s: GameState) -> Dictionary:
	if int(s.shore.get("day", 0)) != s.day:
		s.shore["day"] = s.day
		s.shore["taken"] = []
	return s.shore

static func _hash(parts: Array) -> int:
	var h := 2166136261
	for c: int in "|".join(parts.map(func(x: Variant) -> String: return str(x))).to_utf8_buffer():
		h = ((h ^ c) * 16777619) & 0xFFFFFFFF
	return h

static func _seasonal_ok(day: int) -> bool:
	# The lantern scrap only washes up after the Lantern Festival (autumn 21).
	return Calendar.season(day) != "autumn" or Calendar.day_of_season(day) > 21

## The find lying at a spot right now, or "" (rock pools only show at low tide).
static func find_at(day: int, minute: int, spot: String) -> String:
	if spot == POOL_SPOT and not is_low(day, minute):
		return ""
	if spot != POOL_SPOT and not TIDE_SPOTS.has(spot):
		return ""
	var h := _hash([day, Calendar.season(day), spot, state(day, minute)])
	if h % 5 == 0 and _seasonal_ok(day):
		return String(SEASONAL[Calendar.season(day)])
	return ALL_YEAR[(h / 5) % ALL_YEAR.size()]

static func spots_now(s: GameState) -> Array[String]:
	var out: Array[String] = []
	var taken: Array = _st(s)["taken"]
	for spot: String in TIDE_SPOTS + [POOL_SPOT]:
		if not taken.has(spot) and find_at(s.day, s.minute, spot) != "":
			out.append(spot)
	return out

static func find_name(item: String) -> String:
	return String(Content.data().get("finds", {}).get(item, {}).get("name", item.replace("_", " ")))

static func find_value(item: String) -> int:
	return int(Content.data().get("finds", {}).get(item, {}).get("value", 0))

static func take_find(s: GameState, spot: String) -> Dictionary:
	var st := _st(s)
	if (st["taken"] as Array).has(spot):
		return s._fail("You've already combed this stretch today.")
	var item := find_at(s.day, s.minute, spot)
	if item == "":
		return s._fail("The tide is in over the rock pools." if spot == POOL_SPOT else "Nothing here but shingle.")
	if int(s.satchel.get(item, 0)) >= Balance.SATCHEL_CAP:
		return s._fail("Your satchel already holds %d of those." % Balance.SATCHEL_CAP)
	(st["taken"] as Array).append(spot)
	s.satchel[item] = int(s.satchel.get(item, 0)) + 1
	return s._ok("Into the satchel: %s." % find_name(item), {"item": item})

static func satchel_lines(s: GameState) -> Array[String]:
	var out: Array[String] = []
	for item: String in s.satchel:
		if int(s.satchel[item]) > 0:
			out.append("%s x%d" % [find_name(item), int(s.satchel[item])])
	return out

# ---------- bottles ----------

## The earliest unread bottle whose day has come; it waits on the tideline until read.
static func bottle_today(s: GameState) -> Dictionary:
	for b: Dictionary in Content.data().get("bottles", []):
		if int(b["day"]) <= s.day and not (s.shore.get("bottles_read", []) as Array).has(b["id"]):
			return b
	return {}

static func read_bottle(s: GameState) -> Dictionary:
	var b := bottle_today(s)
	if b.is_empty():
		return s._fail("No bottle today.")
	var read: Array = s.shore.get("bottles_read", [])
	read.append(b["id"])
	s.shore["bottles_read"] = read
	return s._ok("", {"bottle": b["id"], "text": b["text"]})

# ---------- Nell's stall ----------

static func nell_open(s: GameState) -> bool:
	return not Clock.where(s, "nell").is_empty()

## Who is behind the fish stall: Nell 07:00-15:00, Theo 15:00-18:00 after his story.
static func stall_open(s: GameState) -> bool:
	return nell_open(s) or GuestStory.afterwards_selling(s, "theo_lark")

static func stall_trader(s: GameState) -> String:
	if nell_open(s):
		return "nell"
	if GuestStory.afterwards_selling(s, "theo_lark"):
		return "theo"
	return ""

static func buy_fish(s: GameState) -> Dictionary:
	if not stall_open(s):
		return s._fail("Nell's stall is shut. She sells from 07:00 to 15:00.")
	if s.carrying != "":
		return s._fail("Your hands are full.")
	if s.cash < Balance.FISH_PRICE:
		return s._fail("Fish is %d coins. You have %d." % [Balance.FISH_PRICE, s.cash])
	s.cash -= Balance.FISH_PRICE
	s.carrying = "fish"
	var who := "Theo" if stall_trader(s) == "theo" else "Nell"
	return s._ok("%s wraps a fish in newspaper. -%d coins." % [who, Balance.FISH_PRICE])

static func sell_find(s: GameState, item: String) -> Dictionary:
	if not stall_open(s):
		return s._fail("Nell's stall is shut.")
	if int(s.satchel.get(item, 0)) <= 0:
		return s._fail("You don't have any.")
	var value := find_value(item)
	s.satchel[item] = int(s.satchel[item]) - 1
	if int(s.satchel[item]) <= 0:
		s.satchel.erase(item)
	s.cash += value
	var who := "Theo" if stall_trader(s) == "theo" else "Nell"
	return s._ok("%s buys %s: +%d coins." % [who, find_name(item), value], {"value": value})

## One line of gossip a day; the first ever mentions Ned.
static func nell_gossip(s: GameState) -> String:
	var rumour := Word.tell(s)
	if rumour != "":
		return rumour
	var lines: Array = Content.data().get("nell", {}).get("gossip", [])
	if not bool(s.flags.get("nell_met", false)):
		s.flags["nell_met"] = true
		return String(Content.data().get("nell", {}).get("first", ""))
	if lines.is_empty():
		return ""
	return String(lines[(s.day - 1) % lines.size()])
