extends SceneTree
## Unit test ของแผนที่อวกาศและการต่อสู้ยาน:  Godot --headless --path . --script res://tests/space_tests.gd

var _passed := 0
var _failed := 0


func _init() -> void:
	_data()
	_state()
	_engine()
	_boss_and_captains()
	_results()
	_save()
	_wreck()
	_map()
	_lanes()
	print("\nSpace tests: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL %s" % what)


func _icon(id: String) -> bool:
	return ResourceLoader.exists("res://ui/icons/%s.png" % id)


func _data() -> void:
	print("- data")
	for id: String in SpaceData.PLACES:
		var d: Dictionary = SpaceData.PLACES[id]
		check(_icon(d.icon), "place %s has an icon" % id)
		check(SpaceKit.PLANETS.has(id) or ResourceLoader.exists(SpaceKit.ART % id), "place %s has art" % id)
		check(absf(d.pos.x) < SpaceData.HALF.x and absf(d.pos.y) < SpaceData.HALF.y, "place %s is on the map" % id)
		for other: String in SpaceData.PLACES:
			if other != id:
				check(d.pos.distance_to(SpaceData.PLACES[other].pos) > (d.size + SpaceData.PLACES[other].size) * 0.5 + StarMap.DOCK_RANGE * 2.0, "%s and %s don't overlap" % [id, other])
	for stage: String in GameData.STAGES:
		var place: String = SpaceData.STAGE_PLACE.get(stage, "")
		check(SpaceData.PLACES.has(place) and SpaceData.PLACES[place].get("stage", "") == stage, "stage %s can be landed on" % stage)
	for id: String in SpaceData.ENEMIES:
		var e: Dictionary = SpaceData.ENEMIES[id]
		check(ResourceLoader.exists(SpaceKit.ART % e.art) and ResourceLoader.exists(SpaceKit.ART % (e.art + "_map")) and ShipStage.SPOTS.has(e.art), "%s has art" % id)
		for w: String in e.plan:
			check(_icon("ship_" + w) and (w == "charge" or e.power.has(w)), "%s can use %s" % [id, w])
		check(not e.plan.has("charge") or e.power.has("main_gun"), "%s: charging leads to a main gun" % id)
	for z in [1, 2, 3]:
		check(not SpaceData.enemies_in(z).is_empty() and SpaceData.ZONES.has(z), "zone %d has enemies and a name" % z)
	for job: String in GameData.JOBS:
		check(SpaceData.CAPTAIN.has(job), "%s has a captain skill" % job)
	for id: String in SpaceData.PARTS.keys() + SpaceData.DEFENSES.keys() + SpaceData.TARGETS.keys():
		check(_icon("ship_" + id), "%s has an icon" % id)
	check(SpaceData.MINE_GAIN.size() == SpaceData.MINE_RISK.size(), "every mine level has a gain and a risk")
	for part: String in SpaceData.PARTS:
		for lv in range(1, SpaceData.MAX_LEVEL):
			check(SpaceData.effect_text(part, lv) != SpaceData.effect_text(part, lv + 1), "%s Lv %d is an improvement" % [part, lv + 1])


