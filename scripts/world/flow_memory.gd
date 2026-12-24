class_name FlowMemory
extends RefCounted
## Eleanor’s room and the memory it opens. Rules remain in GameState.

const LETTER := "Dear Thomas, the storm has stopped the boats, and they say the hotel will close with it. I will play the ballroom piano tonight whatever happens. If you come, ask for me at the desk. Yours, Eleanor."

var h: Node

func _init(hotel: Node) -> void:
	h = hotel

func door_103() -> void:
	var s := Game.state
	if s.room_condition("room_103") == "locked":
		var i: int = await h.box.ask("Room 103", "The door is warped and the lock has rusted solid. The room needs real repairs.", ["Repair it (%d coins)" % Balance.ROOM_103_REPAIR, "Not yet"])
		if i == 0:
			s.repair_room("room_103")
		return
	if s.can_enter_memory() and int(s.flags.get("door_beat_day", 0)) != s.day:
		s.flags["door_beat_day"] = s.day
		Audio.sfx("door_opens_itself")
		h._shake(1.5, 0.4)
		await h._scene("haunt_door")
	h._go("room_103")

func wallpaper() -> void:
	var s := Game.state
	if s.inspect_clue("clue_photo")["first"]:
		await h._say("A strip of wallpaper has peeled away. Behind it, wedged in the plaster, is a photograph: a woman at a piano in a grand ballroom. On the back, in faded ink: Eleanor, Room 103.")
		Game.toast.emit("Photograph found. Bring it to Room 103 once it is repaired.")
	else:
		await h._say("Peeling wallpaper, and the empty hollow where the photograph used to be.")

func bedside() -> void:
	var s := Game.state
	if h.map_id == "room_103" and await h.f5.drawer():
		return
	if h.map_id == "room_103" and bool(s.flags.get("photo_taken", false)) and not bool(s.flags.get("photo_placed", false)):
		var i: int = await h.box.ask("Bedside table", "Set Eleanor's photograph here?", ["Place the photograph", "Not yet"])
		if i == 0:
			s.place_photo()
	elif h.map_id == "room_103" and bool(s.flags.get("photo_placed", false)):
		await h._say("Eleanor at the piano. The photograph seems warmer than the room around it.")
	else:
		await h._say("A bedside table with a faint ring where a glass once stood.")

func mirror() -> void:
	var s := Game.state
	if s.can_enter_memory():
		Audio.scene_start()          # half a second of quiet on both sides of the scare
		Audio.silence_ambience()
		await h.get_tree().create_timer(0.5).timeout
		Audio.sfx("mirror_sting")
		Audio.cue("ghost_appear", 1.5)
		h._flash()
		h._shake(3.0, 0.5)
		var refl := CharacterSprite.new()       # Eleanor's reflection in the mirror; y-sort puts her behind the player
		refl.setup("char_eleanor")
		refl.position = Vector2(485, 98)
		refl.scale = Vector2(0.75, 0.75)
		h.actors.add_child(refl)
		h._gen.append(refl)   # a rebuild (e.g. the choice that opens memory_103) clears her with the other props
		await h._play("haunt_mirror")
		await h.get_tree().create_timer(0.5).timeout
		if is_instance_valid(refl):
			Audio.sfx("ghost_dissolve")
			refl.dissolve_out()
		Audio.scene_end()
		h._apply_audio()
	else:
		await h._say("Your own reflection, tired but pleased. Nothing else.")

func eleanor() -> void:
	var s := Game.state
	if not s.clues.has("clue_letter"):
		if not bool(s.flags.get("eleanor_met", false)):
			s.flags["eleanor_met"] = true
			await h._play("eleanor_1")
		else:
			await h._play("eleanor_need_letter")
		return
	await h._play("eleanor_decide")
	if s.memory_stage == "resolved":
		Audio.sfx("ghost_dissolve")
		await h._play("eleanor_gone")
		h._go("room_103")

func letter() -> void:
	Game.state.inspect_clue("clue_letter")
	await h._say(LETTER, "The letter")

func photo() -> void:
	await h._say("The same photograph, only new. Eleanor is laughing at someone out of frame.")

func retreat() -> void:
	Game.state.leave_memory()
	h._go("room_103")

