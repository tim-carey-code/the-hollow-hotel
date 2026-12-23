class_name SoundRules
extends RefCounted
## Scene-free placement rules for docs/AUDIO_PLAN.md section 3: which music bed each map wants,
## when the night unease layer is allowed, and which background beds the weather adds.

const HOTEL_MAPS: Array[String] = ["lobby", "room_101", "room_103", "room_105", "room_107", "room_109", "room_111",
	"owner", "hall", "ballroom", "library", "kitchen", "west", "corridor"]
const NO_SCORE: Array[String] = ["corridor", "undercroft", "lighthouse"]
const SAFE_NIGHT: Array[String] = ["lobby", "owner"]
const QUIET_ROOMS: Array[String] = ["room_101", "room_103", "room_105", "room_107", "room_109", "room_111"]
const OUTDOOR: Array[String] = ["town", "courtyard", "harbour", "seafront", "lighthouse"]
## The map each pending haunting is strongest in.
const HAUNT_MAP := {"eleanor": "room_103", "porter": "corridor", "piano": "ballroom", "dumbwaiter": "kitchen",
	"well": "courtyard", "landing": "west"}

static func in_memory(map_id: String) -> bool:
	return map_id.begins_with("memory_")

## "" means none (outdoors, shops, corridor, undercroft, lighthouse).
static func music_cue(map_id: String, s: GameState, waltz_playing: bool) -> String:
	if in_memory(map_id):
		return "memory"
	if map_id == "ballroom" and waltz_playing:
		return "waltz"
	if map_id in NO_SCORE or not map_id in HOTEL_MAPS:
		return ""
	return "night_base" if s.phase == Balance.NIGHT else "hotel_day"

## night_unease is allowed only while tonight still has a pending haunting, and never in the two
## safe rooms. Once "Let It Rest" is chosen it never returns.
static func unease_on(map_id: String, s: GameState) -> bool:
	if s.phase != Balance.NIGHT:
		return false
	if map_id in SAFE_NIGHT:
		return false
	if not map_id in HOTEL_MAPS or map_id in NO_SCORE or in_memory(map_id):
		return false
	if String(s.endgame.get("legacy", "")) == "rest":
		return false
	return not Haunting.pending_tonight(s).is_empty()

## Stronger in the map where a pending haunting waits than elsewhere in the hotel.
static func unease_near(map_id: String, s: GameState) -> bool:
	if not unease_on(map_id, s):
		return false
	for id: String in Haunting.pending_tonight(s):
		if String(HAUNT_MAP.get(id, "")) == map_id:
			return true
	return false

## Background beds for a map right now: the map's own beds plus the season's weather.
static func map_beds(map_id: String, s: GameState, catalog: Dictionary) -> Dictionary:
	var out: Dictionary = catalog.get("maps", {}).get(map_id, {}).duplicate()
	var kind := "outdoor" if map_id in OUTDOOR else "indoor"
	var season := Calendar.season(s.day)
	var rule := "long_night" if Calendar.festival(s.day) == "long_night" else season
	var weather: Dictionary = catalog.get("weather", {}).get(rule, {})
	var weather_reaches := not in_memory(map_id) and not map_id in ["undercroft", "corridor"]
	for bed: String in (weather.get(kind, {}) if weather_reaches else {}):
		out[bed] = float(weather[kind][bed])
	if season != "autumn" or rule == "long_night":
		for bed: String in out.keys():
			if bed.begins_with("rain"):
				out.erase(bed)   # rain is autumn weather; the Long Night has none
	if map_id == "room_103" and out.has("rain_indoor") and s.memory_stage != "resolved":
		out["rain_indoor"] = float(out["rain_indoor"]) - 4.0   # thinner until Eleanor is at peace
	if map_id == "town":
		if s.phase >= Balance.NIGHT:
			out.erase("town_voices")   # near-silence at night
	if map_id == "undercroft" and String(s.endgame.get("legacy", "")) == "":
		var lamps := Endgame.lamps_lit(s)
		if lamps > 0:
			out["theme_reversed"] = -31.0 + lamps * 1.2   # one held note per lamp, the theme rising with them
	return out
