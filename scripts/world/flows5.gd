class_name Flows5
extends RefCounted
## Phase 5 interaction flows, split out of hotel.gd. `h` is the Hotel scene node.

var h: Node

func _init(hotel: Node) -> void:
	h = hotel

func s() -> GameState:
	return Game.state

var walking := false

## A short guided walk: the player is freed to move until they reach target_x (the haunting waits for them).
func walk_gate(target_x: float, msg: String) -> void:
	Game.toast.emit(msg)
	walking = true
	h.flow = false
	while absf(h.player.position.x - target_x) > 18.0 and is_instance_valid(h):
		await h.get_tree().process_frame
	h.flow = true
	walking = false

func play_if(id: String) -> void:
	if not Content.dialogue(id).is_empty():
		await h._play(id)

# ---------- doors, wings, festivals ----------

func wing_door(wing: String, target: String) -> void:
	var d := Wings.def(wing)
	if Wings.restored(s(), wing):
		h._go(target)
		return
	if not Wings.unlockable(s(), wing):
		await h._say(String(d.get("locked_msg", "It is sealed for now.")))
		return
	var i: int = await h.box.ask(String(d["name"]).capitalize(), "Coins: %d." % s().cash, ["Restore it (%d coins)" % int(d["cost"]), "Not yet"])
	if i == 0:
		var r := Wings.restore(s(), wing)
		Game.toast.emit(r["msg"])
		if r["ok"]:
			h._apply_tint()
			h._rebuild_props()
			await h._say("Dust sheets come off and the doors stand open. The house feels larger than it did a minute ago.")

func on_enter(map: String) -> void:
	## Called after the map is built: first-visit scenes and festival evenings.
	var st := s()
	var scenes := {"hall": "hall_intro", "ballroom": "ballroom_intro", "library": "lib_intro", "kitchen": "kit_intro", "courtyard": "court_intro",
		"west": "west_intro", "seafront": "seafront_intro", "room_109": "room109_intro"}
	if scenes.has(map) and not bool(st.flags.get("seen_" + map, false)):
		st.flags["seen_" + map] = true
		await play_if(scenes[map])
	if map == "hall" and st.phase == Balance.EVENING:
		await festival()

func festival() -> void:
	var st := s()
	var f := Calendar.festival(st.day)
	if f == "" or st.festivals_seen.has("%s_y%d" % [f, Calendar.year(st.day)]):
		return
	match f:
		"lantern":
			await play_if("fest_lantern_intro")
			var v := "fest_lantern_generic"
			if Porter.on_duty(st):
				v = "fest_lantern_ambrose"
			elif st.hauntings.get("piano", {}).get("stage", "") == "resolved":
				v = "fest_lantern_eleanor"
			await play_if(v)
			Actions.run(st, "festival:lantern")
		"long_night": await play_if("fest_long_night")
		"reopening": await play_if("fest_reopening")
		"summer_visitors": await play_if("fest_summer")
	Actions.run(st, "festival:" + f)

# ---------- ballroom ----------

func piano() -> void:
	var st := s()
	if Haunting.resume_point(st, "piano") == "choice":
		await h._play("piano_choice")   # left at "Step back into the hall.": the waltz is still waiting
		return
	if Haunting.resume_point(st, "piano") == "open":
		if Haunting.enter(st, "piano")["ok"] or Haunting.stage(st, "piano") == "active":
			Audio.sfx("piano_plays_itself")
			h._apply_audio()
			await h._play("piano_open")
			await h._play("piano_waltz")   # chains into piano_choice (reach_end runs inside)
			await bench_scene()
			return
	if not Wings.piano_ready(st):
		var opts: Array = []
		var parts: Array = []
		for p: String in Wings.def("ballroom")["parts"]:
			if not (Wings.st(st, "ballroom")["parts"] as Array).has(p):
				parts.append(p)
				var pd: Dictionary = Wings.def("ballroom")["parts"][p]
				opts.append("%s (%d coins, from the %s)" % [pd["name"], int(pd["cost"]), "antique shop" if pd["shop"] == "antique" else "repair shop"])
		opts.append("Leave it")
		var i: int = await h.box.ask("The broken piano", "Coins: %d. Strings and a tuned action would bring it back." % st.cash, opts)
		if i < parts.size():
			var r := Wings.buy_part(st, "ballroom", parts[i])
			Game.toast.emit(r["msg"])
			if r["ok"]:
				await play_if("lucien_strings" if parts[i] == "strings" else "rowan_ballroom")
				if Wings.piano_ready(st):
					await h._say("The last string takes the tension. The piano is whole. Tonight, perhaps, it will not be alone.")
		return
	if Rel.introduced(st, "adrian") and Rel.is_present(st, "adrian") and st.phase == Balance.EVENING and Rel.step_found(st, "adrian", "page1") \
			and Rel.step_found(st, "adrian", "page2") and not Rel.step_found(st, "adrian", "finale"):
		await play_if("adr_performance")
		if Rel.keepsake_available(st, "adrian"):
			await play_if("adr_perf_letter")
		return
	await h._say("The piano is tuned and waiting. It plays best after dark.")

