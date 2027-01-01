class_name FlowDesk
extends RefCounted
## Desk, check-in, check-out, room guest, item sources, tea and dinner (moved from hotel.gd). `h` is the Hotel scene node.

var h: Node

func _init(hotel: Node) -> void:
	h = hotel

func s() -> GameState:
	return Game.state

func desk() -> void:
	var s := Game.state
	var opts: Array = []
	if Requests.has_open(s):
		opts.append("Look at the request board")
	if s.errand_available():
		opts.append("Run a small errand for the town (+%d coins)" % Balance.ERRAND_REWARD)
	var missed_id := ""
	var letter_id := ""
	for cid: String in Rel.ids():
		if Rel.introduced(s, cid) and Rel.v(s, cid)["missed"] and missed_id == "":
			missed_id = cid
		if Rel.introduced(s, cid) and Rel.letter_available(s, cid) and letter_id == "":
			letter_id = cid
	if missed_id != "":
		opts.append("Write to %s and rearrange the visit" % Rel.first_name(missed_id))
	if letter_id != "":
		opts.append("Read the letter from %s" % Rel.first_name(letter_id))
	opts.append("Lost property")
	opts.append("Open the guest ledger")
	opts.append("Never mind")
	var i: int = await h.box.ask("Reception desk", "A brass bell, a rack of keys and a ledger bound in cracked leather." + ("" if s.errand_available() else " No more errands today."), opts)
	var choice: String = opts[i]
	if choice.begins_with("Look"):
		await request_board()
	elif choice.begins_with("Run"):
		s.do_errand()
	elif choice.begins_with("Write"):
		await h._say(Rel.reschedule(s, missed_id)["msg"])
	elif choice.begins_with("Read the letter"):
		await h._play(Rel.read_letter(s, letter_id))
	elif choice == "Lost property":
		await lost_property_menu()
	elif choice.begins_with("Open"):
		await h._open_ledger()

func request_board() -> void:
	await h.box.ask("Request board", Requests.board_text(Game.state), ["Close"])

func serve_requests(service: String) -> void:
	var s := Game.state
	var r := Requests.service_ran(s, service)
	if not r.get("ok", false):
		return
	Requests.refresh(s)
	for n: String in r.get("notes", []):
		Game.toast.emit(n)
	var thanks: Array = r.get("thanks", [])
	if not thanks.is_empty():
		await h._say("\"%s\"" % String(thanks[0]))

func lost_property_menu() -> void:
	var s := Game.state
	while true:
		var opts: Array = []
		var keys: Array = []
		if s.carrying != "" and s.carrying != "luggage" and not s.lost_property.has(s.carrying):
			opts.append("Leave %s" % Content.data()["items"].get(s.carrying, s.carrying))
			keys.append("leave")
		for item: String in s.lost_property:
			opts.append("Take %s" % Content.data()["items"].get(item, item))
			keys.append("take:" + item)
		opts.append("Never mind")
		keys.append("")
		var i: int = await h.box.ask("Lost property", "One of each item, kept behind the desk.", opts)
		var k: String = keys[i]
		if k == "leave":
			s.leave_in_lost_property()
		elif k.begins_with("take:"):
			s.take_from_lost_property(k.substr(5))
		else:
			return

func item_source(item: String, flavor: String) -> void:
	var s := Game.state
	var item_name: String = Content.item_name(item)
	if s.carrying == "":
		var i: int = await h.box.ask("", flavor, ["Take " + item_name, "Leave it"])
		if i == 0:
			s.take_item(item)
	elif s.carrying == item:
		var i2: int = await h.box.ask("", "You are carrying " + item_name + ".", ["Put it back", "Keep it"])
		if i2 == 0:
			s.put_back_item()
	else:
		await h._say("Your hands are full. (Put your item back at its shelf, or deliver it.)")

func item_menu(items: Array[String], title: String, flavor: String) -> void:
	var s := Game.state
	while true:
		if s.carrying != "":
			if items.has(s.carrying):
				var pi: int = await h.box.ask(title, flavor, ["Put back %s" % Content.data()["items"].get(s.carrying, s.carrying), "Keep it"])
				if pi == 0:
					s.put_back_item()
					h._refresh_state()
					return
			else:
				await h._say("Your hands are full. (Put your item back at its shelf, or deliver it.)")
			return
		var opts: Array = []
		for item: String in items:
			opts.append("Take %s" % Content.data()["items"].get(item, item))
		opts.append("Leave it")
		var i: int = await h.box.ask(title, flavor, opts)
		if i >= items.size():
			return
		var r := s.take_item(items[i])
		Game.toast.emit(String(r.get("msg", "")))
		h._refresh_state()
		return

