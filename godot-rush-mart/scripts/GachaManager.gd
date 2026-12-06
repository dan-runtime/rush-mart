extends RefCounted
## In-Store Gachapon Capsule Machine (Zero Ads, Guaranteed Rare+ Pity every 5 pulls).

const PITY_LIMIT := 5
const COIN_PULL_COST := 120

const OUTFITS := [
	{"id": "chef_hat", "name": "Tiny Chef Hat", "rarity": "EPIC", "desc": "Mochi wears a puffy white chef toque on the street."},
	{"id": "red_scarf", "name": "Cozy Red Scarf", "rarity": "RARE", "desc": "A warm knit scarf that flutters in the midnight breeze."},
	{"id": "gold_bell", "name": "Gold Bell Collar", "rarity": "RARE", "desc": "Jingles softly whenever Mochi stretches."},
	{"id": "cool_shades", "name": "Midnight Shades", "rarity": "EPIC", "desc": "Ultra-cool sunglasses for the chillest shop mascot."}
]

const CHARMS := [
	{"id": "lucky_register", "name": "Lucky Cash Register", "rarity": "EPIC", "desc": "Permanent +10% coins on every checkout."},
	{"id": "aroma_diffuser", "name": "Warm Aroma Diffuser", "rarity": "RARE", "desc": "Permanent +15% customer walking speed."},
	{"id": "golden_tip_jar", "name": "Golden Tip Jar", "rarity": "RARE", "desc": "Permanent +20% floor & cafe tip value."},
	{"id": "neon_magnet", "name": "Cozy Neon Sign", "rarity": "EPIC", "desc": "Permanent +15% faster shopper arrivals."}
]

var game: Node

func _init(host: Node) -> void:
	game = host

func has_outfit(id: String) -> bool:
	return id in game.data.mochi_outfits

func has_charm(id: String) -> bool:
	return id in game.data.charms

func outfit_by_id(id: String) -> Dictionary:
	for entry: Dictionary in OUTFITS:
		if entry.id == id: return entry
	return {}

func charm_by_id(id: String) -> Dictionary:
	for entry: Dictionary in CHARMS:
		if entry.id == id: return entry
	return {}

func equip_outfit(id: String) -> void:
	if id != "" and not has_outfit(id): return
	game.data.equipped_outfit = id
	if game.rooms.size() > 0:
		game.rooms[0].refresh_mochi_visuals()
	game.commit("upgrade", true)

func pulls_until_pity() -> int:
	return maxi(1, PITY_LIMIT - (game.data.gacha_pity % PITY_LIMIT))

func can_pull_ticket(count := 1) -> bool:
	return game.data.tickets >= count

func can_pull_coins() -> bool:
	return game.data.coins >= COIN_PULL_COST

func pull(count := 1, use_coins := false) -> Array[Dictionary]:
	if use_coins:
		if count != 1 or game.data.coins < COIN_PULL_COST: return []
		game.data.coins -= COIN_PULL_COST
	else:
		if game.data.tickets < count: return []
		game.data.tickets -= count

	var results: Array[Dictionary] = []
	for _i in count:
		results.append(roll_one())
	game.commit("fever" if results.any(func(r): return r.rarity == "EPIC") else "upgrade", true)
	return results

func roll_one() -> Dictionary:
	game.data.gacha_pulls += 1
	game.data.gacha_pity += 1
	var guaranteed_rare: bool = game.data.gacha_pity >= PITY_LIMIT
	var roll := randf()

	# Rare/Epic tier (35% base or 100% on 5th pity pull)
	if guaranteed_rare or roll < 0.35:
		game.data.gacha_pity = 0
		var missing_outfits := OUTFITS.filter(func(o): return not has_outfit(o.id))
		var missing_charms := CHARMS.filter(func(c): return not has_charm(c.id))
		var pick_outfit := not missing_outfits.is_empty() and (missing_charms.is_empty() or randf() < 0.5)
		if pick_outfit:
			var prize: Dictionary = missing_outfits.pick_random()
			game.data.mochi_outfits.append(prize.id)
			if game.data.equipped_outfit == "":
				game.data.equipped_outfit = prize.id
				if game.rooms.size() > 0: game.rooms[0].refresh_mochi_visuals()
			return {"kind": "outfit", "id": prize.id, "rarity": prize.rarity, "name": prize.name,
				"detail": "Mochi Outfit unlocked! " + prize.desc, "color": Color("#FF8A65")}
		elif not missing_charms.is_empty():
			var prize: Dictionary = missing_charms.pick_random()
			game.data.charms.append(prize.id)
			return {"kind": "charm", "id": prize.id, "rarity": prize.rarity, "name": prize.name,
				"detail": "Lucky Charm unlocked! " + prize.desc, "color": Color("#FFD54F")}
		else:
			# Bounded duplicate reward (below 120 C pull cost so maxed gacha never prints infinite coins)
			game.data.coins += 90
			game.data.crates += 2
			return {"kind": "dupe", "rarity": "EPIC", "name": "Master Collector Bonus!",
				"detail": "All outfits & charms owned! +90 C & +2 R&D Crates.", "color": Color("#FFD54F")}

	# Recipe Scroll (30%)
	if roll < 0.65:
		var outcome: Dictionary = game.menu.upgrade_random_with_scroll()
		return {"kind": "scroll", "rarity": "RARE", "name": "Recipe Scroll: " + str(outcome.name),
			"detail": str(outcome.detail), "color": Color("#64B5F6")}

	# R&D Crates (18%)
	if roll < 0.83:
		game.data.crates += 3
		return {"kind": "crates", "rarity": "COMMON", "name": "3× Golden R&D Crates",
			"detail": "Added 3 free crates to your Test Kitchen!", "color": Color("#81C784")}

	# Coin Jackpot (17%)
	var jackpot := 180 if randf() < 0.7 else 320
	game.data.coins += jackpot
	return {"kind": "coins", "rarity": "RARE" if jackpot >= 300 else "COMMON",
		"name": "Coin Jackpot +%d C!" % jackpot, "detail": "Fresh coins added straight to your register!", "color": Color("#F5A623")}

func coin_bonus_multiplier() -> float:
	return 1.10 if has_charm("lucky_register") else 1.0

func speed_multiplier() -> float:
	return 1.15 if has_charm("aroma_diffuser") else 1.0

func tip_multiplier() -> float:
	return 1.20 if has_charm("golden_tip_jar") else 1.0

func spawn_multiplier() -> float:
	return 0.85 if has_charm("neon_magnet") else 1.0
