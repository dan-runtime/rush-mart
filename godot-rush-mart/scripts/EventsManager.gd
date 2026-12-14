extends RefCounted
## Live Store Events: Daily Check-In Streak, Scooter Delivery Orders, Mystery Food Critic, and Mochi Lucky Fever.

const DELIVERY_DURATION := 30.0
const DELIVERY_COOLDOWN := 52.0
const CRITIC_COOLDOWN := 75.0
const MOCHI_FEVER_COOLDOWN := 45.0

var game: Node
var delivery_active := false
var delivery_timer := 0.0
var delivery_cooldown := 18.0
var delivery_items: Array[String] = []
var delivery_packed: Array[bool] = []
var delivery_reward_coins := 0

var critic_cooldown := 48.0
var critic_ready := false
var mochi_fever_cooldown := 16.0
var mochi_fever_ready := false

func _init(host: Node) -> void:
	game = host

func reset() -> void:
	delivery_active = false
	delivery_timer = 0.0
	delivery_cooldown = 18.0
	delivery_items.clear()
	delivery_packed.clear()
	critic_cooldown = 48.0
	critic_ready = false
	mochi_fever_cooldown = 16.0
	mochi_fever_ready = false

static func date_key(year: int, month: int, day: int) -> String:
	return "%04d-%02d-%02d" % [year, month, day]

## Local calendar date. Streaks follow the player's wall clock, not UTC.
static func today_key() -> String:
	var d := Time.get_datetime_dict_from_system(false)
	return date_key(int(d.year), int(d.month), int(d.day))

## The local calendar day before `now`, by year/month/day arithmetic. Subtracting
## 86400 seconds from a UTC timestamp picks the wrong day around local midnight.
func yesterday_key(now := {}) -> String:
	if now.is_empty(): now = Time.get_datetime_dict_from_system(false)
	var year: int = int(now.year)
	var month: int = int(now.month)
	var day: int = int(now.day) - 1
	if day < 1:
		month -= 1
		if month < 1:
			month = 12
			year -= 1
		day = game.days_in_month(year, month)
	return date_key(year, month, day)

func daily_ready() -> bool:
	return game.data.last_daily_date != today_key()

func claim_daily() -> Dictionary:
	if not daily_ready(): return {}
	var today := today_key()
	var prev: String = str(game.data.last_daily_date)
	var consecutive := false
	if prev != "":
		consecutive = (prev == yesterday_key())
	if consecutive and int(game.data.daily_streak) < 7:
		game.data.daily_streak = int(game.data.daily_streak) + 1
	else:
		game.data.daily_streak = 1
	game.data.last_daily_date = today
	var bonus_coins: int = 80 + int(game.data.daily_streak) * 35
	var bonus_tickets: int = 2 if int(game.data.daily_streak) >= 7 else 1
	game.data.coins += bonus_coins
	game.data.tickets += bonus_tickets
	game.commit("fever", true)
	game.hud.toast("Daily Check-In  Day %d!" % game.data.daily_streak, "+%d C  ·  +%d Golden Ticket%s" % [bonus_coins, bonus_tickets, "s" if bonus_tickets > 1 else ""], true)
	return {"day": game.data.daily_streak, "coins": bonus_coins, "tickets": bonus_tickets}

func tick(delta: float) -> void:
	if not game.tutorial.allows_live_events(): return
	if game.tutorial.feature_visible("delivery") and game.tutorial.introducing != "delivery":
		tick_delivery(delta)
	if not mochi_fever_ready and game.fever <= 0.0 and game.tutorial.feature_visible("fever"):
		mochi_fever_cooldown -= delta
		if mochi_fever_cooldown <= 0.0:
			mochi_fever_ready = true
			game.rooms[0].refresh_mochi_visuals()
	if not critic_ready and game.tutorial.feature_visible("critic"):
		critic_cooldown -= delta
		if critic_cooldown <= 0.0 and (game.data.decor.count(true) >= 1 or game.menu.total_stars() > game.menu.ITEMS.size()):
			critic_ready = true

