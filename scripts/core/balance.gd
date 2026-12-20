class_name Balance
## Single source for tuning numbers (plan section 2). Placeholders to be tuned by play.
const START_CASH := 100
const ROOM_103_REPAIR := 150
const STAY_REVENUE := 60
const PREP_COST := 10
const TIP := 15
const REQUEST_REWARD := 20
const ERRAND_REWARD := 20
const PHASE_NAMES: Array[String] = ["Morning", "Afternoon", "Evening", "Night"]
const PHASE_CLOCK: Array[String] = ["08:00", "12:00", "17:00", "21:00"]
const ARRIVAL_PHASE := 1
const NIGHT := 3
const SAVE_VERSION := 3

# Phase 4
const ROOM_105_REPAIR := 200
const AFFINITY_MAX := 100
const AFFINITY_FRIEND := 20
const AFFINITY_CLOSE := 50
const AFFINITY_DATING := 75
const TALK_GAIN := 5
const QUEST_START_GAIN := 10
const QUEST_FINISH_GAIN := 15
const DATE_GAIN := 10
const FRIEND_ENDING_GAIN := 5
const FIRST_VISIT_DAY := 5
const SHOP_NIGHT_PHASE := 3   # shops are closed at night

# Phase 5
const EVENING := 2
const SEASONAL_DATE_GAIN := 10
const AWAY_EVERY := 5   # a resident partner is away every Nth day (their own schedule)
const KEEP_NIGHTLY := 10   # Keep the Lamps legacy: a small nightly lamp-round perk
const ROOM_111_REPAIR := 200