func drawer() -> bool:
	var st := s()
	if Rel.introduced(st, "adrian") and Rel.step_found(st, "adrian", "page1") and not Rel.step_found(st, "adrian", "page2"):
		await play_if("adr_drawer")
		return true
	return false

func bench_scene() -> void:
	var st := s()
	if not Rel.step_found(st, "adrian", "page1") and Rel.introduced(st, "adrian"):
		await play_if("piano_bench")
	elif not Rel.introduced(st, "adrian"):
		await play_if("piano_alone")

func bench() -> void:
	var st := s()
	if Rel.introduced(st, "adrian") and not Rel.step_found(st, "adrian", "page1") and Rel.v(st, "adrian")["quest"] >= 1:
		await play_if("piano_bench")
	else:
		await h._say("An empty piano bench, its leather worn at one end.")

func host_evening() -> void:
	var st := s()
	if not Wings.evening_event_available(st):
		await h._say("Hosting needs an evening, a restored ballroom, and guests staying the night. Only once a day." if st.phase == Balance.EVENING else "The ballroom comes alive in the evening.")
		return
	var r := Wings.evening_event(st)
	if r["ok"]:
		await play_if("ballroom_event")
		Game.toast.emit(r["msg"])
		await h.fd.serve_requests("ballroom")

# ---------- generic candidate menu ----------

