class_name Balance
## Single source for tuning numbers (plan section 2). Placeholders to be tuned by play.
const START_CASH := 100
const ROOM_103_REPAIR := 150
const STAY_REVENUE := 60
const PREP_COST := 10
const TIP := 15
const REQUEST_REWARD := 12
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
const HAUNT_WARN := 1380   # 23:00: one warning while a haunting is still pending (the walk from the far Shore takes 89 minutes)
const PHASE_STARTS: Array[int] = [DAY_START, AFTERNOON_START, EVENING_START, NIGHT_START]
const NIGHT := 3
const SAVE_VERSION := 6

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

# Phase 6c: the crossing (harbour, ferry, shore)
const BOAT_TIME := 780          # 13:00 the ferry docks (guests reach the desk at ARRIVAL_TIME)
const BOAT_LEAVES := 540        # 09:00 the morning boat goes back to the mainland
const LUGGAGE_TIP := 5          # once per stay; never touches affinity
const TIDE_PERIOD := 720        # a high every 12 hours
const TIDE_DAILY_SHIFT := 50    # each day's tides come 50 minutes later
const TIDE_FIRST_HIGH := 420    # high water at 07:00 on day 1
const TIDE_LOW_WINDOW := 120    # "low" within 2 hours of a low point
const SATCHEL_CAP := 5          # per kind of find
const FISH_PRICE := 6
const FISH_DINNER_BONUS := 5    # per guest at dinner when fresh fish is served
const NELL_OPEN := 420
const NELL_CLOSE := 900

# Phase 6d: Every Guest Matters
const STORY_REQUEST_REWARD := 20
const REQUEST_OPEN_CAP := 2
const REQUESTS_AFTERNOON := 960   # 16:00, guests ask again
const REQUESTS_EVENING := 1140    # 19:00, guests ask again
const WAKE_END := 540             # 09:00, wake-ups and the morning boat

# Market Day
const MARKET_STALL_PAY := 20      # once per market day at the hotel's own stall
const TIDY_END := 600             # 10:00: Hettie's visible morning tidy ends (07:00-10:00)
