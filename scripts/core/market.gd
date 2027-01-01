class_name Market
## Market Day: a recurring market in the town square (every seventh day of a season,
## days 5, 12, 19, 26; see Calendar.is_market_day). Scene-free rules.
## Open 09:00 to shop close on a market day; stalls and vendors are map props.
## Per-day once records live in the persisted flags dict (like the service days).

const DEAL_SHOP := "antique"

## The market stands 09:00 to shop close on a market day.
static func is_open(s: GameState) -> bool:
	return Calendar.is_market_day(s.day) and Clock.shop_open(s)

## Finds fetch twice Nell's price at the market.
static func find_price(item: String) -> int:
	return Shore.find_value(item) * 2

static func sell_find(s: GameState, item: String) -> Dictionary:
	if not is_open(s):
		return s._fail("The market is shut.")
	if int(s.satchel.get(item, 0)) <= 0:
		return s._fail("You don't have any.")
	var price := find_price(item)
	s.satchel[item] = int(s.satchel[item]) - 1
	if int(s.satchel[item]) <= 0:
		s.satchel.erase(item)
	s.cash += price
	return s._ok("The market buys %s: +%d coins." % [Shore.find_name(item), price], {"value": price})

## The deal of the day: one item from the antique shop's stock, half price.
## Picked by day of season so every market day of a season shows a different deal.
static func deal_item(s: GameState) -> String:
	var stock: Dictionary = Content.data().get("shop", {}).get(DEAL_SHOP, {})
	if stock.is_empty():
		return ""
	var ids: Array = stock.keys()
	return String(ids[Calendar.day_of_season(s.day) % ids.size()])

static func deal_price(item: String) -> int:
	var cost: int = int(Content.data().get("shop", {}).get(DEAL_SHOP, {}).get(item, 0))
	return cost / 2

static func buy_deal(s: GameState) -> Dictionary:
	if not is_open(s):
		return s._fail("The market is shut.")
	var item := deal_item(s)
	if item == "":
		return s._fail("There is no deal today.")
	var is_furniture: bool = Content.data()["furniture"].has(item)
	if is_furniture and s.owned_furniture.has(item):
		return s._fail("You already own that.")
	if not is_furniture and s.carrying != "":
		return s._fail("Your hands are full.")
	var price := deal_price(item)
	if s.cash < price:
		return s._fail("That costs %d coins. You have %d." % [price, s.cash])
	s.cash -= price
	if is_furniture:
		s.owned_furniture.append(item)
		return s._ok("Bought at the market: %s. Place it from any room's decor menu. -%d coins." % [Content.furniture(item)["name"], price])
	s.carrying = item
	return s._ok("You buy %s at the market stall. -%d coins." % [Content.item_name(item), price])

## One line of market gossip a market day, from data/content.json "market.gossip".
static func gossip(s: GameState) -> String:
	if int(s.flags.get("market_gossip_day", 0)) == s.day:
		return ""
	var lines: Array = Content.data().get("market", {}).get("gossip", [])
	if lines.is_empty():
		return ""
	s.flags["market_gossip_day"] = s.day
	return String(lines[(s.day - 1) % lines.size()])

## Mind the Hollow's own stall: errand-scale pay once per market day.
static func man_stall(s: GameState) -> Dictionary:
	if not is_open(s):
		return s._fail("The market is shut.")
	if int(s.flags.get("market_stall_day", 0)) == s.day:
		return s._fail("You have already minded the stall today.")
	s.flags["market_stall_day"] = s.day
	s.cash += Balance.MARKET_STALL_PAY
	return s._ok("You mind the Hollow's stall for the morning: +%d coins." % Balance.MARKET_STALL_PAY)