# ---------- Phase 6e: the three mysteries ----------

var _seq: Array[String] = []

func _known(id: String) -> bool:
	var st := Haunting.stage(Game.state, id)
	return st == "resolved" or Haunting.unlocked(Game.state, id)

func _enter_memory(id: String, map: String) -> bool:
	var s := Game.state
	if Haunting.resume_point(s, id) == "":
		return false
	var r := Haunting.enter(s, id)
	if not r["ok"]:
		return false
	_seq.clear()
	Audio.sfx("memory_enter")
	h._go(map)
	return true

func _first_clue(id: String, clue: String, text: String, speaker := "") -> bool:
	var s := Game.state
	if not Haunting.unlocked(s, id) and Haunting.stage(s, id) != "resolved":
		return false
	var r := Haunting.record_memory_clue(s, id, clue)
	if bool(r.get("ok", false)) and bool(r.get("first", false)):
		h._refresh_state()
		await h._say(text, speaker)
		return true
	return false

func retreat_memory(map: String) -> void:
	var target: String = {"memory_lighthouse": "lighthouse", "memory_107": "room_107", "memory_111": "room_111"}.get(map, "lobby")
	h._go(target)

# ---------- keeper ----------

func door_west(rid: String) -> void:
	var s := Game.state
	var id := "dog" if rid == "room_107" else ("conjuror" if rid == "room_111" else "")
	if id != "" and Haunting.resume_point(s, id) != "":
		var map := "memory_107" if id == "dog" else "memory_111"
		if _enter_memory(id, map):
			return
	await h.f5.west_room(rid)

func keeper_bench() -> void:
	if not Haunting.unlocked(Game.state, "keeper"):
		await h._say("A weathered bench facing the point. The plaque reads: 'Edwin Reed, keeper. He counted our lights.'")
		return
	if await _first_clue("keeper", "keeper_plaque", "The brass plaque reads: 'Edwin Reed, keeper. He counted our lights.' Below it, scratched by a patient hand: one for every window still in my care."):
		return
	await h._say("A weathered bench facing the point. The plaque reads: 'Edwin Reed, keeper. He counted our lights.'")

func keeper_nell() -> bool:
	if not Haunting.unlocked(Game.state, "keeper"):
		return false
	return await _first_clue("keeper", "keeper_nell", "Nell leans on her stall. 'Old Ned? Kept the light forty years. When the hotel went dark he still walked the shore every low tide, counting the windows. Said a light went out for every room nobody kept.'")

func keeper_page(idx: int) -> void:
	var s := Game.state
	var clue := "keeper_log_%d" % idx
	if not Haunting.unlocked(s, "keeper"):
		return
	var r := Haunting.record_memory_clue(s, "keeper", clue)
	if not r["ok"]:
		await h._say("A bottle, long empty. Whatever page was inside has been taken.")
		return
	if bool(r.get("first", false)):
		h._refresh_state()
		Audio.sfx("pickup")
		var text := "A water-stained page from the keeper's log: 'I count every window still in my care. When a room is opened, a lamp is lit. When a wing wakes, another row answers. The number changes; the light does not.'"
		if idx == 2:
			text = "Page two of the keeper's log: 'Tonight I counted them again. Not the rooms I was given, but the rooms that are kept. The whole hotel, every window that still has someone to answer it.'"
		await h._say(text, "Keeper's log")
	else:
		await h._say("A page already noted in your book. The keeper's tally is taking shape.")

func lighthouse_door() -> void:
	var s := Game.state
	if not _known("keeper"):
		await h._say("The lighthouse door is rusted shut. Someone has tied a fresh ribbon to the handle anyway.")
		return
	if s.is_night() and Haunting.resume_point(s, "keeper") != "":
		if _enter_memory("keeper", "memory_lighthouse"):
			return
	h._go("lighthouse")

func lamp_desk() -> void:
	var s := Game.state
	if bool(s.flags.get("memory_object_keeper", false)):
		await h._say("The keeper's log lies open on the desk, the lamp-room tally waiting to be proved.")
		return
	var r := Haunting.place_memory_object(s, "keeper", "lamp_desk")
	if r["ok"]:
		h._refresh_state()
		Audio.sfx("pickup")
		await h._say("You lay the keeper's log on the desk. Its pages turn once, though the room is still. The log belongs here now.")
		return
	await h._say("A bare log desk, ringed with old oil. The keeper's log belongs here, and the lamp still wants its mechanism and lens.")