func tick_delivery(delta: float) -> void:
	if delivery_active:
		delivery_timer = maxf(0.0, delivery_timer - delta)
		if delivery_timer <= 0.0:
			delivery_active = false
			delivery_cooldown = DELIVERY_COOLDOWN
			game.hud.toast("Delivery Rider Left", "Another scooter order will roll up soon!")
			if game.hud.delivery_modal_open:
				game.hud.close_sub()
	else:
		delivery_cooldown -= delta
		if delivery_cooldown <= 0.0:
			spawn_delivery()

func spawn_delivery() -> void:
	delivery_active = true
	delivery_timer = DELIVERY_DURATION
	delivery_items.clear()
	delivery_packed.clear()
	var pool: Array = game.menu.available_items().duplicate()
	pool.shuffle()
	var total := 0
	for i in 3:
		var item: Dictionary = pool[i % pool.size()]
		delivery_items.append(item.id)
		delivery_packed.append(false)
		total += game.menu.sale_price(item.id)
	delivery_reward_coins = roundi(float(total) * 1.6)
	game.hud.update_live()

func pack_delivery_item(item_id: String) -> bool:
	if not delivery_active: return false
	for i in delivery_items.size():
		if not delivery_packed[i] and delivery_items[i] == item_id:
			delivery_packed[i] = true
			if game.data.sound_enabled: game.sfx.cue("scan")
			if not delivery_packed.has(false):
				complete_delivery()
			return true
	return false

func complete_delivery() -> void:
	delivery_active = false
	delivery_cooldown = DELIVERY_COOLDOWN
	game.data.deliveries_done += 1
	game.side_quests.note_event("delivery")
	game.data.coins += delivery_reward_coins
	game.data.tickets += 1
	game.commit("fever", true)
	game.hud.close_sub()
	game.hud.toast("Scooter Delivery Complete!", "+%d C  ·  +1 Golden Ticket!" % delivery_reward_coins, true)

func trigger_mochi_fever() -> bool:
	if not mochi_fever_ready: return false
	mochi_fever_ready = false
	mochi_fever_cooldown = MOCHI_FEVER_COOLDOWN
	game.fever = maxf(game.fever, 20.0)
	game.data.fevers_triggered += 1
	game.spawn_wait = 0.0
	if game.rooms.size() > 0:
		game.rooms[0].refresh_mochi_visuals()
	game.commit("fever")
	game.hud.toast("MOCHI'S LUCKY FEVER!", "20s Rush Hour  ·  2× Checkout Coins & Fast Shoppers!", true)
	return true

func evaluate_critic_review() -> Dictionary:
	critic_ready = false
	critic_cooldown = CRITIC_COOLDOWN
	var decor_score := float(game.data.decor.count(true)) / float(game.DECOR.size()) * 2.0
	var menu_score := float(game.menu.total_stars() - game.menu.ITEMS.size()) / float(game.menu.ITEMS.size() * (game.menu.MAX_STARS - 1)) * 2.0
	var service_score := minf(1.0, float(game.data.staff[0] + game.data.staff[1] + game.data.staff[2] + game.data.staff[3]) / 6.0)
	var computed := clampf(snappedf(1.0 + decor_score + menu_score + service_score, 0.1), 1.0, 5.0)
	var previous: float = game.data.store_stars
	var improved: bool = computed > float(game.data.store_stars)
	game.data.store_stars = maxf(game.data.store_stars, computed)
	var reward := roundi(80.0 + game.data.store_stars * 45.0)
	game.data.coins += reward
	if improved:
		game.data.tickets += 1
	# Only count Critic as a discovered regular once the 3.0★ unlock requirement is met!
	if game.data.store_stars >= 3.0:
		game.codex.record_visit("food_critic")
	game.commit("rating" if improved else "upgrade", true)
	var quote := "Cozy lighting and unforgettable midnight broth. A true neighborhood gem!" if game.data.store_stars >= 3.5 else (
		"Charming progress! Upgrade more Menu stars and decor to earn my 4-star seal." if game.data.store_stars >= 2.0 else
		"Warm atmosphere, modest menu. Keep upgrading your dishes and fixtures!")
	return {"previous": previous, "stars": game.data.store_stars, "improved": improved, "reward": reward, "quote": quote}
