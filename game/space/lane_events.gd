class_name LaneEvents
## เหตุการณ์ของช่องกลางทาง (โหมดทอยเต๋า): สุ่มตอนยานหยุด ไม่บอกล่วงหน้า · ตัวเลขของเหตุการณ์อยู่ที่นี่ทั้งหมด
##   var kind := LaneEvents.pick(zone, last_kind, randf());  await LaneEvents.play(kind, visit, zone)

## weight = น้ำหนักการสุ่มในเขต 1..3
const KINDS := {
	"calm": {"name": "Quiet lane", "icon": "travel", "weight": [2, 1, 1]},
	"drift": {"name": "Drifting cargo", "icon": "salvage", "weight": [5, 4, 4]},
	"hostile": {"name": "Hostile ship", "icon": "skull", "weight": [5, 6, 7]},
	"ore": {"name": "Asteroid field", "icon": "drill", "weight": [3, 3, 3]},
	"distress": {"name": "Distress call", "icon": "log", "weight": [2, 3, 3]},
	"peddler": {"name": "Peddler", "icon": "gold", "weight": [2, 2, 2]},
	"wormhole": {"name": "Wormhole", "icon": "orb", "weight": [1, 2, 2]},
	"flare": {"name": "Solar flare", "icon": "burn", "weight": [1, 2, 2]},
}
const REST := 0.05 # ช่องเงียบ: ลูกเรือซ่อมตัวถังได้กี่ส่วน
const FLARE := 0.07
const ORE_RISK := 0.35
const ORE_HURT := 0.09
const TRAP := 0.4 # สัญญาณขอความช่วยเหลือเป็นกับดัก
const KIT_PRICE := 22


## roll = 0..1 · ไม่ออกซ้ำกับครั้งก่อน
static func pick(zone: int, last: String, roll: float) -> String:
	var pool := KINDS.keys().filter(func(k: String) -> bool: return k != last)
	var sum := 0
	for k: String in pool:
		sum += KINDS[k].weight[zone - 1]
	var left := roll * sum
	for k: String in pool:
		left -= KINDS[k].weight[zone - 1]
		if left < 0.0:
			return k
	return pool[-1]


static func toll(zone: int) -> int:
	return 18 * zone


static func slip_chance(engine: int) -> float:
	return minf(0.3 + 0.08 * engine, 0.75)


static func play(kind: String, v: SpaceVisit, zone: int) -> void:
	var ship := v.state.ship
	var player := v.state.player
	var dialogs := v.dialogs
	match kind:
		"calm":
			var got := ship.repair(ceili(ship.max_hull() * REST))
			v.toast("The crew patches the hull: +%d" % got if got > 0 else "All quiet out here.", UiKit.GOOD)
		"drift":
			var roll := randf()
			if roll < 0.55:
				v.gain("scrap", randi_range(2, 4) + 2 * zone)
			elif roll < 0.88:
				v.gain("gold", randi_range(10, 18) * zone)
			else:
				v.gain("kit", 1)
		"flare":
			var hurt := mini(ceili(ship.max_hull() * FLARE), ship.hull - 1)
			ship.hull -= hurt
			ship.charge = maxi(ship.charge, 1)
			v.toast("-%d hull" % hurt, UiKit.BAD)
			v.toast("The cells soak it up: +1 Energy next battle")
		"hostile":
			await _hostile(v, SpaceData.enemies_in(zone).pick_random(), zone)
		"ore":
			if await dialogs.choose("ASTEROID FIELD\nThere is good ore in here, if you don't mind the rocks.", ["Blast a way through  (+Salvage, %d%% to get hit)" % roundi(ORE_RISK * 100), "Go around"]) == 0:
				var got := ship.add_scrap(randi_range(4, 6) + 3 * zone)
				var text := "You gather %d Salvage." % got
				if randf() < ORE_RISK:
					var hurt := mini(ceili(ship.max_hull() * ORE_HURT), ship.hull - 1)
					ship.hull -= hurt
					text += "\nA boulder clips the wing: -%d hull." % hurt
				await dialogs.message(text)
		"distress":
			if await dialogs.choose("DISTRESS CALL\nA weak voice asks for help. It could be a trap.", ["Answer the call", "Fly on"]) != 0:
				return
			if randf() < TRAP:
				await dialogs.message("The voice was a recording. A ship powers up behind the wreckage!")
				await v.fight(SpaceData.enemies_in(zone).pick_random())
			else:
				var gold := roundi(26 * zone * player.gold_mult())
				player.gold += gold
				await dialogs.message("You tow a stranded crew back to the lane.\nThey thank you with %d Gold." % gold)
		"peddler":
			await _peddler(v, zone)
		"wormhole":
			if await dialogs.choose("WORMHOLE\nIt could spit you out anywhere on the map.", ["Dive in", "Steer clear"]) == 0:
				await v.trip.jump()


static func _hostile(v: SpaceVisit, enemy: String, zone: int) -> void:
	var ship := v.state.ship
	var player := v.state.player
	var price := toll(zone)
	var chance := slip_chance(ship.levels.engine)
	var options := ["Fight", "Slip past  (%d%%)" % roundi(chance * 100)]
	if player.gold >= price:
		options.append("Pay the toll  (%d Gold)" % price)
	match await v.dialogs.choose("%s\nIt blocks the lane and charges its guns." % enemy.to_upper(), options):
		0:
			await v.fight(enemy)
		1:
			if randf() < chance:
				await v.dialogs.message("You cut the lights and drift by. They never saw you.")
			else:
				await v.dialogs.message("They spot your engine glow!")
				await v.fight(enemy)
		2:
			player.gold -= price
			await v.dialogs.message("They take your %d Gold and wave you through." % price)


static func _peddler(v: SpaceVisit, zone: int) -> void:
	var ship := v.state.ship
	var player := v.state.player
	var scrap := 5 * zone
	var cost := 4 * scrap
	while true:
		var fix := ceili(ship.max_hull() * 0.3)
		var goods := [["Repair kit  (%d Gold)" % KIT_PRICE, KIT_PRICE, ship.kits < SpaceData.KITS_MAX, func() -> void: ship.kits += 1],
			["%d Salvage  (%d Gold)" % [scrap, cost], cost, true, func() -> void: ship.scrap += scrap],
			["Patch %d hull  (%d Gold)" % [fix, ceili(fix * 0.4)], ceili(fix * 0.4), ship.hull < ship.max_hull(), func() -> void: ship.repair(fix)]]
		goods = goods.filter(func(g: Array) -> bool: return g[2] and player.gold >= g[1])
		var pick_ := await v.dialogs.choose("PEDDLER\n\"Fell off a freighter, honest.\"\nYou have %d Gold." % player.gold, goods.map(func(g: Array) -> String: return g[0]) + ["Leave"])
		if pick_ >= goods.size():
			return
		player.gold -= goods[pick_][1]
		goods[pick_][3].call()
		v.state.notify()