func keeper_ned() -> void:
	var s := Game.state
	if Haunting.stage(s, "keeper") == "active":
		Haunting.reach_end(s, "keeper")
		h._refresh_state()
	while Haunting.stage(s, "keeper") == "walked" and s.is_night():
		var count := Haunting.keeper_windows(s).size()
		var vals: Array[int] = []
		var opts: Array[String] = []
		for v: int in [maxi(1, count - 1), count, count + 1]:
			if not vals.has(v):
				vals.append(v)
				opts.append("Count %d lit windows" % v)
		opts.append("Step back to the gallery")
		var i: int = await h.box.ask("Ned Reed", "The keeper does not turn from the glass. 'Tell me how many lights are in my care. Count every window that still has someone to answer it.'", opts)
		if i >= vals.size():
			return
		var r := Haunting.answer_keeper(s, vals[i])
		h._refresh_state()
		if r["ok"]:
			Audio.sfx("memory_exit")
			await h._say(String(r["msg"]), "Ned Reed")
			h._go("lighthouse")
			return
		await h._say(String(r["msg"]), "Ned Reed")

# ---------- dog ----------

func dog_hook() -> void:
	if await _first_clue("dog", "dog_lead", "A worn leather lead on a brass hook. The name on the tag has been scratched away, but the leather remembers the shape of a spaniel."):
		return
	await h._say("An empty hook, and a faint smell of wet dog.")

func dog_book() -> void:
	if await _first_clue("dog", "dog_book", "A book with a cracked spine: 'The Storm Spaniel'. On the flyleaf, in pencil: 'For Beatrice, who waited by the west door.'"):
		return

func dog_foot() -> void:
	var s := Game.state
	if bool(s.flags.get("memory_object_dog", false)):
		await h._say("The foot of the bed is smooth, as though someone has lain here every night for years.")
		return
	var r := Haunting.place_memory_object(s, "dog", "bed_foot")
	if r["ok"]:
		h._refresh_state()
		Audio.sfx("pickup")
		await h._say("You lay the spaniel's old lead across the foot of the bed. The room settles, as if a dog has finally lain down.")
	else:
		await h._say("The foot of the bed waits for something that belonged to Bramble.")

func bramble() -> void:
	var s := Game.state
	if Haunting.stage(s, "dog") == "active":
		Haunting.reach_end(s, "dog")
		h._refresh_state()
	if Haunting.stage(s, "dog") != "walked":
		await h._say("Bramble's spirit has already gone quiet.")
		return
	while Haunting.stage(s, "dog") == "walked":
		var i: int = await h.box.ask("Bramble", "The spaniel's ghost stands at the door, tail low. He looks back at you, then at the lead in your hand.", ["Call him to you", "Tell him to sit", "Show him the lead", "Step back"])
		if i == 3:
			return
		var pick: String = ["call", "sit", "lead"][i]
		var r := Haunting.choose(s, "dog", pick)
		h._refresh_state()
		if r["ok"]:
			Audio.sfx("memory_exit")
			await h._say(String(r["msg"]), "Bramble")
			h._go("room_107")
			return
		await h._say(String(r["msg"]), "Bramble")

func memory_quay() -> void:
	await h._say("Through the window, the quay is just as it was: the tide full, the hotel lights doubled in the wet stone. Bramble is waiting by the door for someone who is late.")

# ---------- conjuror ----------

func conjuror_ledger() -> bool:
	return await _first_clue("conjuror", "trick_ledger", "Wedged in the guest ledger: a handbill for 'Lazenby the Unseen'. The margin note is in your hand from no memory of writing it: 'The order is the trick.'")

func conjuror_teacup() -> bool:
	return await _first_clue("conjuror", "trick_teacup", "A teacup left on the library table, its handle turned the wrong way. A saucer holds three rings of cairn-stone: one dry, one wet, one damp. 'Silk first,' says a note beneath it.")

