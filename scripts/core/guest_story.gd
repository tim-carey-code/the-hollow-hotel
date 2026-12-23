class_name GuestStory
## The three recurring guests' stories (6d section 6). State lives in GameState.guest_stories.

static func def(id: String) -> Dictionary:
	return Content.data().get("stories", {}).get(id, {})

static func st(s: GameState, id: String) -> Dictionary:
	if not s.guest_stories.has(id):
		s.guest_stories[id] = {"visit": 0, "again": false, "next_visit": 0, "scene": ""}
	return s.guest_stories[id]

static func finished(s: GameState, id: String) -> bool:
	var d := def(id)
	return not d.is_empty() and int(s.guest_stories.get(id, {}).get("visit", 0)) >= (d.get("visits", []) as Array).size()
