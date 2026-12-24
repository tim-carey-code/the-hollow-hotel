class_name Flows6
extends RefCounted
## Phase 6c interaction flows: the Harbour, the Shore, Nell, luggage and the satchel. `h` is the Hotel scene node.

var h: Node

func _init(hotel: Node) -> void:
	h = hotel

func s() -> GameState:
	return Game.state

func _toast(r: Dictionary) -> void:
	if String(r.get("msg", "")) != "":
		Game.toast.emit(r["msg"])

## Called after any map is built (luggage delivery, first visits).
func on_enter(map: String) -> void:
	var st := s()
	if st.carrying == "luggage" and map.begins_with("room_"):
		var slot := Ferry.carrying_slot(st)
		if slot != 0 and Ferry.luggage_room(st, slot) == map:
			var r := Ferry.deliver_luggage(st, map)
			if r["ok"]:
				h._refresh_state()
				await h._say(String(r["msg"]))
	if map in ["harbour", "seafront"] and st.phase != Balance.NIGHT:
		Audio.gull_cue(map)
	if map == "harbour" and not bool(st.flags.get("seen_harbour", false)):
		st.flags["seen_harbour"] = true
		await h._say("The harbour: a stone quay, a board of sailings, a fish stall and a trolley for the luggage. Gulls argue on every bollard. Beyond the breakwater the sound runs grey to the mainland.")

# ---------- harbour ----------

func board() -> void:
	var lines := Ferry.board_lines(s())
	var word := Word.board_line(s())
	if word != "":
		lines.append(word)
	await h._say("\n".join(lines), "Sailings")

func ferry() -> void:
	var st := s()
	if st.minute >= Balance.BOAT_TIME:
		await h._say("The ferry lies against the quay, smoke idling from its stack. It goes back to the mainland at 09:00.")
	else:
		await h._say("The ferry waits for the 09:00 sailing. A deckhand is coiling rope and pretending not to be cold.")

func mailbag() -> void:
	var st := s()
	if st.carrying == "letter":
		var pr := Requests.post_letter(st)
		if pr["ok"]:
			Game.toast.emit(String(pr["msg"]))
			Audio.sfx("page_turn")
			h._refresh_state()
		await h._say(String(pr["msg"]))
		return
	var paper_here := Requests.wants_fetch(st, "newspaper") and st.minute >= Balance.BOAT_TIME and Ferry.boat_in(st)
	if paper_here and st.carrying == "":
		var i: int = await h.box.ask("Mailbag", "The mailbag came over on the 13:00 boat. A newspaper lies tied to the bundle.", ["Take a newspaper", "Leave it"])
		if i == 0:
			await h.fd.item_source("newspaper", "The harbour mailbag. The morning newspaper has come over on the boat.")
		return
	if Ferry.boat_in(st) and st.minute >= Balance.BOAT_TIME:
		await h._say("The mailbag came over on the boat. The harbour boy will carry it up the hill with the post for the hotel.")
	else:
		await h._say("An empty mailbag on a hook, waiting for the 13:00 boat.")

func trolley() -> void:
	var st := s()
	if st.carrying == "luggage":
		var r := Ferry.return_luggage(st)
		_toast(r)
		h._refresh_state()
		return
	var waiting := Ferry.waiting_on_quay(st)
	if waiting.is_empty():
		await h._say("An empty luggage trolley. The harbour boy takes anything left on it up the hill at 21:00.")
		return
	var opts: Array[String] = []
	for slot: int in waiting:
		var gid := String(st.arrival_slot(slot)["guest"])
		opts.append("Carry %s's suitcase up" % String(Content.guest(gid).get("name", "a guest")))
	opts.append("Leave it for the harbour boy")
	var i: int = await h.box.ask("Luggage trolley", "Guests' luggage, labelled for the Hollow Hotel.", opts)
	if i < waiting.size():
		var r := Ferry.take_luggage(st, waiting[i])
		if r["ok"]:
			h._refresh_state()
			await h._say(String(r["msg"]))
		else:
			_toast(r)

func nell() -> void:
	var st := s()
	if not Shore.nell_open(st):
		await h._say("Nell's stall is shut. She sells from 07:00 to 15:00.")
		return
	var gossip := Shore.nell_gossip(st)
	if gossip != "":
		await h._say(gossip, "Nell Gannet")
	await _stall_shop("Nell Gannet")

func _stall_shop(speaker: String) -> void:
	while true:
		var opts: Array[String] = ["Buy a fish (%d coins)" % Balance.FISH_PRICE]
		var items: Array[String] = []
		var st := s()
		for item: String in st.satchel:
			if int(st.satchel[item]) > 0:
				opts.append("Sell %s (%d coins, you have %d)" % [_sentence(Shore.find_name(item)), Shore.find_value(item), int(st.satchel[item])])
				items.append(item)
		opts.append("That's all")
		var i: int = await h.box.ask(speaker, "Coins: %d." % st.cash, opts)
		if i == 0:
			var r := Shore.buy_fish(st)
			_toast(r)
			h._refresh_state()
			if r["ok"]:
				return
		elif i <= items.size():
			var r2 := Shore.sell_find(st, items[i - 1])
			_toast(r2)
			h._refresh_state()
		else:
			return

## Theo keeps the stall with Nell by day and takes over the till from 15:00 to 18:00.
func theo() -> void:
	var st := s()
	if not GuestStory.afterwards_open(st, "theo_lark"):
		await h._say("Theo is not at the stall just now.")
		return
	var line := GuestStory.afterwards_talk(st, "theo_lark")
	if line != "":
		await h._play(line)
	if GuestStory.afterwards_selling(st, "theo_lark"):
		await _stall_shop("Theo Lark")

func stall() -> void:
	var trader := Shore.stall_trader(s())
	if trader == "nell":
		await nell()
	elif trader == "theo":
		await theo()
	else:
		await h._say("Nell's stall, shuttered. A slate says: FISH 7 TILL 3. FINDS BOUGHT. NO GULLS.")

# ---------- shore ----------

func take_find(spot: String) -> void:
	var r := Shore.take_find(s(), spot)
	_toast(r)
	h._refresh_state()

func bottle() -> void:
	var r := Shore.read_bottle(s())
	if r["ok"]:
		await h._say("You work the cork out. A rolled note, damp at one edge:\n\n" + String(r["text"]))
		h._refresh_state()

func bench() -> void:
	await h._say("A weathered bench facing the point. The plaque reads: 'Edwin Reed, keeper. He counted our lights.'")

func lighthouse() -> void:
	await h._say("The lighthouse door is rusted shut. Someone has tied a fresh ribbon to the handle anyway.")

func cave() -> void:
	Audio.sfx("cave_breath")
	await h._say("At low water a mouth opens in the cliff below the point. A pale light moves inside it, the colour of the hotel's lamps. The sea will be back soon; this is not a night to go in.")

func satchel() -> void:
	var lines := Shore.satchel_lines(s())
	await h._say("Your satchel is empty." if lines.is_empty() else "In your satchel:\n" + "\n".join(lines), "Satchel")

static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
