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