func _state() -> void:
	print("- ship state")
	var s := ShipState.new()
	var p := PlayerStats.new()
	check(s.hull == s.max_hull() and s.look() == 1, "a new ship is whole")
	p.gold = 0
	check(s.why_not("hull", p.gold) != "" and not s.upgrade("hull", p), "no Gold, no upgrade")
	p.gold = 1000
	check(s.why_not("hull", p.gold) == "Not enough Salvage", "upgrades need Salvage")
	s.scrap = 1000
	var hull := s.max_hull()
	check(s.upgrade("hull", p) and s.max_hull() > hull and s.hull == s.max_hull() and p.gold == 1000 - SpaceData.upgrade_cost(1).gold, "upgrading the hull")
	check(s.upgrade("missile", p) and s.stats().power.missile > 0, "installing torpedoes")
	p.gold = 99999
	s.scrap = 99999
	for part: String in SpaceData.PARTS:
		while s.upgrade(part, p):
			pass
		check(s.levels[part] == SpaceData.MAX_LEVEL, "%s stops at the top level" % part)
	check(s.look() == 3, "a full upgrade changes the ship")
	s.hull -= 40
	p.gold = 10
	check(s.buy_repair(p) == 20 and p.gold == 0, "partial repair")
	p.gold = 500
	s.buy_repair(p)
	check(s.hull == s.max_hull() and s.repair_cost() == 0 and p.gold == 490, "full repair")
	for id: String in ["crane", "mirror", "targeting"]:
		check(s.add_module(id), "module %s" % id)
	check(not s.add_module("crane") and s.modules.size() == 2 and s.module_bag == ["targeting"], "two slots, the rest in the bag")
	check(s.add_scrap(10) == 15, "the crane finds more Salvage")
	s.toggle_module("targeting")
	check(s.modules == ["mirror", "targeting"] and s.module_bag == ["crane"], "fitting a third swaps the first out")
	check(not s.missing_modules().has("crane") and not s.missing_modules().has("regent_core") and s.missing_modules().has(s.stock_module(3)), "the dock sells what you don't have")
	check(s.can_do("palewick", 3), "mine: first time")
	s.done.palewick = 3
	check(not s.can_do("palewick", 3) and s.can_do("palewick", 4) and not s.can_do("palewick", 5, 3), "mine: once a day")


func _config(enemy: String, lv := 1, job := "Vanguard", seed_value := 1, modules: Array = []) -> Dictionary:
	var s := ShipState.new()
	for part: String in s.levels:
		s.levels[part] = lv
	s.modules.assign(modules)
	s.hull = s.max_hull()
	var p := PlayerStats.new()
	p.job = job
	return s.battle_config(p, enemy, seed_value)


func _act(s: Dictionary, a: Dictionary) -> Dictionary:
	var r := ShipBattle.apply(s, a)
	check(r.error == "", "action %s: %s" % [a, r.error])
	return r.state


