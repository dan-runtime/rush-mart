extends RefCounted

const TITLE := "The Midnight Comeback"
const CHAPTERS := ["Keeping the Lights On", "Midnight Regulars", "The Secret Nook", "Our Own Store"]
const FIRST := [0, 3, 6, 8, 10]
const QUESTS := [
	["Serve 3 shoppers", 100, 30], ["Buy the 3-Door Chiller", 100, 30], ["Pet Mochi on the Street", 125, 40],
	["Hire the Cashier Helper", 150, 45], ["Merge ingredients for an R&D recipe", 175, 50], ["Buy the Hot Food Bar", 225, 60],
	["Open the café and hire Leo", 275, 70], ["Serve 15 shoppers total", 325, 80],
	["Open the dock and settle a tab", 400, 100], ["Reach Gold Rank", 500, 125]
]
const PORTRAITS := {
	"Mina": "characters/manager.png",
	"Mochi": "props/stray_cat_front.png",
	"Leo": "characters/staff_barista.png",
	"Food Blogger Claire": "characters/customer_vip.png",
	"Night-Shift Nurse": "characters/customer_1.png"
}
const SCENES := [
	[
		["Mina", "One snack rack and an old register.\nA clipboard full of bills.\nAcross the street, HyperMart glows."],
		["Mochi", "Mrrp!"],
		["Mina", "You can stay, Mochi.\nLet’s give the neighborhood a reason to come in."]
	],
	[
		["Night-Shift Nurse", "I saw your light from the bus stop.\nIs it too late for a warm snack?"],
		["Mina", "Not here. I’ll put something warm\non for your next shift."]
	],
	[
		["Leo", "That little nook would fit a kettle and two stools.\nWant me to make the first coffee?"],
		["Mina", "Only if you sit down and have one with me."]
	],
	[
		["Food Blogger Claire", "I came for ramen. I stayed because you\nremembered how I take my coffee."],
		["Mina", "HyperMart can keep its neon.\nThis little store feels like ours now."]
	],
	[
		["Mina", "Gold! Same little door tomorrow.\nTonight? Treats for everyone."],
		["Mochi", "Mrrrow!"]
	]
]

var game: Node

func _init(host: Node) -> void:
	game = host

func chapter() -> int:
	for i in CHAPTERS.size():
		if game.data.story_step < FIRST[i + 1]: return i
	return CHAPTERS.size() - 1

func complete() -> bool:
	return game.data.story_step >= QUESTS.size()

func caption() -> String:
	var d: Variant = game.data
	match d.story_step:
		0: return "Serve 3 shoppers  ·  %d/3" % mini(3, d.customers_served)
		6: return "Hire Barista Leo" if d.decor[1] else "Unlock Ramen & Coffee Corner"
		7: return "Serve 15 shoppers total  ·  %d/15" % mini(15, d.customers_served)
		8: return "Settle a Clipboard tab" if d.decor[2] else "Unlock Backroom & Delivery Dock"
	return QUESTS[d.story_step][0] if not complete() else "Our little store made it!"

func guide() -> void:
	if game.tutorial.is_active():
		game.tutorial.guide_current_step()
		return
	if game.data.story_step == 6 and not game.tutorial.feature_visible("ramen"):
		game.tutorial.request_intro("ramen")
		return
	if game.data.story_step == 8 and not game.tutorial.feature_visible("backroom"):
		game.tutorial.request_intro("backroom")
		return
	match game.data.story_step:
		1, 5, 6, 8:
			if game.data.story_step == 6 and game.data.decor[1]: game.hud.open_page(1)
			elif game.data.story_step == 8 and game.data.decor[2]: game.hud.open_page(3)
			else: game.hud.open_page(0, caption())
		2: game.visit(0)
		3: game.hud.open_page(1)
		4: game.hud.open_page(2)
		0, 7: game.tutorial.guide_current_step()
		9: game.hud.open_page(0, "Grow your facilities, crew and recipe book to reach Gold.")

func ready() -> bool:
	var d: Variant = game.data
	match d.story_step:
		0: return d.customers_served >= 3
		1: return d.decor[0]
		2: return d.mochi_petted
		3: return d.staff[0] > 0
		4: return not d.recipes.is_empty()
		5: return d.decor[4]
		6: return d.decor[1] and d.staff[1] > 0
		7: return d.customers_served >= 15
		8: return d.decor[2] and d.tabs_ever_settled > 0
		9: return game.rank_name() == "GOLD"
	return false

func claim() -> void:
	if not game.tutorial.allows_action("claim") or not ready() or game.hud.is_overlay_open(): return
	var previous := chapter()
	var reward: Array = QUESTS[game.data.story_step]
	game.data.coins += reward[1]
	game.data.story_xp += reward[2]
	game.data.tickets += 1
	game.data.story_step += 1
	var scene := chapter() if chapter() != previous else (CHAPTERS.size() if complete() else -1)
	if scene >= 0: game.data.story_pending = scene
	game.tutorial.on_game_event("claim")
	game.commit("upgrade")
	if scene >= 0: play(scene, true)
	elif not game.tutorial.is_active(): game.hud.toast("Quest complete", "+%d C  ·  +%d XP  ·  +1 Ticket" % [reward[1], reward[2]])

func resume() -> void:
	var pending: int = game.data.story_pending
	if pending >= 0: play(pending, true)
	else: game.offer_offline()

func play(scene: int, pending := false) -> void:
	if scene < 0 or scene > chapter() and not (scene == CHAPTERS.size() and complete()): return
	var heading: String = "PROLOGUE  /  " + TITLE if scene == 0 else (
		"EPILOGUE  /  OUR OWN STORE" if scene == CHAPTERS.size() else "CHAPTER %d  /  %s" % [scene + 1, CHAPTERS[scene]])
	var generation: int = game.session_generation
	game.hud.show_dialogue(heading, SCENES[scene], func():
		if generation != game.session_generation: return
		if pending and game.data.story_pending == scene:
			game.data.story_pending = -1
			game.tutorial.on_game_event("dialogue")
			game.commit()
		game.offer_offline()
	)

func cheer() -> void:
	game.hud.show_dialogue("CLIPBOARD  /  A LITTLE WIN", [
		["Mina", "One less tab on the clipboard. Look at us go!"]
	], game.offer_offline)
