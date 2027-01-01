class_name Townsfolk
## Morning life in town: tables and seated patrons in the cafe and square 09:00-13:00,
## named villagers on their morning rounds, and rotating shopkeeper small talk.
## Patron presence is derived from (day, minute) like the tide; per-day talk once-guards
## live in the persisted flags dict, so nothing new is saved.

const CAFE_TABLES: Array[String] = ["cafe_table_a", "cafe_table_b", "cafe_table_c"]
const SQUARE_TABLES: Array[String] = ["town_table_a", "town_table_b"]
const VILLAGERS: Array[String] = ["mira_todd", "bram_cotter", "june_hale"]

## Patrons come out between the cafe opening (09:00) and the ferry docking (13:00).
static func morning_life(s: GameState) -> bool:
	return s.minute >= Balance.SHOP_OPEN and s.minute < Balance.BOAT_TIME

static func _patron_defs() -> Array:
	return Content.data().get("townsfolk", {}).get("patrons", [])

static func _villagers() -> Dictionary:
	return Content.data().get("townsfolk", {}).get("villagers", {})

static func patron_def(id: String) -> Dictionary:
	for d: Dictionary in _patron_defs():
		if String(d.get("id", "")) == id:
			return d
	return {}

static func villager_def(id: String) -> Dictionary:
	return _villagers().get(id, {})

static func patron_label(id: String) -> String:
	var d := patron_def(id)
	var nm := String(d.get("name", id))
	return nm.left(1).to_upper() + nm.substr(1)

static func patron_tex(id: String) -> String:
	return String(patron_def(id).get("tex", "char_" + id))

## A stable per-day order of the patron roster (hash of day + salt + id).
static func _patron_order(s: GameState, salt: String) -> Array[String]:
	var ids: Array[String] = []
	for d: Dictionary in _patron_defs():
		ids.append(String(d["id"]))
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ha := Shore._hash([s.day, salt, a])
		var hb := Shore._hash([s.day, salt, b])
		return ha < hb if ha != hb else a < b)
	return ids

## Who sits where in the morning: [{id, map, table}]. One to three patrons in the cafe
## and none or one at a square table; the same on reload.
static func patrons(s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not morning_life(s):
		return out
	var ids := _patron_order(s, "patrons")
	var i := 0
	var cafe_n: int = 1 + Shore._hash([s.day, "cafe_seats"]) % 3
	for t: int in cafe_n:
		if i >= ids.size():
			break
		out.append({"id": ids[i], "map": "cafe", "table": CAFE_TABLES[t]})
		i += 1
	var square_n: int = Shore._hash([s.day, "square_seats"]) % 2
	for t: int in square_n:
		if i >= ids.size():
			break
		out.append({"id": ids[i], "map": "town", "table": SQUARE_TABLES[t]})
		i += 1
	return out

## First talk of the day gives a line chosen by day; the rest of the day is a nod.
static func _once_line(s: GameState, key: String, lines: Array, busy: String) -> String:
	if lines.is_empty():
		return busy
	var flag := "talk_%s_day" % key
	if int(s.flags.get(flag, 0)) == s.day:
		return busy
	s.flags[flag] = s.day
	return String(lines[Shore._hash([s.day, key]) % lines.size()])

static func patron_talk(s: GameState, id: String) -> String:
	var d := patron_def(id)
	return _once_line(s, "patron_" + id, d.get("lines", []), "They smile around their cup and leave you to the morning.")

## A villager with "rumour": true passes on the first rumour the player has not heard yet
## (Word.next), so a morning walk can point at the next guest without spending Nell's day.
static func villager_talk(s: GameState, id: String) -> String:
	var d := villager_def(id)
	var busy := String(d.get("busy", "They nod, busy with the morning."))
	var flag := "talk_%s_day" % id
	if int(s.flags.get(flag, 0)) == s.day:
		return busy
	s.flags[flag] = s.day
	if bool(d.get("rumour", false)):
		var r := Word.next(s)
		if not r.is_empty():
			return String(r.get("line", ""))
	var lines: Array = d.get("lines", [])
	if lines.is_empty():
		return busy
	return String(lines[Shore._hash([s.day, id]) % lines.size()])

## Shopkeeper small talk: dialogue nodes base, base_2 .. base_5 rotate by day.
static func shop_talk_node(s: GameState, base: String) -> String:
	var d: Dictionary = Content.data().get("dialogue", {})
	var ids: Array[String] = []
	if d.has(base):
		ids.append(base)
	for i in range(2, 6):
		var id := "%s_%d" % [base, i]
		if d.has(id):
			ids.append(id)
	if ids.is_empty():
		return base
	return ids[(s.day - 1) % ids.size()]