func _engine() -> void:
	print("- battle rules")
	var s := ShipBattle.create(_config("Redline Cutter"))
	check(ShipBattle.phase(s) == "act" and s.round == 1 and s.next != "", "you act first and know what comes next")
	var before := s.duplicate(true)
	var a := ShipBattle.apply(s, {"type": "fire", "weapon": "beam", "target": "hull", "energy": 1})
	check(s == before, "apply never changes the old state")
	check(a.state == ShipBattle.apply(s, {"type": "fire", "weapon": "beam", "target": "hull", "energy": 1}).state, "same seed, same result")
	check(a.state.units[0].energy == s.units[0].energy - 2, "the beam and the boost both cost Energy")
	check(ShipBattle.phase(a.state) == "defend", "then the enemy fires")
	for bad: Dictionary in [{"type": "defend", "defense": "brace"}, {"type": "fire", "weapon": "beam", "energy": 99}, {"type": "fire", "weapon": "cannon", "target": "nose"},
			{"type": "captain"}, {"type": "repair"}, {"type": "dance"}, {"type": "fire", "weapon": "cannon", "energy": -1}]:
		check(ShipBattle.apply(s, bad).error != "", "refused: %s" % bad)
	check(ShipBattle.apply(a.state, {"type": "reroute"}).error != "", "can't act while under fire")
	s.pending = "beam"
	check(ShipBattle.apply(s, {"type": "defend", "defense": "flak"}).error != "", "flak can't stop a beam")
	s.pending = ""
	check(ShipBattle.defense_chance(s, "brace", "beam") > ShipBattle.defense_chance(s, "evade", "beam"), "shields are best against beams")
	check(ShipBattle.defense_chance(s, "evade", "cannon") > ShipBattle.defense_chance(s, "evade", "beam"), "evading is best against cannons")
	check(ShipBattle.defense_chance(s, "flak", "missile") > ShipBattle.defense_chance(s, "flak", "cannon"), "flak is best against torpedoes")
	var t := {"shield": 20, "armor": 2}
	check(ShipBattle.split(t, "beam", 20.0).shield == 20 and ShipBattle.split(t, "beam", 20.0).hull > 0, "beams melt a shield and carry over")
	check(ShipBattle.split(t, "cannon", 20.0).shield < 20 and ShipBattle.split(t, "cannon", 20.0).hull == 0, "cannons scratch a shield")
	check(ShipBattle.split(t, "cannon", 20.0, true) == {"shield": 0, "hull": 18}, "piercing skips the shield, plating still helps")
	check(ShipBattle.fire_chance(s, 0, "cannon", "guns") < ShipBattle.fire_chance(s, 0, "cannon"), "aiming at a part is harder")
	# ชิ้นส่วน
	var b := ShipBattle.create(_config("Siege Barge", 3))
	b.units[1].shield = 0
	b.units[1].parts.guns = 1
	b.next = "charge"
	b.charged = true
	var tries := 0
	while not b.units[1].broken.has("guns") and tries < 30:
		tries += 1
		b.rng_state += 17
		var r: Dictionary = ShipBattle.apply(b, {"type": "fire", "weapon": "cannon", "target": "guns"}).state
		if r.units[1].broken.has("guns"):
			b = r
	check(b.units[1].broken.has("guns") and not b.charged and b.log.any(func(e: Dictionary) -> bool: return e.t == "break"), "breaking the guns stops the main gun")
	check(ShipBattle.raw_damage(b, 1, "missile", 4) < ShipBattle.raw_damage(ShipBattle.create(_config("Siege Barge", 3)), 1, "missile", 4), "broken guns hit weaker")
	check(ShipBattle.flee_chance(b) < 1.0, "engines still run")
	b.units[1].broken.append("engine")
	check(ShipBattle.flee_chance(b) == 1.0, "no engines, no chase")
	# ลอบยิงก่อน
	var c := _config("Redline Cutter")
	c.ambush = true
	var am := ShipBattle.create(c)
	check(am.units[1].shield < am.units[1].max_shield and am.stunned, "ambush: half shield and stunned")
	am = _act(am, {"type": "reroute"})
	check(am.pending == "" and am.round == 2, "ambush: it loses its first turn")
	# พลังงานจากการตักแก๊ส
	var g := _config("Scrap Skiff", 3)
	g.ship.charge = 3
	check(ShipBattle.create(g).units[0].energy == mini(ShipBattle.START_ENERGY + 3, SpaceData.stats(g.ship.levels).energy), "skimmed fuel adds starting Energy")
	check(ShipBattle.create(_config("Scrap Skiff", 3, "Vanguard", 1, ["overcharger"])).units[0].energy == 5, "Overcharger starts full")
	# เล่นจนจบทุกศัตรู ค่าต้องไม่หลุดกรอบ
	for enemy: String in SpaceData.ENEMIES:
		for lv: int in [1, 3, 5]:
			var x := ShipBattle.create(_config(enemy, lv, GameData.JOBS.keys()[lv % GameData.JOBS.size()], lv * 31, ["mirror", "auto_repair"]))
			var ok := true
			for i in 200:
				if ShipBattle.phase(x) == "over":
					break
				var r := ShipBattle.apply(x, ShipAi.choose(x))
				ok = ok and r.error == ""
				x = r.state
				for u: Dictionary in x.units:
					ok = ok and u.hull >= 0 and u.hull <= u.max_hull and u.shield >= 0 and u.shield <= u.max_shield
				ok = ok and x.units[0].energy >= 0 and x.units[0].energy <= x.units[0].max_energy and x.overdrive <= ShipBattle.OVERDRIVE_MAX
			check(ok and x.result != "", "%s at Lv %d plays to the end" % [enemy, lv])
			for e: Dictionary in x.log:
				ShipBattleUI.event_text(e, ["A", "B"])


