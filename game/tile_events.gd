class_name TileEvents
extends Node3D
## เหตุการณ์เมื่อหยุดบนช่อง: ปราสาท / เมือง / ร้าน / ต่อสู้ / ไอเทม / เงิน / กับดัก
## รวมถึงการต่อสู้ แพ้แล้วกลับปราสาท และมอนสเตอร์ผู้คุมเมืองที่ยืนบนกระดาน
##   await events.land(player)

var _state: GameState
var _board: Board
var _piece: Witch
var _dialogs: Dialogs
var _shops: Shops
var _home: HomeServices
var passive_window: PassiveWindow # main.gd ใส่ให้ (เปิดจากลูกกลมในโถงยานแม่)
var _town_guards: Dictionary = {} # Vector2i -> MonsterSprite3D (มอนสเตอร์ที่ยึดเมือง)


func setup(state: GameState, board: Board, piece: Witch, dialogs: Dialogs, shops: Shops) -> void:
	_state = state
	_board = board
	_piece = piece
	_dialogs = dialogs
	_shops = shops
	_home = HomeServices.new(state, dialogs)
	_build_town_guards()


## ย้ายด่าน: ใช้กระดานใหม่ และเปลี่ยนชุดผู้คุมเมือง
func set_board(board: Board) -> void:
	_board = board
	for cell in _town_guards:
		_town_guards[cell].queue_free()
	_town_guards.clear()
	_build_town_guards()
	refresh_town_guards()


# ================================================================ หยุดบนช่อง
func land(player: PlayerStats) -> void:
	match _board.type_of(player.tile):
		"castle":
			if player.stage == "ship": # อยู่ในยานแล้ว: คอนโซลอยู่ตรงนี้เลย
				await _visit_castle(player)
			else:
				await visit_mothership(player)
		"town":
			await _visit_town(player, player.tile)
		"shop":
			await _shops.visit_shop(player)
		"smithy":
			await _shops.visit_smithy(player)
		"battle":
			var wild: Array = GameData.STAGES[player.stage].wild
			await fight(player, wild[randi() % wild.size()])
		"item":
			var item: String = ["Medkit", "Medkit", "Big Medkit", "Smoke Bomb"][randi() % 4]
			if player.add_item(item):
				await _dialogs.message("Item tile! You found a %s." % item)
			else:
				await _dialogs.message("You found a %s, but your bag is full." % item)
		"gold":
			var amount := randi_range(10, 40)
			amount = roundi(amount * player.gold_mult())
			player.gold += amount
			await _dialogs.message("Gold tile! You found %d Gold." % amount)
		"event":
			await run_event(player)
		"derelict":
			await _visit_derelict(player)
		"trap":
			if randf() < 0.5:
				var lost := roundi(player.gold * 0.15)
				player.gold -= lost
				await _dialogs.message("Trap! A pickpocket stole %d Gold." % lost)
			else:
				var dmg := randi_range(4, 9)
				player.hp = maxi(1, player.hp - dmg)
				await _dialogs.message("Trap! %s for %d damage." % [GameData.STAGES[player.stage].trap, dmg])
	_state.notify()


# ================================================================ ยานแม่ / ยานร้าง
## ช่องปราสาท = Mothership: เดินในโถงยาน ใช้จุดต่าง ๆ ในห้อง ออกทางประตูกลาง = กลับกระดาน (game/mothership_visit.gd)
## (F9 ใน main.gd เรียกตรงนี้เป็นทางลัด debug)
func visit_mothership(player: PlayerStats) -> void:
	var visit := MothershipVisit.new()
	get_tree().root.add_child(visit)
	var windows := {}
	if _shops != null and _shops.equip_window != null:
		windows.equip = _shops.equip_window
	if passive_window != null:
		windows.passive = passive_window
	await visit.run(player, _state, _dialogs, _home, _spar, windows)
	_state.notify()


## ห้องจำลองในโถงยาน: สู้เต็มระบบแต่ไม่มีผลกับตัวจริง (HP / ไอเทม / เงิน / Karma ไม่เปลี่ยน)
func _spar(player: PlayerStats, monster_id: String) -> String:
	var ui := CCBattleUI.new()
	ui.place = "ship:sim"
	add_child(ui)
	var cfg := CCBridge.config(player, monster_id, randi())
	cfg.hero.hp = player.max_hp()
	var final: Dictionary = await ui.start(cfg)
	ui.queue_free()
	await get_tree().process_frame
	return final.result