func candidate(id: String) -> void:
	var st := s()
	var d := Rel.def(id)
	var nm: String = d["name"]
	var p: String = d["prefix"]
	while true:
		var opts: Array = ["Talk"]
		var keys: Array = ["talk"]
		if st.carrying != "" and Content.giftable(st.carrying):
			opts.append("Give %s %s" % [Rel.first_name(id), Content.data()["items"].get(st.carrying, st.carrying)])
			keys.append("gift")
		var satchel_gift := Rel.satchel_gift_item(st, id)
		if satchel_gift != "":
			opts.append("Give %s %s" % [Rel.first_name(id), Content.data()["items"].get(satchel_gift, satchel_gift)])
			keys.append("gift_satchel")
		if Rel.keepsake_available(st, id):
			opts.append("Give %s what you found" % Rel.first_name(id))
			keys.append("keepsake")
		if Rel.quest_available(st, id):
			opts.append("Ask about what they're looking for")
			keys.append("quest")
		if Rel.quest_ready_to_finish(st, id):
			opts.append("Tell them what you found")
			keys.append("quest_end")
		if Rel.invitation_ready(st, id):
			opts.append("They seem to want a word")
			keys.append("invite")
		if Rel.date_available(st, id):
			opts.append("Suggest an evening together")
			keys.append("date")
		if Rel.season_date_available(st, id):
			opts.append("Suggest the season's outing")
			keys.append("season")
		if Rel.friend_ending_available(st, id):
			opts.append("Sit with them a while")
			keys.append("friend_end")
		if Rel.future_ready(st, id):
			opts.append("Talk about the future")
			keys.append("future")
		if Rel.proposal_available(st, id):
			opts.append("Ask the question you have been rehearsing")
			keys.append("proposal")
		if Rel.ceremony_available(st, id):
			opts.append("Hold the ceremony tonight")
			keys.append("ceremony")
		if Rel.spirit_choice_available(st, id):
			opts.append("Ask what she wants now")
			keys.append("spirit")
		if st.partner == id:
			opts.append("Talk about the two of you parting")
			keys.append("part")
		opts.append("Never mind")
		keys.append("")
		var i: int = await h.box.ask(nm, "%s (%s)" % [nm, Rel.stage_name(Rel.v(st, id))], opts)
		match keys[i]:
			"talk":
				var node := Rel.next_talk_node(st, id)
				var res := Rel.talk(st, id)
				if res["ok"]:
					await play_if(node)
				else:
					await h._say(res["msg"])
			"gift":
				var item := st.carrying
				var res2 := Rel.give_gift(st, id)
				if res2["ok"]:
					var gid := "%s_gift_%s" % [p, item]
					await h._play(gid if not Content.dialogue(gid).is_empty() else "%s_gift_other" % p)
				else:
					await h._say(res2["msg"])
			"gift_satchel":
				var res3 := Rel.give_gift(st, id, satchel_gift)
				if res3["ok"]:
					var gid2 := "%s_gift_%s" % [p, satchel_gift]
					await h._play(gid2 if not Content.dialogue(gid2).is_empty() else "%s_gift_other" % p)
				else:
					await h._say(res3["msg"])
			"keepsake": await play_if("adr_keepsake" if id == "adrian" else p + "_keepsake")
			"quest": await play_if(p + "_quest_start")
			"quest_end": await play_if(p + "_quest_end")
			"invite": await play_if(p + "_invite")
			"date":
				_to_shore(id)
				await play_if(p + "_date")
				return
			"season":
				_to_shore(id)
				await play_if(p + "_season")
				return
			"friend_end":
				await play_if(p + "_friend_end")
				return
			"future": await play_if(p + "_future")
			"proposal":
				_to_venue(id)
				await play_if(p + "_proposal")
				return
			"ceremony":
				_to_venue(id)
				await play_if("mor_ceremony_lighthouse" if id == "morgan" and st.flags.get("mor_venue_lighthouse", false) else p + "_ceremony")
				await ceremony_cameos(id)
				return
			"spirit":
				await play_if("iso_moveon_ask")
				return
			"part":
				await play_if(p + "_part")
				return
			_: return

## Morgan's evening and season outing happen on the Shore, by Ned's lighthouse (6c).
func _to_shore(id: String) -> void:
	if id == "morgan" and h.map_id != "seafront":
		s().flags["seen_seafront"] = true   # the date scene introduces the shore itself
		h._go("seafront")

func _to_venue(id: String) -> void:
	var venue: String = Rel.def(id).get("commit", {}).get("venue", "ballroom")
	if id == "morgan" and s().flags.get("mor_venue_lighthouse", false):
		venue = "seafront"
	if h.map_id != venue and Maps5.handles(venue):
		h._go(venue)

func ceremony_cameos(id: String) -> void:
	var st := s()
	if st.partner != id:
		return
	for other: String in Rel.ids():
		if other != id and Rel.introduced(st, other) and Rel.v(st, other)["ending"] == "friend":
			await play_if(Rel.prefix(other) + "_glad")   # "I saw it coming. I'm glad."
	await play_if("cer_ambrose_stay" if Porter.on_duty(st) else "cer_ambrose_leave")
	await play_if("cer_friend")
	await play_if("cer_pip")

# ---------- staff, kitchen, library ----------

func staff_talk(id: String, intro: String) -> void:
	var st := s()
	var d := Staff.def(id)
	if not bool(st.flags.get("met_" + id, false)):
		st.flags["met_" + id] = true
		await play_if(intro)
	var opts: Array = []
	if Staff.hired(st, id):
		opts.append("Let %s go" % d["name"])
	elif Staff.unlocked(st, id):
		opts.append("Hire %s (%d coins a day)" % [d["name"], int(d["wage"])])
	else:
		await h._say("%s will consider a post once the hotel has earned %d stars. It has %d." % [d["name"], int(d["stars"]), Wings.stars(st)], d["name"])
		return
	opts.append("Never mind")
	var i: int = await h.box.ask(d["name"], "Wages are paid at night. If the till is empty they take the day off. No debt, no quarrel.", opts)
	if i == 0:
		Game.toast.emit((Staff.dismiss(st, id) if Staff.hired(st, id) else Staff.hire(st, id))["msg"])