func _boss_and_captains() -> void:
	print("- boss, captains")
	var s := ShipBattle.create(_config(SpaceData.BOSS, 5))
	check(ShipBattle.flee_chance(s) == 0.0 and ShipBattle.apply(s, {"type": "flee"}).error != "", "no escape from the boss")
	s.units[1].shield = 0
	s.units[1].hull = roundi(s.units[1].max_hull * 0.5) + 1
	s.overdrive = 100
	s = _act(s, {"type": "captain", "target": "hull"})
	check(s.second and s.units[1].shield > 0, "the boss restores its shield at half hull")
	for job: String in SpaceData.CAPTAIN:
		var c := ShipBattle.create(_config("Siege Barge", 3, job))
		c.overdrive = 100
		c.units[0].hull = 40
		var hull: int = c.units[1].hull
		var r := _act(c, {"type": "captain", "target": "guns"})
		check(r.overdrive < 100, "%s: uses the gauge" % job)
		match job:
			"Engineer":
				check(r.units[0].hull > 40 and r.units[0].shield == r.units[0].max_shield, "Engineer repairs")
			"Psion":
				check(r.pending == "" and r.units[0].energy == r.units[0].max_energy, "Psion stuns")
			"Marksman":
				check(r.units[1].broken.has("guns"), "Marksman breaks what they aim at")
			"Infiltrator":
				check(r.stolen > 0 and r.units[1].broken.size() == 1, "Infiltrator steals and sabotages")
			"Onyx":
				check(r.units[1].hull < hull and r.units[1].shield < r.units[1].max_shield, "Onyx shorts the shield and hits the hull")
			"Argent":
				check(r.units[1].hull < hull and r.units[1].parts.guns < c.units[1].parts.guns and r.units[1].shield == r.units[1].max_shield, "Argent cuts the part and the hull around the shield")
			_:
				check(r.units[1].hull < hull and r.units[1].shield == r.units[1].max_shield, "Vanguard goes through the shield")


func _final(s: ShipState, p: PlayerStats, enemy: String, result: String) -> Dictionary:
	var f := ShipBattle.create(s.battle_config(p, enemy, 3))
	f.result = result
	f.units[0].hull = 20
	return f


func _results() -> void:
	print("- results")
	var s := ShipState.new()
	var p := PlayerStats.new()
	p.gold = 100
	s.charge = 3
	var got := s.apply_result(p, _final(s, p, "Scrap Skiff", "win"))
	check(got.gold > 0 and p.gold == 100 + got.gold and s.scrap == got.scrap and s.hull == 20 and s.charge == 0, "winning pays")
	var gold := p.gold
	var scrap := s.scrap
	check(s.apply_result(p, _final(s, p, "Scrap Skiff", "run")).is_empty() and p.gold == gold, "running pays nothing")
	got = s.apply_result(p, _final(s, p, "Scrap Skiff", "lose"))
	check(p.gold == gold - got.lost_gold and s.scrap == scrap - got.lost_scrap and s.hull == ceili(s.max_hull() * 0.5), "losing costs a tow")
	got = s.apply_result(p, _final(s, p, SpaceData.BOSS, "win"))
	check(got.module == "regent_core" and s.beaten == [SpaceData.BOSS], "the boss drops its core")
	var again := s.apply_result(p, _final(s, p, SpaceData.BOSS, "win"))
	check(again.module == "" and again.gold < got.gold and s.beaten.size() == 1, "a rematch pays less")