## ยานร้างให้เก็บของ ฉาก scenes/levels/derelict_corridor.tscn (ยังไม่ได้วางบนกระดาน: ใส่ "derelict" ใน GameData.SPECIAL_TILES เพื่อใช้)
func _visit_derelict(player: PlayerStats) -> void:
	var pick := await _dialogs.choose("A derelict ship drifts beside the road.\nIts emergency beacon still blinks red.", ["Board the derelict", "Leave it"])
	if pick != 0:
		return
	var salvaged: bool = await DerelictVisit.run(self)
	if not salvaged:
		await _dialogs.message("You leave the derelict empty-handed.")
		return
	var gold := roundi(randi_range(40, 80) * player.gold_mult())
	player.gold += gold
	var lines := ["You salvaged a data core worth %d Gold." % gold]
	if randf() < 0.4 and player.add_item("Big Medkit"):
		lines.append("You also found a Big Medkit in a locker.")
	await _dialogs.message("\n".join(lines))


# ================================================================ อีเวนต์ (EventData / EventRunner)
func run_event(player: PlayerStats, event_id := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if event_id == "":
		event_id = EventRunner.pick(player, rng)
	var ev: Dictionary = EventData.EVENTS[event_id]
	while true:
		var opts := EventRunner.visible_options(player, event_id)
		var labels: Array = opts.map(func(o): return EventRunner.describe(player, o))
		var pick := await _dialogs.choose("%s\n%s" % [ev.title.to_upper(), ev.text], labels)
		var opt: Dictionary = opts[pick]
		var av := EventRunner.availability(player, opt)
		if not av.ok:
			await _dialogs.message(av.reason)
			continue
		var r := EventRunner.resolve(player, event_id, opt.key, rng)
		_state.notify()
		await _play_back(r.back_path)
		await _dialogs.message("\n".join(r.lines))
		if not r.fight.is_empty(): # อีเวนต์มีการต่อสู้: สู้จริง แล้วคิดผลชนะ/แพ้ของอีเวนต์
			var result := await fight(player, r.fight.monster, r.fight)
			var after := EventRunner.after_fight(player, r.fight, result, rng)
			_state.notify()
			await _play_back(after.back_path)
			if not after.lines.is_empty():
				await _dialogs.message("\n".join(after.lines))
		if r.open_shop != "": # ร้านลับจากอีเวนต์ (เข้าได้ครั้งนี้ครั้งเดียว)
			await _shops.visit_faction_shop(player, r.open_shop, true)
		return


## จบวัน (TurnManager): หนี้ Syndicate ครบกำหนด
func tick_day(player: PlayerStats) -> void:
	if player.debts.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var r := EventRunner.tick_debts(player, rng)
	_state.notify()
	await _play_back(r.back_path)
	if not r.lines.is_empty():
		await _dialogs.message("\n".join(r.lines))


## เล่นแอนิเมชันถอยตามช่อง (ตำแหน่งผู้เล่นถูกเปลี่ยนไปแล้ว)
func _play_back(path: Array) -> void:
	if path.is_empty():
		return
	var points: Array[Vector3] = []
	for c in path:
		points.append(Board.tile_pos(c))
	await _piece.move_along(points)


# ================================================================ ต่อสู้
## ระบบต่อสู้ที่ใช้บนกระดาน
##   "check"     = ช่องเช็ค (res://combat/)
##   "dice_duel" = Dice Duel (res://dice_duel/ เก็บไว้ สลับกลับได้ที่นี่)
const COMBAT_SYSTEM := "check"


## ต่อสู้กับมอนสเตอร์ — คืนผล "win" / "lose" / "run"
## ev (การต่อสู้จากอีเวนต์ ดู EventRunner._fight_request): "opts" (ปรับค่ามอนสเตอร์/บัฟ), "friendly" (แพ้ไม่ถูกส่งกลับปราสาท), "exp_mult"
func fight(player: PlayerStats, monster_id: String, ev := {}) -> String:
	if COMBAT_SYSTEM == "dice_duel":
		return await _fight_dice_duel(player, monster_id)
	var m: Dictionary = GameData.MONSTERS[monster_id]
	var drift := player.karma_per_battle() # ของที่มีตราข้ามฝ่ายดึง Karma ทุกครั้งที่เริ่มสู้
	if drift != 0:
		var switched := player.add_karma(drift)
		_state.notify()
		if switched != "":
			await _dialogs.message("The mark on your gear pulls at you... Karma %+d.\nYou are now with the %s!" % [drift, EventData.FACTION_NAMES[switched]])
	var ui := CCBattleUI.new()
	ui.place = BattleStage.place_for(player.stage, player.tile)
	add_child(ui)
	var final: Dictionary = await ui.start(CCBridge.config(player, monster_id, randi(), ev.get("opts", {})))
	ui.queue_free()
	CCBridge.apply_result(player, final)
	player.fatigue = 0 # Fatigue ใช้ไปกับการต่อสู้ครั้งนี้แล้ว
	player.ally_turns = 0 # สัตว์พันธมิตรช่วยได้ครั้งเดียว
	var result: String = final.result
	match result:
		"win":
			await _victory(player, m, float(ev.get("exp_mult", 1.0)))
		"lose" when ev.get("friendly", false):
			player.hp = maxi(1, player.hp)
			await _dialogs.message("You lost the duel. No hard feelings.")
		"lose":
			await _defeated(player)
		_:
			await _dialogs.message("You got away from the %s." % monster_id)
	_state.notify()
	return result


func _fight_dice_duel(player: PlayerStats, monster_id: String) -> String:
	var m: Dictionary = GameData.MONSTERS[monster_id]
	if player.items.has("Smoke Bomb"):
		var pick := await _dialogs.choose("A %s blocks your way!" % monster_id, ["Fight!", "Use Smoke Bomb (escape)"])
		if pick == 1:
			player.items.erase("Smoke Bomb")
			_state.notify()
			await _dialogs.message("You vanished in the smoke!")
			return "run"

	var ui := DDBattleUI.new()
	add_child(ui)
	var final: Dictionary = await ui.start(DDBoardBridge.config(player, monster_id, randi()), "ai",
		m.get("dd_personality", "aggressive"), 1, DDBoardBridge.portraits(monster_id))
	ui.queue_free()
	player.hp = final.fighters[0].hp

	var result := "run"
	if final.winner == 0:
		result = "win"
		await _victory(player, m)
	elif final.winner == 1:
		result = "lose"
		await _defeated(player)
	else:
		player.hp = maxi(1, player.hp)
		await _dialogs.message("Neither side could win. The %s runs off." % monster_id)
	_state.notify()
	return result


func _victory(player: PlayerStats, m: Dictionary, exp_mult := 1.0) -> void:
	var gold: int = roundi(m.gold * player.gold_mult())
	player.gold += gold
	var exp_gain := roundi(m.exp * exp_mult) # มินิบอสจากอีเวนต์ได้ EXP ×2
	var ups := player.gain_exp(exp_gain)
	var text := "Victory! Got %d EXP and %d Gold." % [exp_gain, gold]
	if ups > 0:
		text += "\nLEVEL UP! Now Lv %d." % player.level
		text += "\n+%d Passive Point%s! Press Passive to spend." % [ups, "" if ups == 1 else "s"]
	_state.notify()
	await _dialogs.message(text)
	await _gear_drop(player, m)
	await _unique_drop(player, m)


## ดรอปอุปกรณ์ Rare/Epic (ผู้คุมเมืองดรอปแน่นอน, มอนสเตอร์ทั่วไปตาม ItemDB.GEAR_DROP_CHANCE)
func _gear_drop(player: PlayerStats, m: Dictionary) -> void:
	if randf() >= float(m.get("gear_chance", ItemDB.GEAR_DROP_CHANCE)):
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var item := ItemDB.random_drop(rng)
	await _offer_gear(player, item, "%s DROP!" % ItemDB.TIERS[GameData.rarity(item)].name.to_upper())


## ดรอปอุปกรณ์ Unique (อาวุธ/เกราะ/เครื่องประดับ) ที่ยังไม่มี (ผู้คุมเมืองดรอปแน่นอน, มอนสเตอร์ทั่วไปตาม UNIQUE_DROP_CHANCE)
func _unique_drop(player: PlayerStats, m: Dictionary) -> void:
	if randf() >= float(m.get("unique_chance", GameData.UNIQUE_DROP_CHANCE)):
		return
	var pool: Array = GameData.unique_items().filter(func(it): return not player.owns(it))
	if pool.is_empty():
		return
	await _offer_gear(player, pool[randi() % pool.size()], "UNIQUE DROP!")


## เก็บอุปกรณ์ที่ดรอปเข้ากระเป๋า แล้วถามว่าจะสวมเลยไหม (กระเป๋าเต็ม = ทิ้ง)
func _offer_gear(player: PlayerStats, item: String, header: String) -> void:
	var parts := PackedStringArray(["%s  %s" % [header, GameData.display_name(item)], GameData.stat_text(item)])
	for extra in [GameData.weapon_attack_text(item), GameData.item_lines(item)]:
		if extra != "":
			parts.append(extra)
	var info := "\n".join(parts)
	if not player.add_gear(item):
		await _dialogs.message(info + "\n\nYour gear bag is full... you had to leave it behind.")
		return
	_state.notify()
	if await _dialogs.choose(info + "\n\nEquip it now?", ["Equip now", "Keep in gear bag"]) == 0:
		player.equip(item)
		_state.notify()


## แพ้: กลับปราสาท เสียเงิน 30% HP เหลือครึ่ง
func _defeated(player: PlayerStats) -> void:
	var lost := roundi(player.gold * 0.3)
	player.gold -= lost
	player.hp = maxi(1, int(player.max_hp() / 2.0))
	player.go_to_start()
	_piece.position = Board.tile_pos(player.tile)
	_piece.facing = Witch.Dir.DOWN
	await _dialogs.message("You wake up at %s... (lost %d Gold)" % [GameData.STAGES[player.stage].home, lost])


# ================================================================ ปราสาท / เมือง
func _visit_castle(player: PlayerStats) -> void:
	while true:
		match await _dialogs.choose("MOTHERSHIP COMMAND CONSOLE\nWelcome home, Commander.", ["Rest (full HP)", "Change Job", HomeServices.reset_label(player), "Leave"]):
			0:
				await _home.rest(player)
			1:
				await _home.change_job(player)
			2:
				await _home.reset_tree(player)
			_:
				return


func _visit_town(player: PlayerStats, cell: Vector2i) -> void:
	var town: Dictionary = GameData.TOWNS[cell]
	if player.towns.has(cell):
		await _visit_free_town(player, town)
		return
	var pick := await _dialogs.choose("%s is ruled by the %s!\nFight to free the town?" % [town.name, town.guard], ["Fight!", "Not now"])
	if pick != 0:
		return
	var result := await fight(player, town.guard)
	if result == "win":
		player.towns.append(cell)
		if _town_guards.has(cell):
			_town_guards[cell].queue_free()
			_town_guards.erase(cell)
		_state.notify()
		await _dialogs.message("%s is free! It will pay you %d Gold every day." % [town.name, town.tax])
		if player.towns.size() == GameData.TOWNS.size():
			await _dialogs.message("Every stage is clear! You saved the kingdom in %d days!" % _state.day)
		elif player.freed_in(player.stage) == GameData.stage_towns(player.stage).size():
			await _dialogs.message("%s is clear! (Day %d)\nGo back to %s and press the stage button to travel to %s." % [GameData.STAGES[player.stage].title,
				_state.day, GameData.STAGES[player.stage].home, GameData.STAGES[GameData.next_stage(player.stage)].title])


## เมืองที่ปลดปล่อยแล้ว: ฟื้น HP + ร้านฝ่ายของเมือง + Freeport Exchange
## สวมของที่มีตราฝ่ายตรงข้าม = ยามไม่ให้เข้า (ใช้ได้แค่ Exchange ที่ประตูเมือง)
func _visit_free_town(player: PlayerStats, town: Dictionary) -> void:
	var fac: String = town.get("faction", "")
	if player.barred_from(fac):
		await _dialogs.message("%s guards stop you at the gate: \"We don't let that mark in here.\"\n(Take off gear with the %s mark to enter.)" %
			[town.name, "Syndicate" if fac == "concord" else "Concord"])
		if await _dialogs.choose("A Freeport trader waves from outside the wall.", ["Visit the Freeport Exchange", "Leave"]) == 0:
			await _shops.visit_exchange(player)
		return
	var healed := player.heal(roundi(player.max_hp() * 0.3))
	player.fatigue = 0
	await _dialogs.message("The people of %s cheer for you! (+%d HP, fatigue gone)" % [town.name, healed])
	while true:
		var opts: Array = []
		var acts: Array = []
		if fac != "":
			opts.append(FactionShop.SHOP_NAMES[fac])
			acts.append(fac)
			opts.append(Overclock.VENUES[fac])
			acts.append("fabricator")
		opts.append(FactionShop.SHOP_NAMES.freeport)
		acts.append("freeport")
		opts.append("Leave")
		var pick := await _dialogs.choose("%s (%s)" % [town.name, EventData.FACTION_NAMES.get(fac, "Free town")], opts)
		if pick >= acts.size():
			return
		if acts[pick] == "freeport":
			await _shops.visit_exchange(player)
		elif acts[pick] == "fabricator":
			await _shops.visit_fabricator(player, fac)
		else:
			await _shops.visit_faction_shop(player, acts[pick])
		_state.notify()


## เอาผู้คุมของเมืองที่ปลดปล่อยแล้วออก (หลังโหลดเซฟ)
func refresh_town_guards() -> void:
	for cell in _state.player.towns:
		if _town_guards.has(cell):
			_town_guards[cell].queue_free()
			_town_guards.erase(cell)


## มอนสเตอร์ผู้คุมยืนเฝ้าเมือง
func _build_town_guards() -> void:
	for cell in GameData.stage_towns(_board.stage):
		var m: Dictionary = GameData.MONSTERS[GameData.TOWNS[cell].guard]
		var s := MonsterSprite3D.make(m)
		s.position = Board.tile_pos(cell) + Vector3(0, 0, -0.15)
		add_child(s)
		_town_guards[cell] = s
