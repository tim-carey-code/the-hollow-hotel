class_name Endgame
## The basement ("Below the Lamps"). Gated by authored clues from the wings, never by romance.
## Both of Ambrose's endings are valid keys. After the legacy choice, play continues.

const WING_CLUES: Array[String] = ["clue_piano", "clue_register", "clue_dumbwaiter", "clue_well", "clue_lamp_ring"]
const AMBROSE_CLUES: Array[String] = ["clue_porter", "clue_cellar_orders", "clue_lamps_ritual"]
const LAMPS := 11
const LEGACIES: Array[String] = ["keep", "open", "rest"]

static func missing_clues(s: GameState) -> Array:
	var out: Array = []
	for c: String in WING_CLUES + AMBROSE_CLUES:
		if not s.clues.has(c):
			out.append(c)
	return out

static func has_light(s: GameState) -> bool:
	return s.relics.has("lamp_key") or Porter.on_duty(s)

static func ready(s: GameState) -> bool:
	return missing_clues(s).is_empty() and s.relics.has("silver_key") and has_light(s)

static func opened(s: GameState) -> bool:
	return bool(s.flags.get("basement_open", false))

static func open(s: GameState) -> Dictionary:
	if opened(s):
		return s._fail("The way down is already open.")
	if not ready(s):
		return s._fail("The stairwell will not open yet.")
	s.flags["basement_open"] = true
	s.endgame["stage"] = "open"
	Wings.st(s, "basement")["state"] = "restored"
	return s._ok("The silver key turns. Below, something that was waiting stops waiting.")

static func lamps_lit(s: GameState) -> int:
	return int(s.endgame.get("lamps", 0))

## One lamp per press; the Hollow only calls the player toward the water while lamps are being lit.
static func relight(s: GameState) -> Dictionary:
	if not opened(s) or s.endgame["stage"] not in ["open", "ring"]:
		return s._fail("There is nothing to light.")
	s.endgame["stage"] = "ring"
	var n := lamps_lit(s)
	if n >= LAMPS:
		return s._fail("The ring is already lit.")
	s.endgame["lamps"] = n + 1
	if n + 1 >= LAMPS:
		s.endgame["stage"] = "lit"
		Haunting.st(s, "undercroft")["stage"] = "walked"
	return s._ok("", {"lit": n + 1})

static func choose_legacy(s: GameState, legacy: String) -> Dictionary:
	if s.endgame["stage"] != "lit":
		return s._fail("The ring must be lit first.")
	if not (legacy in LEGACIES):
		return s._fail("Unknown legacy.")
	s.endgame["stage"] = "done"
	s.endgame["legacy"] = legacy
	Haunting.st(s, "undercroft")["stage"] = "resolved"
	Haunting.st(s, "undercroft")["choice"] = legacy
	return s._ok("")

## Small, permanent perks per legacy (never required for anything).
static func nightly_perk(s: GameState) -> int:
	return Balance.KEEP_NIGHTLY if s.endgame.get("legacy", "") == "keep" else 0