func _save() -> void:
	print("- save")
	var g := GameState.new()
	g.ship.levels.beam = 4
	g.ship.scrap = 33
	g.ship.add_module("mirror")
	g.ship.done.brume = 6
	g.ship.flying = true
	g.ship.pos = Vector2(12.5, -3)
	g.ship.hull = 41
	var h := GameState.new()
	check(SaveGame.apply(h, JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))), "loads")
	check(h.ship.to_dict() == g.ship.to_dict(), "the ship survives a save")
	var old := SaveGame.to_dict(g)
	old.erase("ship")
	check(SaveGame.apply(h, old) and h.ship.to_dict() == ShipState.new().to_dict(), "older saves get a new ship")
	h.ship.from_dict({"levels": {"hull": 99, "laser": 3}, "modules": ["nope", "mirror", "crane", "breaker"], "hull": 9999, "beaten": ["nobody"]})
	check(h.ship.levels.hull == SpaceData.MAX_LEVEL and not h.ship.levels.has("laser") and h.ship.modules == ["mirror", "crane"] and h.ship.hull == h.ship.max_hull() and h.ship.beaten.is_empty(), "broken data is cleaned up")


func _wreck() -> void:
	print("- the Quiet Star")
	var hall := WreckHall.new()
	for id: String in WreckHall.STATIONS: # ที่ยืนของทุกจุดต้องไม่ทับของ อยู่ในระยะใช้งาน และเดินจากทางเดินกลางไปถึง
		var s: Dictionary = WreckHall.STATIONS[id]
		var clear := true
		for i in 21:
			clear = clear and not hall._solid(Vector2(s.stand.x, lerpf(WalkRoom.LANE, s.stand.y, i / 20.0)))
		check(clear and s.at.distance_to(s.stand) < s.reach, "wreck: %s can be reached" % id)
		check(WreckVisit.INFO.has(id) and _icon(WreckVisit.INFO[id][0]), "wreck: %s has an icon" % id)
	var lane := true
	for i in 181:
		lane = lane and not hall._solid(Vector2(-18.0 + i * 0.2, WalkRoom.LANE))
	check(lane, "wreck: nothing blocks the walkway")
	check(not hall.stations().has("core"), "wreck: the vault is shut without power")
	hall._since = 5.0
	check(hall.stations().has("core") and hall._power(-19.0) == 1.0, "wreck: power opens the vault and lights the whole hall")
	hall.used["core"] = true
	check(not hall.stations().has("core"), "wreck: used places lose their icon")
	hall.free()
	for id: String in WreckVisit.SPOTS:
		check(WreckHall.STATIONS.has(id) and WreckVisit.HINTS.has(id) and WreckVisit.FOUND.has(id), "wreck: %s can hide the power cell" % id)


func _map() -> void:
	print("- star map")
	for seed_value in [1, 2, 3]:
		var ship := ShipState.new()
		ship.pos = SpaceData.PLACES.ashara.pos + Vector2(0, 6.6)
		var m := StarMap.new()
		root.add_child(m)
		m.build(ship, seed_value)
		check(m.foes.size() == StarMap.FOES, "enemies on patrol")
		var ok := true
		for f in m.foes:
			ok = ok and SpaceData.ENEMIES[f.id].zone == SpaceData.zone_at(f.home) and f.home.distance_to(ship.pos) > 8.0
		check(ok, "enemies belong to their zone and don't start on top of you")
		for id: String in SpaceData.PLACES: # บินอัตโนมัติไปได้ทุกที่ ไม่ติดหิน
			m.goal = id
			var t := 0.0
			while m.near() != id and t < 40.0:
				m.steer(Vector2.ZERO, false, false, 0.05)
				t += 0.05
			check(m.near() == id, "map %d: autopilot reaches %s (%.0f s)" % [seed_value, id, t])
		m.warp(Vector2(SpaceData.HALF.x - 1, 0))
		for i in 60:
			m.steer(Vector2.RIGHT, true, false, 0.05)
		check(m.pos().x <= SpaceData.HALF.x, "the map has an edge")
		m.queue_free()