func register() -> void:
	var st := s()
	if not st.clues.has("clue_register"):
		await play_if("lib_register")
	else:
		await h._say("The storm-night register, open at the last page. The handwriting stops mid-line.")
	await morgan_step("library", "mor_inv_library")

func morgan_step(step: String, node: String) -> void:
	var st := s()
	if Rel.introduced(st, "morgan") and Rel.v(st, "morgan")["quest"] >= 1 and not Rel.step_found(st, "morgan", step):
		await play_if(node)
		Rel.record_step(st, "morgan", step)
		await play_if("mor_print_" + step)

func portrait() -> void:
	await play_if("lib_portrait")

func dumbwaiter() -> void:
	var st := s()
	if Haunting.resume_point(st, "dumbwaiter") == "choice":
		await h._play("dumb_choice")   # left at "Not yet.": the tray is still in the hatch
		return
	if Haunting.resume_point(st, "dumbwaiter") == "open":
		Haunting.enter(st, "dumbwaiter")
		await h._scene("dumb_open")
		await walk_gate(540.0, "The sound is leading along the wall. Follow it.")
		await h._play("dumb_walk")
		Haunting.reach_end(st, "dumbwaiter")
		await h._play("dumb_choice")
		return
	await play_if("kit_dumbwaiter")
	await morgan_step("kitchen", "mor_inv_kitchen")

func stove() -> void:
	var st := s()
	var items: Array[String] = []
	if Requests.wants_fetch(st, "pastry") or st.carrying == "pastry":
		items.append("pastry")
	if Requests.wants_fetch(st, "packed_lunch") or st.carrying == "packed_lunch":
		items.append("packed_lunch")
	if items.is_empty():
		await h._say("The stove is still warm. Pastry and a packed lunch sit on the board.")
		return
	await h.fd.item_menu(items, "Kitchen stove", "Warm from the oven. There is a pastry and a wrapped lunch on the board.")

func dining() -> void:
	await play_if("dinner_intro")

func tripod() -> void:
	var st := s()
	await morgan_step("seafront", "mor_inv_seafront")
	if Rel.introduced(st, "morgan") and Rel.steps_found(st, "morgan") >= 3 and not Rel.step_found(st, "morgan", "exhibit"):
		await play_if("mor_exhibit")

# ---------- courtyard and west wing ----------

func well() -> void:
	var st := s()
	if Haunting.resume_point(st, "well") == "choice":
		await h._play("well_choice")
		return
	if Haunting.resume_point(st, "well") == "open":
		Haunting.enter(st, "well")
		await h._scene("well_open")
		await walk_gate(150.0, "The murmuring drifts across the stones. Follow it.")
		await h._play("well_walk")   # chains through to the choice
		return
	await play_if("iso_well" if Rel.introduced(st, "isolde") and not Rel.step_found(st, "isolde", "well") and Rel.v(st, "isolde")["quest"] >= 1 else "")
	if not Rel.introduced(st, "isolde") or Rel.step_found(st, "isolde", "well"):
		await h._say("The old well. Something at the bottom keeps your reflection a moment longer than it should.")

func pip(n: int) -> void:
	var st := s()
	var seen: int = int(st.flags.get("pip_seen", 0))
	var id := "pip_%d" % clampi(seen + 1, 1, 5)
	if seen < 5 and st.flags.get("pip_day", 0) != st.day:
		st.flags["pip_seen"] = seen + 1
		st.flags["pip_day"] = st.day
	await play_if(id)

func landing() -> void:
	var st := s()
	if Haunting.resume_point(st, "landing") == "choice":
		await h._play("landing_choice")
		return
	if Haunting.resume_point(st, "landing") == "open":
		Haunting.enter(st, "landing")
		await h._scene("landing_open")
		await walk_gate(330.0, "The landing is pulling you down the corridor. Follow the light.")
		await h._play("landing_walk")   # chains through to the choice
		return
	await h._say("Plaster. For a moment you thought you saw a stair.")

