class_name ShipAi
## เล่นแทนผู้เล่นในการต่อสู้ของยาน (ใช้ใน simulation และเทสต์) — เลือกจากค่าคาดหวังง่าย ๆ


static func choose(s: Dictionary) -> Dictionary:
	return _defend(s) if ShipBattle.phase(s) == "defend" else _act(s)


static func _defend(s: Dictionary) -> Dictionary:
	var best := {}
	var low := INF
	for d: String in SpaceData.DEFENSES:
		var c := ShipBattle.defense_chance(s, d, s.pending)
		if c <= 0.0:
			continue
		var mult: float = {"brace": 1.0 - 0.7 * c, "evade": 1.2 * (1.0 - c), "flak": 1.0 - 0.9 * c}[d]
		if mult < low:
			low = mult
			best = {"type": "defend", "defense": d, "energy": 0}
	if s.pending == "main_gun":
		best.energy = mini(2, s.units[0].energy)
	return best


static func _act(s: Dictionary) -> Dictionary:
	var h: Dictionary = s.units[0]
	var f: Dictionary = s.units[1]
	var target := "hull"
	if f.parts.has("guns") and not f.broken.has("guns") and f.shield == 0 and f.hull > f.max_hull * 0.45 and f.max_hull > 90:
		target = "guns"
	if s.overdrive >= ShipBattle.OVERDRIVE_MAX and (s.config.ship.job != "Engineer" or h.hull < h.max_hull * 0.6):
		return {"type": "captain", "target": target}
	if h.kits > 0 and h.hull < h.max_hull * 0.4:
		return {"type": "repair"}
	if s.next == "main_gun" and h.shield < h.max_shield * 0.5:
		return {"type": "reroute"}
	var best := {}
	var top := 0.0
	for w: String in ShipBattle.weapons(s):
		var cost: int = SpaceData.WEAPONS[w].cost
		if cost > h.energy:
			continue
		var n: int = SpaceData.WEAPONS[w].checks
		var c := ShipBattle.fire_chance(s, 0, w, target)
		var d := ShipBattle.split(f, w, ShipBattle.raw_damage(s, 0, w, roundi(n * c)))
		var worth: float = d.hull + d.shield * 0.8 - cost * 1.5
		if worth > top:
			top = worth
			best = {"type": "fire", "weapon": w, "target": target, "energy": 0}
	return best if not best.is_empty() else {"type": "reroute"}