func conjuror_piano() -> bool:
	return await _first_clue("conjuror", "trick_piano", "Under the piano lid, a playing card is wedged between two strings: the Queen of Cups. On its back, in a conjuror's careful hand: 'The lantern follows the silk. The cage is last.'")

func conjuror_poster() -> void:
	var s := Game.state
	if not _known("conjuror"):
		await h._say("A yellowed playbill for 'Lazenby the Unseen', the ink gone brown at the edges.")
		return
	if await _first_clue("conjuror", "trick_poster", "A yellowed playbill: 'Lazenby the Unseen'. Across the bill, someone has written the running order of the act: silk, lantern, dove-cage. Underneath, smaller: 'The last trick is always the empty one.'"):
		return
	await h._say("A yellowed playbill for 'Lazenby the Unseen'. The running order is already copied into your book.")

func conjuror_trunk() -> void:
	var s := Game.state
	if not Haunting.unlocked(s, "conjuror"):
		await h._say("A battered stage trunk, its lock old and stiff.")
		return
	var r := Haunting.open_conjuror_trunk(s)
	if r["ok"]:
		h._refresh_state()
		Audio.sfx("knock")
		await h._say("The trunk opens with a theatrical click. Inside, wrapped in faded silk, is a conjuror's stage deck: three cards and an empty slot for a fourth.")
	elif bool(s.flags.get("conjuror_trunk", false)):
		await h._say("The open trunk. Inside, the conjuror's deck waits for the dressing table.")
	else:
		await h._say("A three-part lock on the trunk, shaped like a card, a teacup and a piano key. You need to find what Lazenby left around the hotel before it will open.")

func conjuror_dressing_table() -> void:
	var s := Game.state
	if not Haunting.unlocked(s, "conjuror") and Haunting.stage(s, "conjuror") != "resolved":
		await h._say("A dressing table, its mirror clouded with age.")
		return
	if bool(s.flags.get("memory_object_conjuror", false)):
		await h._say("The conjuror's deck sits on the dressing table, three cards face down, waiting for a hand.")
		return
	var r := Haunting.place_memory_object(s, "conjuror", "dressing_table")
	if r["ok"]:
		h._refresh_state()
		Audio.sfx("pickup")
		await h._say("You set the conjuror's deck on the dressing table. The cards edge themselves into a neat fan, though no hand touches them.")
	else:
		await h._say("The dressing table waits for Lazenby's deck and the full order of his trick.")

func conjuror_piece(piece: String) -> void:
	var s := Game.state
	if Haunting.stage(s, "conjuror") == "resolved":
		await h._say("The stage props are only props now. The trick is over.")
		return
	if Haunting.stage(s, "conjuror") == "active":
		Haunting.reach_end(s, "conjuror")
		h._refresh_state()
	if Haunting.stage(s, "conjuror") != "walked":
		await h._say("The silk, lantern and dove-cage wait in their places, untouched.")
		return
	_seq.append(piece)
	Audio.sfx("click")
	var label: String = {"silk": "silk", "lantern": "lantern", "dove_cage": "dove-cage"}.get(piece, piece)
	await h._say("You set the %s in its place. The room holds its breath." % label)
	if _seq.size() < 3:
		return
	var attempt := _seq.duplicate()
	_seq.clear()
	var r := Haunting.answer_conjuror(s, attempt)
	h._refresh_state()
	if r["ok"]:
		Audio.sfx("memory_exit")
		await h._say(String(r["msg"]), "Lazenby")
		h._go("room_111")
	else:
		await h._say(String(r["msg"]), "Lazenby")

func conjuror_lazenby() -> void:
	var s := Game.state
	if Haunting.stage(s, "conjuror") == "active":
		Haunting.reach_end(s, "conjuror")
		h._refresh_state()
	if Haunting.stage(s, "conjuror") == "resolved":
		await h._say("The conjuror takes his bow. The applause is only rain now.", "Lazenby")
		return
	await h._say("Lazenby stands at the dressing table, three objects laid out before him. 'The order is the trick,' he says. 'Silk first. Then the lantern. The cage is last.'", "Lazenby")

func memory_stage_piece(piece: String) -> void:
	await conjuror_piece(piece)
