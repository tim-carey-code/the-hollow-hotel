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
const DAY_START := 420
const DAY_END := 1500
const SECONDS_PER_GAME_MINUTE := 0.7
const RELAXED_SECONDS_PER_GAME_MINUTE := 1.4
const SHOP_OPEN := 540
const AFTERNOON_START := 720
const ARRIVAL_TIME := 810
const TEA_START := 840
const EVENING_START := 1020
const SHOP_CLOSE := 1080
const DINNER_END := 1200
const NIGHT_START := 1260
const GUEST_LEAVES := 1320
const FESTIVAL_SHOP_CLOSE := 1380
const HAUNT_WARN := 1410   # 23:30: one warning while a haunting is still pending
const PHASE_STARTS: Array[int] = [DAY_START, AFTERNOON_START, EVENING_START, NIGHT_START]
const NIGHT := 3
const SAVE_VERSION := 4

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

# Phase 5
const EVENING := 2
const SEASONAL_DATE_GAIN := 10
const AWAY_EVERY := 5   # a resident partner is away every Nth day (their own schedule)
const KEEP_NIGHTLY := 10   # Keep the Lamps legacy: a small nightly lamp-round perk
const ROOM_111_REPAIR := 200
