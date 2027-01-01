class_name Calendar
## Seasons derived from the day number (no save field). Day 1 is Autumn 1, Year 1.
## 28-day seasons, 112-day years. Festivals are authored events on fixed days.

const SEASONS: Array[String] = ["autumn", "winter", "spring", "summer"]
const SEASON_LEN := 28

static func season(day: int) -> String:
	return SEASONS[((day - 1) / SEASON_LEN) % 4]

static func day_of_season(day: int) -> int:
	return (day - 1) % SEASON_LEN + 1

static func year(day: int) -> int:
	return (day - 1) / (SEASON_LEN * 4) + 1

static func season_end_day(day: int) -> int:
	return day - day_of_season(day) + SEASON_LEN

## "" or a festival id for that day.
static func festival(day: int) -> String:
	var dos := day_of_season(day)
	match season(day):
		"autumn": return "lantern" if dos == 21 else ""
		"winter": return "long_night" if dos >= 20 and dos <= 22 else ""
		"spring": return "reopening" if dos == 7 else ""
		"summer": return "summer_visitors" if dos >= 15 and dos <= 21 else ""
	return ""

## Market day: every seventh day of a season (days 5, 12, 19, 26), chosen to avoid the festivals.
## (Summer day 19 sits inside Summer Visitors: the market crowd is additive there.)
static func is_market_day(day: int) -> bool:
	return day_of_season(day) % 7 == 5

static func festival_name(id: String) -> String:
	return {"lantern": "Lantern Festival", "long_night": "The Long Night", "reopening": "Spring Reopening", "summer_visitors": "Summer Visitors"}.get(id, "")

static func label(day: int) -> String:
	return "%s %d, Year %d" % [season(day).capitalize(), day_of_season(day), year(day)]

## Key for "once per season-year" records, e.g. "winter_y1".
static func season_key(day: int) -> String:
	return "%s_y%d" % [season(day), year(day)]

## Multiplies the existing phase tint so seasons read without new art.
static func tint(day: int) -> Color:
	match season(day):
		"autumn": return Color(1.04, 0.98, 0.9)
		"winter": return Color(0.92, 0.97, 1.06)
		"spring": return Color(0.96, 1.03, 0.97)
		"summer": return Color(1.05, 1.03, 0.97)
	return Color.WHITE