func tea_urn() -> void:
	var s := Game.state
	var flavor := "The tea urn. Afternoon tea is served from 14:00 to 17:00."
	if not s.service_available("tea"):
		await item_source("tea", flavor)
		return
	var i: int = await h.box.ask("Tea urn", flavor, ["Serve afternoon tea", "Tea for a guest", "Never mind"])
	if i == 0:
		s.serve("tea")
	elif i == 1:
		await item_source("tea", flavor)

func dinner() -> void:
	var s := Game.state
	var flavor := "Dinner is served from 17:00 to 20:00."
	if not s.service_available("dinner"):
		await h._say(flavor, "Dining room")
		return
	var i: int = await h.box.ask("Dining room", flavor, ["Serve dinner", "Not yet"])
	if i == 0 and s.serve("dinner")["ok"]:
		await h.f5.dining()
		await serve_requests("dinner")

func check_in(slot: int = 1) -> void:
	var s := Game.state
	var gid := String(s.arrival_slot(slot)["guest"])
	var g := Content.guest(gid)
	var greeting: String = GuestStory.greeting(s, gid)
	var plan := Requests.plan_for(s, gid)
	var request_lines := ""
	var offered := 0
	for rid: String in plan:
		if offered >= 2 and not Requests.is_story_key(rid) and Requests.def(rid).get("kind", "") != "wake":
			break
		var req := Requests.def(rid)
		if req.is_empty():
			continue
		request_lines += "\nRequest: %s" % req.get("ask", req.get("what", ""))
		offered += 1
	var text := "\"%s\"%s\nPrefers a %s room." % [greeting, request_lines, g["pref"]]
	var ready := s.ready_rooms()
	if ready.is_empty():
		await h._say(text + "\n(No room is ready. Clean and restock one first.)", g["name"])
		return
	var opts: Array = []
	for r: String in ready:
		var tr: String = ", ".join(s.room_traits(r))
		opts.append("Show to %s%s" % [r.replace("_", " ").capitalize(), (" (" + tr + ")") if tr != "" else ""])
	opts.append("Not yet")
	var i: int = await h.box.ask(g["name"], text, opts)
	if i < ready.size():
		s.assign_guest(ready[i], slot)
		var sid := String(s.arrival_slot(slot).get("stay", ""))
		if s.stays.has(sid):
			var stay: Dictionary = s.stays[sid]
			var sv := GuestStory.visit(s, gid) if GuestStory.story_stay(s, gid, int(stay.get("checkin_day", s.day))) else {}
			if not sv.is_empty() and sv.has("room"):
				var scene := String(sv.get("room_ready", "")) if GuestStory.stay_room_ok(s, stay, sv) else String(sv.get("room_not_ready", ""))
				if scene != "":
					await h._play(scene)

func check_out() -> void:
	var s := Game.state
	var sid := ""
	for cid: String in s.pending_checkouts():
		if not Requests.wake_pending(s, s.stays[cid]):
			sid = cid
			break
	if sid == "":
		return
	var g := Content.guest(s.stays[sid]["guest"])
	var net := s.stay_net(sid)
	var i: int = await h.box.ask(g["name"], "\"Thank you for the stay.\"\nBill settled: +%d coins." % net, ["Settle the bill", "Not yet"])
	if i == 0:
		var r := s.checkout(sid)
		if r.get("ok", false):
			Game.toast.emit(String(r.get("msg", "")))
			await h._play_owed_scenes()

