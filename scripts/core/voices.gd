class_name Voices
## Which of the effect voices a new sound takes. Scene-free, so tests/run.gd can check that a scare is never dropped.

const COUNT := 8
const PRIORITY := {"scare": 5, "story": 4, "feedback": 3, "ui": 2, "ambient": 1, "step": 0}

static func pick(voices: Array, cls: String, id: String, max_voices: int) -> int:
	## voices: one {"id", "class", "started"} per player, or {} when free. Returns an index, or -1 to skip.
	var same: Array[int] = []
	var free := -1
	for i in voices.size():
		var v: Dictionary = voices[i]
		if v.is_empty():
			if free < 0:
				free = i
		elif v["id"] == id:
			same.append(i)
	if same.size() >= max_voices:
		if cls == "ambient":
			return -1
		return _oldest(voices, same)
	if free >= 0:
		return free
	var weakest: Array[int] = []
	var low := 99
	for i in voices.size():
		var p: int = PRIORITY[voices[i]["class"]]
		if p < low:
			low = p
			weakest = [i]
		elif p == low:
			weakest.append(i)
	var mine: int = PRIORITY[cls]
	if low < mine or (low == mine and cls in ["scare", "story", "feedback"]):
		return _oldest(voices, weakest)
	return -1

static func _oldest(voices: Array, among: Array[int]) -> int:
	var best := among[0]
	for i in among:
		if voices[i]["started"] < voices[best]["started"]:
			best = i
	return best