func _lanes() -> void:
	print("- dice lanes")
	var all := SpaceLanes.nodes()
	check(all.size() > 50, "the lanes have enough stops (%d)" % all.size())
	var ok := {"links": true, "gap": true, "clear": true, "edge": true, "ends": true, "paths": true}
	for i in all.size():
		ok.links = ok.links and all[i].links.size() >= 2
		ok.edge = ok.edge and absf(all[i].pos.x) < SpaceData.HALF.x and absf(all[i].pos.y) < SpaceData.HALF.y
		for j in i:
			ok.gap = ok.gap and all[i].pos.distance_to(all[j].pos) > 1.9
		for n: int in all[i].links:
			ok.links = ok.links and all[n].links.has(i)
			var line := SpaceLanes.path(i, n)
			ok.paths = ok.paths and line[0].distance_to(all[i].pos) < 0.05 and line[-1].distance_to(all[n].pos) < 0.05
		if all[i].place == "":
			for id: String in SpaceData.PLACES:
				ok.clear = ok.clear and all[i].pos.distance_to(SpaceData.PLACES[id].pos) > SpaceData.PLACES[id].size * 0.5 + 0.9
	check(ok.links, "every stop has a way in and out, both ways")
	check(ok.gap, "stops don't sit on top of each other")
	check(ok.clear, "stops aren't hidden behind planets")
	check(ok.edge, "stops are on the map")
	check(ok.paths, "the drawn line joins its two stops")
	for id: String in SpaceData.PLACES:
		var at := SpaceLanes.place_node(id)
		check(all[at].place == id and SpaceLanes.nearest(all[at].pos) == at, "%s has a dock" % id)
		check(SpaceLanes.steps_to(SpaceLanes.place_node("ashara"), id) >= 0, "%s can be reached from home" % id)
		check(SpaceLanes.dock(id).distance_to(SpaceData.PLACES[id].pos) < SpaceData.PLACES[id].size * 0.5 + StarMap.DOCK_RANGE, "%s: you can also dock by hand there" % id)
		for n: int in all[at].links:
			var to := SpaceLanes.ahead(at, n)
			check(to.place != id and to.steps >= 2 and SpaceLanes.steps_to(at, to.place) <= to.steps, "%s: the sign to %s is right" % [id, to.place])
	for steps in range(1, 13):
		var stops := SpaceLanes.ends(0, -1, steps)
		ok.ends = ok.ends and not stops.is_empty()
	check(ok.ends, "every roll has a place to stop")
	check(SpaceLanes.ends(0, -1, 1).size() == all[0].links.size(), "one step reaches the next stops only")
	for kind: String in LaneEvents.KINDS:
		check(_icon(LaneEvents.KINDS[kind].icon) and LaneEvents.KINDS[kind].weight.size() == 3, "event %s has an icon and a weight per zone" % kind)
	for zone in [1, 2, 3]:
		var seen := {}
		var last := ""
		var repeat := false
		for i in 400:
			var kind := LaneEvents.pick(zone, last, (i * 37 % 400) / 400.0)
			repeat = repeat or kind == last
			seen[kind] = true
			last = kind
		check(seen.size() == LaneEvents.KINDS.size() and not repeat, "zone %d: every event can come up, never twice in a row" % zone)
	var s := ShipState.new()
	check(s.travel == "", "a new ship asks how to travel")
	s.travel = "dice"
	var t := ShipState.new()
	t.from_dict(s.to_dict())
	check(t.travel == "dice", "the way to travel is saved")
	var old := s.to_dict()
	old.erase("travel")
	t.from_dict(old)
	check(t.travel == "", "an older save asks again")
	s.pos = SpaceLanes.dock("anvil")
	var m := StarMap.new()
	root.add_child(m)
	m.build(s, 4)
	m.set_lanes(true)
	var shown := false
	for f in m.foes:
		shown = shown or f.node.visible
	check(m.on_lanes() and not shown, "patrols are hidden on the lanes")
	m.set_lanes(false)
	check(not m.on_lanes() and m.foes[0].node.visible, "and come back when you fly yourself")
	m.queue_free()