func room_guest() -> void:
	var s := Game.state
	var st := s.stay_in_room(h.map_id)
	if st.is_empty():
		return
	var g := Content.guest(st["guest"])
	var deliverable := false
	var satchel_deliverable := false
	var open_entry := {}
	var ready_entry := {}
	var knock_entry := {}
	var missed_wake := {}
	for e: Dictionary in st.get("requests", []):
		var d := Requests.def(e["id"])
		if e.get("state", "") in ["open", "taken"] and d.get("kind", "") in ["fetch", "find"] \
				and not bool(d.get("look", false)) and d.get("item", "") == s.carrying:
			deliverable = true
		if e.get("state", "") in ["open", "taken"] and d.get("kind", "") in ["fetch", "find"] \
				and not bool(d.get("look", false)) and int(s.satchel.get(d.get("item", ""), 0)) > 0:
			satchel_deliverable = true
		if e.get("state", "") == "ready" and ready_entry.is_empty():
			ready_entry = e
		if e.get("state", "") == "open" and d.get("kind", "") == "wake" and knock_entry.is_empty():
			knock_entry = e
		if e.get("state", "") == "open" and open_entry.is_empty():
			open_entry = e
		if e.get("state", "") == "missed" and d.get("kind", "") == "wake" and missed_wake.is_empty():
			missed_wake = e
	if Rel.ids().has(st["guest"]) and not deliverable and not satchel_deliverable:
		if ready_entry.is_empty():
			await h.f5.candidate(st["guest"])
			return
	if deliverable:
		var r := s.deliver_item(h.map_id)
		var line := "\"Just what I wanted. Thank you.\"" if r["ok"] else "\"%s\"" % r["msg"]
		if r["ok"]:
			Game.toast.emit(String(r["msg"]))
			Requests.refresh(s)
		await h._say(line, g["name"])
	elif satchel_deliverable:
		var sr := Requests.deliver_from_satchel(s, st)
		if sr.get("ok", false):
			Requests.refresh(s)
			Game.toast.emit(String(sr["msg"]))
			await h._say("\"%s\"" % String(sr.get("thanks", "Thank you.")), g["name"])
		else:
			await h._say("\"%s\"" % String(sr.get("msg", "")), g["name"])
	elif not ready_entry.is_empty():
		var rr := Requests.tell_done(s, st, String(ready_entry["id"]))
		if rr.get("ok", false):
			Requests.refresh(s)
			await h._say("\"%s\"" % String(rr.get("thanks", "Thank you.")), g["name"])
	elif not knock_entry.is_empty() and s.minute >= Balance.DAY_START and s.minute < Balance.WAKE_END:
		var kr := Requests.knock(s, st, String(knock_entry["id"]))
		if kr.get("ok", false):
			Requests.refresh(s)
			Audio.sfx("knock")
			await h._say("\"%s\"" % String(kr.get("thanks", "I'm up.")), g["name"])
	elif not open_entry.is_empty():
		var d2 := Requests.def(open_entry["id"])
		if d2.get("kind", "") == "post":
			var pi: int = await h.box.ask(g["name"], "\"%s\"" % d2.get("ask", ""), ["Take the letter", "Not yet"])
			if pi == 0:
				var lr := Requests.take_letter(s, st, String(open_entry["id"]))
				Game.toast.emit(String(lr.get("msg", "")))
				h._refresh_state()
			return
		if d2.get("kind", "") == "recommend":
			var rid: String = open_entry["id"]
			while true:
				var opts: Array = []
				for o: Dictionary in d2.get("options", []):
					opts.append(String(o.get("text", "")))
				opts.append("Not now")
				var ri: int = await h.box.ask(g["name"], "\"%s\"" % d2.get("ask", ""), opts)
				if ri >= (d2.get("options", []) as Array).size():
					return
				var ar := Requests.recommend(s, st, rid, ri)
				await h._say("\"%s\"" % String(ar.get("reply", ar.get("msg", ""))), g["name"])
				if bool(ar.get("right", false)):
					Requests.refresh(s)
					Game.toast.emit(String(ar.get("msg", "")))
					h._refresh_state()
					return
				if not Requests.is_open(st, rid):
					h._refresh_state()
					return
			return
		var where_line := "\n\n" + Requests.where_for(s, st, d2)
		await h._say("\"%s\"%s" % [d2.get("ask", d2.get("what", "")), where_line], g["name"])
	elif not missed_wake.is_empty():
		await h._say("\"%s\"" % Requests.missed_wake_line(st), g["name"])
	elif Requests.has_done(st):
		await h._say("\"This room is perfect.\"", g["name"])
	else:
		await h._say("\"This room is perfect.\"", g["name"])