func west_room(rid: String) -> void:
	var st := s()
	var cond := st.room_condition(rid)
	if rid == "room_109":
		h._go(rid)   # the architect's room can be visited while sealed; it only becomes rentable later
		return
	if cond == "locked":
		if rid == "room_111" and Wings.restored(st, "west_wing"):
			var i: int = await h.box.ask("Room 111", "Rowan can restore it once the wing is sound.", ["Ask Rowan to repair it (%d coins)" % st.repair_cost(rid), "Not yet"])
			if i == 0:
				Game.toast.emit(st.repair_room(rid)["msg"])
			return
		await h._say("The door is sealed. Someone has not finished with this room." if rid == "room_109" else "Locked.")
		return
	h._go(rid)

func drafting() -> void:
	var st := s()
	if Rel.introduced(st, "isolde") and not Rel.step_found(st, "isolde", "ring") and Rel.v(st, "isolde")["quest"] >= 1:
		await play_if("iso_ring")
	else:
		await h._say("A drafting table, the plans on it fading as you read them.")

func winch() -> void:
	var st := s()
	if Rel.introduced(st, "isolde") and not Rel.step_found(st, "isolde", "winch") and Rel.v(st, "isolde")["quest"] >= 1:
		await play_if("iso_winch")
	else:
		await h._say("The chandelier winch. The rope has been replaced more than once.")

# ---------- seafront and the basement ----------

func stair_door() -> void:
	var st := s()
	if Endgame.opened(st):
		h._go("undercroft")
		await _first_descent()
		return
	if not st.relics.has("silver_key"):
		await h._say("A sealed door. Cold air seeps from underneath.")
		return
	if not Endgame.ready(st):
		await play_if("base_gate_hint")
		var miss := Endgame.missing_clues(st)
		await h._say("The lock turns, then stops. It wants the whole story first (%d threads still loose)." % miss.size())
		return
	var r := Endgame.open(st)
	Game.toast.emit(r["msg"])
	if r["ok"]:
		h._go("undercroft")
		await _first_descent()

func _first_descent() -> void:
	var st := s()
	if bool(st.flags.get("base_seen", false)):
		return
	st.flags["base_seen"] = true
	await play_if("base_door")
	await play_if("base_door_ambrose" if Porter.on_duty(st) else "base_door_lampkey")
	await play_if("base_stair")
	await play_if("base_uncanny")

func lamp(n: int) -> void:
	var st := s()
	if Endgame.lamps_lit(st) != n - 1:
		return
	var r := Endgame.relight(st)
	if not r["ok"]:
		return
	Audio.sfx("lamp_light", 0.0, false, n - 1)   # each lamp holds its own rising note
	if n in [4, 6, 11]:
		Audio.sfx("voice_tones", 0.0, true, 0 if n == 4 else (1 if n == 6 else 2))
	h._apply_audio()
	await play_if("base_ring_%d" % n)
	if n == 4:
		await play_if("base_echo_eleanor")
	if n == 6:
		await play_if("base_echo_honora")
	h._rebuild_props()
	if n == 11:
		Audio.sfx("bell_behind")
		await play_if("base_echo_player")
		await play_if("base_isolde_eleventh" if not Rel.v(st, "isolde")["quest_done"] and Rel.introduced(st, "isolde") else "base_isolde_beside")

func hollow() -> void:
	await h._play("base_hollow")
	h._rebuild_props()
	if Game.state.endgame.get("stage", "") == "done":
		await epilogue()
		h._apply_audio()

func epilogue() -> void:
	var st := s()
	var leg: String = st.endgame.get("legacy", "")
	if leg == "": return
	await play_if("legacy_" + leg)
	await play_if("epi_ambrose_stay" if Porter.on_duty(st) else "epi_ambrose_leave")
	if Rel.introduced(st, "adrian") and Rel.v(st, "adrian")["quest_done"]:
		await play_if("epi_adrian")
	if Rel.introduced(st, "morgan") and Rel.step_found(st, "morgan", "exhibit"):
		var ex := "epi_morgan_public" if st.flags.get("exhibit_public", false) else ("epi_morgan_private" if st.flags.get("exhibit_private", false) else "epi_morgan_keep")
		await play_if(ex)
	if Rel.introduced(st, "isolde") and Rel.v(st, "isolde").get("spirit", "") != "":
		await play_if("epi_isolde_stay" if Rel.v(st, "isolde")["spirit"] == "stay" else "epi_isolde_moved")
	if st.partner != "":
		await play_if("epi_partner")
	Audio.sfx("reception_bell")
	await play_if("epi_generic")
	h._go("lobby")
