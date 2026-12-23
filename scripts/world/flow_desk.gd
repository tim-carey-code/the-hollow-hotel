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
	if choice.begins_with("Run"):
		s.do_errand()
	elif choice.begins_with("Write"):
		await h._say(Rel.reschedule(s, missed_id)["msg"])
	elif choice.begins_with("Read the letter"):
		await h._play(Rel.read_letter(s, letter_id))
	elif choice == "Lost property":
		await lost_property_menu()
	elif choice.begins_with("Open"):
		await h._open_ledger()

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
	var item_name: String = Content.data()["items"][item]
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

func check_in(slot: int = 1) -> void:
	var s := Game.state
	var g := Content.guest(s.arrival_slot(slot)["guest"])
	var greeting: String = g.get("greeting", "")
	if g.get("greetings", []) is Array and not g["greetings"].is_empty():
		greeting = String(g["greetings"][0])
	var plan := Requests.plan_for(s, s.arrival_slot(slot)["guest"])
	var request_line := ""
	if not plan.is_empty():
		var req := Requests.def(plan[0])
		if not req.is_empty():
			request_line = "\nRequest: %s" % req.get("ask", req.get("what", ""))
	var text := "\"%s\"%s\nPrefers a %s room." % [greeting, request_line, g["pref"]]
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

func check_out() -> void:
	var s := Game.state
	var pend := s.pending_checkouts()
	if pend.is_empty():
		return
	var sid: String = pend[0]
	var g := Content.guest(s.stays[sid]["guest"])
	var net := s.stay_net(sid)
	var i: int = await h.box.ask(g["name"], "\"Thank you for the stay.\"\nBill settled: +%d coins." % net, ["Settle the bill", "Not yet"])
	if i == 0:
		s.checkout(sid)

func room_guest() -> void:
	var s := Game.state
	var st := s.stay_in_room(h.map_id)
	if st.is_empty():
		return
	var g := Content.guest(st["guest"])
	var deliverable := false
	var open_entry := {}
	for e: Dictionary in st.get("requests", []):
		if e.get("state", "") != "open":
			continue
		var d := Requests.def(e["id"])
		if d.get("kind", "") == "fetch" and d.get("item", "") == s.carrying:
			deliverable = true
			open_entry = e
			break
		if open_entry.is_empty():
			open_entry = e
	if Rel.ids().has(st["guest"]) and not deliverable:
		await h.f5.candidate(st["guest"])
		return
	if deliverable:
		var r := s.deliver_item(h.map_id)
		var line := "\"Just what I wanted. Thank you.\"" if r["ok"] else "\"%s\"" % r["msg"]
		await h._say(line, g["name"])
	elif not open_entry.is_empty():
		var d2 := Requests.def(open_entry["id"])
		await h._say("\"%s\"" % d2.get("ask", d2.get("what", "")), g["name"])
	elif Requests.has_done(st):
		await h._say("\"This room is perfect.\"", g["name"])
	else:
		await h._say("\"This room is perfect.\"", g["name"])
