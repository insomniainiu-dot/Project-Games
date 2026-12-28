class_name ShipBattle
## ระบบต่อสู้ของยาน — pure: ไม่แตะ UI ไม่แก้ state เดิม สุ่มจาก state.rng_state (config + action เดิม = ผลเดิม)
## แกนเดียวกับ CCBattle (ช่องเช็ค ป้องกันตอนโดนตี) แล้วเพิ่ม: โล่กับตัวถังแยกกัน, พลังงานแทน Focus, เล็งทำลายชิ้นส่วน,
## ศัตรูบอกท่าถัดไปล่วงหน้า, ไม้ตายกัปตันตามอาชีพ (Overdrive)
##
##   var s := ShipBattle.create(ship.battle_config(player, "Scrap Skiff", seed))
##   var r := ShipBattle.apply(s, {"type": "fire", "weapon": "beam", "target": "hull", "energy": 1})   # r.error == "" แล้วใช้ r.state
## ตาเรา ("act"):     fire · reroute (พัก: +พลังงาน +โล่ รับดาเมจครึ่งเดียว) · repair · captain (ต้องมี target) · flee
## ตารับ ("defend"):  {"type": "defend", "defense": "brace"/"evade"/"flak", "energy": n}
## state.result: "" / "win" / "lose" / "run"

const HERO := 0
const FOE := 1
const ENERGY_BONUS := 10 # พลังงาน 1 แต้ม = +% ต่อช่อง
const START_ENERGY := 2
const REROUTE_ENERGY := 2
const REROUTE_SHIELD := 0.35
const REROUTE_MULT := 0.5
const OVERDRIVE_MAX := 100
const MAX_ROUNDS := 40
const CRIT := 1.5


# ================================================================ คำนวณ (UI / AI ใช้ได้)
static func enemy(s: Dictionary) -> Dictionary:
	return SpaceData.ENEMIES[s.config.enemy]


static func phase(s: Dictionary) -> String:
	if s.result != "":
		return "over"
	return "defend" if s.pending != "" else "act"


static func weapons(s: Dictionary) -> Array:
	return ["cannon", "beam", "missile"].filter(func(w: String) -> bool: return s.units[HERO].power.get(w, 0) > 0)


static func has_module(s: Dictionary, id: String) -> bool:
	return s.config.ship.modules.has(id)


## โอกาสต่อช่องเมื่อ who ยิง (0..1)
static func fire_chance(s: Dictionary, who: int, weapon: String, target := "hull", energy := 0) -> float:
	var t: Dictionary = s.units[1 - who]
	var c: float = SpaceData.WEAPONS[weapon].acc + s.units[who].acc - (0 if t.broken.has("engine") else t.evade) + energy * ENERGY_BONUS
	if target != "hull":
		c -= SpaceData.AIM_PENALTY
	return clampf(c, 10, 97) / 100.0


## โอกาสต่อช่องของวิธีรับ (0 = ใช้กับอาวุธนี้ไม่ได้)
static func defense_chance(s: Dictionary, defense: String, weapon: String, energy := 0) -> float:
	var d: Dictionary = SpaceData.DEFENSES[defense]
	if not d.vs.has(weapon):
		return 0.0
	return clampf(d.base + int(s.config.ship.levels[d.per]) * d.step + d.vs[weapon] + energy * ENERGY_BONUS, 5, 95) / 100.0


## แรงดิบเมื่อผ่าน hits ช่อง
static func raw_damage(s: Dictionary, who: int, weapon: String, hits: int) -> float:
	var w: Dictionary = SpaceData.WEAPONS[weapon]
	var raw: float = s.units[who].power[weapon] * w.mult * hits / float(w.checks)
	if weapon == "cannon" and hits >= w.checks:
		raw *= CRIT
	if s.units[who].broken.has("guns"):
		raw *= 0.6
	return raw


## แรงดิบ -> {"shield": โล่ที่หาย, "hull": ตัวถังที่หาย}
static func split(target: Dictionary, weapon: String, raw: float, pierce := false) -> Dictionary:
	if raw <= 0.0:
		return {"shield": 0, "hull": 0}
	var w: Dictionary = SpaceData.WEAPONS[weapon]
	var left := raw
	var lost := 0
	if target.shield > 0 and not pierce:
		var used := minf(raw, target.shield / float(w.vs_shield))
		lost = mini(target.shield, ceili(used * w.vs_shield))
		left = raw - used
	var hull := 0
	if left > 0.5:
		hull = maxi(1, roundi(left * w.vs_hull - target.armor * left / raw))
	return {"shield": lost, "hull": hull}


## ดาเมจรวมที่คาดไว้บนปุ่ม [ต่ำสุด, สูงสุด]
static func preview(s: Dictionary, weapon: String) -> Array:
	var out := []
	for hits: int in [1, SpaceData.WEAPONS[weapon].checks]:
		var d := split(s.units[FOE], weapon, raw_damage(s, HERO, weapon, hits))
		out.append(d.shield + d.hull)
	return out


static func flee_chance(s: Dictionary) -> float:
	if enemy(s).get("boss", false):
		return 0.0
	return 1.0 if s.units[FOE].broken.has("engine") else clampf(0.45 + 0.09 * int(s.config.ship.levels.engine), 0.0, 0.95)


# ================================================================ เริ่ม
static func create(config: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(config.seed)
	var c: Dictionary = config.ship
	var st := SpaceData.stats(c.levels, c.modules)
	var hero := {"name": c.name, "hull": clampi(int(c.hull), 1, st.hull), "max_hull": st.hull, "shield": st.shield, "max_shield": st.shield, "regen": st.regen, "armor": st.armor,
		"evade": st.evade, "acc": st.acc, "power": st.power, "broken": [], "kits": int(c.kits), "max_energy": st.energy, "charge": st.charge,
		"energy": st.energy if c.modules.has("overcharger") else mini(st.energy, START_ENERGY + int(c.get("charge", 0)))}
	var e: Dictionary = SpaceData.ENEMIES[config.enemy]
	var foe := {"name": config.enemy, "hull": e.hull, "max_hull": e.hull, "shield": e.shield, "max_shield": e.shield, "regen": ceili(e.shield * 0.12), "armor": e.armor,
		"evade": e.evade, "acc": e.acc, "power": e.power, "broken": [], "parts": {}}
	for part: String in SpaceData.TARGETS:
		if part != "hull" and not (part == "shield" and e.shield == 0):
			foe.parts[part] = roundi(e.hull * SpaceData.TARGETS[part].hp)
	if config.get("ambush", false):
		@warning_ignore("integer_division")
		foe.shield = foe.shield / 2
	var s := {"config": config.duplicate(true), "units": [hero, foe], "round": 0, "pending": "", "next": "", "charged": false, "guard": false, "stunned": config.get("ambush", false),
		"shorted": false, "overdrive": 0, "second": false, "stolen": 0, "result": "", "log": [], "rng_state": 0}
	s.log.append({"t": "start", "enemy": config.enemy, "ambush": config.get("ambush", false)})
	_new_round(s, rng)
	s.rng_state = rng.state
	return s


static func _new_round(s: Dictionary, rng: RandomNumberGenerator) -> void:
	s.round += 1
	s.guard = false
	s.log.append({"t": "round", "round": s.round})
	var h: Dictionary = s.units[HERO]
	if s.round > 1:
		h.energy = mini(h.max_energy, h.energy + h.charge)
		_shield_up(s, HERO, h.regen)
		if has_module(s, "auto_repair"):
			_repair(s, HERO, ceili(h.max_hull * 0.04), "mites")
		var f: Dictionary = s.units[FOE]
		if s.shorted:
			s.shorted = false
		elif not f.broken.has("shield"):
			_shield_up(s, FOE, f.regen)
	_plan(s, rng)


## ศัตรูเลือกท่าถัดไปแล้วบอกล่วงหน้า
static func _plan(s: Dictionary, rng: RandomNumberGenerator) -> void:
	if s.charged:
		s.next = "main_gun"
	else:
		var plan: Dictionary = enemy(s).plan.duplicate()
		if s.units[FOE].broken.has("guns") or s.round == 1:
			plan.erase("charge")
		elif s.second and plan.has("charge"):
			plan.charge += 1
		s.next = _pick(plan, rng)
	s.log.append({"t": "plan", "skill": s.next})


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in weights:
		total += weights[k]
	var r := rng.randf() * total
	for k: String in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return weights.keys()[-1]


# ================================================================ action
static func apply(state: Dictionary, action: Dictionary) -> Dictionary:
	var err := _check(state, action)
	if err != "":
		return {"state": state, "error": err}
	var s := state.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.state = s.rng_state
	var h: Dictionary = s.units[HERO]
	var spend := int(action.get("energy", 0))
	h.energy -= spend
	if action.type == "defend":
		_defend(s, rng, action.defense, spend)
	else:
		match action.type:
			"fire":
				h.energy -= int(SpaceData.WEAPONS[action.weapon].cost)
				_fire(s, rng, action.weapon, action.get("target", "hull"), spend)
			"reroute":
				s.guard = true
				h.energy = mini(h.max_energy, h.energy + REROUTE_ENERGY)
				s.log.append({"t": "reroute", "unit": HERO})
				_shield_up(s, HERO, ceili(h.max_shield * REROUTE_SHIELD))
			"repair":
				h.kits -= 1
				_repair(s, HERO, ceili(h.max_hull * SpaceData.KIT_HEAL), "kit")
			"captain":
				s.overdrive = 0
				_captain(s, rng, action.get("target", "hull"))
			"flee":
				var ok := rng.randf() < flee_chance(s) + spend * ENERGY_BONUS / 100.0
				s.log.append({"t": "flee", "ok": ok})
				if ok:
					_end(s, "run")
		if s.result == "":
			_foe_turn(s, rng)
	if s.result == "" and s.pending == "":
		if s.round >= MAX_ROUNDS:
			_end(s, "run")
		else:
			_new_round(s, rng)
	s.rng_state = rng.state
	return {"state": s, "error": ""}


static func _check(s: Dictionary, a: Dictionary) -> String:
	var ph := phase(s)
	if ph == "over":
		return "The battle is over"
	if (a.type == "defend") != (ph == "defend"):
		return "Not now"
	var h: Dictionary = s.units[HERO]
	var spend := int(a.get("energy", 0))
	if spend < 0 or spend > h.energy:
		return "Not enough Energy"
	match a.type:
		"defend":
			if not SpaceData.DEFENSES.has(a.defense) or defense_chance(s, a.defense, s.pending) <= 0.0:
				return "That can't stop this attack"
		"fire", "captain":
			var t: String = a.get("target", "hull")
			if t != "hull" and (not s.units[FOE].parts.has(t) or s.units[FOE].broken.has(t)):
				return "Nothing left to aim at there"
			if a.type == "captain":
				return "" if s.overdrive >= OVERDRIVE_MAX else "Overdrive isn't full"
			if not weapons(s).has(a.weapon):
				return "Not installed"
			if spend + int(SpaceData.WEAPONS[a.weapon].cost) > h.energy:
				return "Not enough Energy"
		"repair":
			if h.kits <= 0:
				return "No repair kits left"
			if h.hull >= h.max_hull:
				return "The hull is fine"
		"flee":
			if flee_chance(s) <= 0.0:
				return "You can't escape from this one"
		"reroute":
			pass
		_:
			return "Unknown action"
	return ""


static func _roll(rng: RandomNumberGenerator, n: int, chance: float) -> Array:
	var out := []
	for i in n:
		out.append(1 if rng.randf() < chance else 0)
	return out


static func _count(slots: Array) -> int:
	return slots.count(1)


static func _gain_overdrive(s: Dictionary, amount: float) -> void:
	s.overdrive = mini(OVERDRIVE_MAX, s.overdrive + roundi(amount * (1.6 if has_module(s, "regent_core") else 1.0)))


static func _fire(s: Dictionary, rng: RandomNumberGenerator, weapon: String, target: String, energy: int) -> void:
	var n: int = SpaceData.WEAPONS[weapon].checks
	var c := fire_chance(s, HERO, weapon, target, energy)
	var slots := _roll(rng, n, c)
	var hits := _count(slots)
	s.log.append({"t": "check", "unit": HERO, "skill": weapon, "target": target, "chance": c, "slots": slots, "energy": energy, "perfect": hits == n})
	if hits == 0:
		s.log.append({"t": "miss", "unit": HERO})
		return
	_gain_overdrive(s, 18.0 * hits / n + (6 if hits == n else 0))
	if weapon == "beam" and hits == n:
		s.shorted = true
	_hit(s, FOE, weapon, raw_damage(s, HERO, weapon, hits), target, hits == n)


## ลงดาเมจ: โล่ก่อน แล้วตัวถัง / ชิ้นส่วนที่เล็ง
static func _hit(s: Dictionary, who: int, weapon: String, raw: float, target := "hull", perfect := false, pierce := false) -> int:
	var t: Dictionary = s.units[who]
	var d := split(t, weapon, raw, pierce)
	if d.shield > 0:
		t.shield -= d.shield
		s.log.append({"t": "shield_hit", "unit": who, "amount": d.shield, "shield": t.shield})
	if d.hull <= 0:
		return d.shield
	var hull: int = d.hull
	if target != "hull":
		var bite := float(d.hull) * (1.6 if has_module(s, "breaker") else 1.0) * (2.0 if weapon == "missile" and perfect else 1.0)
		hull = maxi(1, roundi(d.hull * SpaceData.AIM_HULL_SHARE))
		t.parts[target] = maxi(0, t.parts[target] - roundi(bite))
	_hurt(s, who, hull, weapon)
	if s.result == "" and target != "hull" and t.parts[target] <= 0:
		_break(s, target)
	return d.shield + hull


static func _hurt(s: Dictionary, who: int, amount: int, cause: String) -> void:
	var t: Dictionary = s.units[who]
	t.hull = maxi(0, t.hull - amount)
	s.log.append({"t": "hull_hit", "unit": who, "amount": amount, "hull": t.hull, "cause": cause})
	if who == HERO:
		_gain_overdrive(s, 40.0 * amount / t.max_hull)
	if t.hull <= 0:
		_end(s, "win" if who == FOE else "lose")
	elif who == FOE and enemy(s).get("boss", false) and not s.second and t.hull <= t.max_hull * 0.5: # บอสครึ่งหลัง
		s.second = true
		s.log.append({"t": "second"})
		if not t.broken.has("shield"):
			_shield_up(s, FOE, t.max_shield)


static func _break(s: Dictionary, part: String) -> void:
	var t: Dictionary = s.units[FOE]
	t.parts[part] = 0
	t.broken.append(part)
	s.log.append({"t": "break", "part": part})
	s.units[HERO].energy = mini(s.units[HERO].max_energy, s.units[HERO].energy + 1)
	if part == "shield" and t.shield > 0:
		s.log.append({"t": "shield_hit", "unit": FOE, "amount": t.shield, "shield": 0})
		t.shield = 0
	if part == "guns" and (s.charged or s.next == "charge"): # ปืนใหญ่ที่ชาร์จอยู่ดับ
		s.charged = false
		s.next = enemy(s).plan.keys()[0]
		s.log.append({"t": "plan", "skill": s.next})


static func _captain(s: Dictionary, rng: RandomNumberGenerator, target: String) -> void:
	var job: String = s.config.ship.job
	var h: Dictionary = s.units[HERO]
	var gun: float = h.power.cannon
	s.log.append({"t": "captain", "job": job})
	match job:
		"Vanguard":
			_hurt(s, HERO, clampi(ceili(h.max_hull * 0.06), 0, h.hull - 1), "ram")
			_hit(s, FOE, "cannon", gun * 2.6 + h.armor * 2, "hull", false, true)
		"Marksman":
			if target != "hull":
				s.units[FOE].parts[target] = 0
			_hit(s, FOE, "cannon", gun * 2.0, target, true, true)
		"Engineer":
			_repair(s, HERO, ceili(h.max_hull * 0.4), "refit")
			_shield_up(s, HERO, h.max_shield)
		"Psion":
			s.stunned = true
			h.energy = h.max_energy
			s.log.append({"t": "static"})
			_hit(s, FOE, "beam", h.power.beam * 2.2, "hull", true)
		"Onyx":
			var foe: Dictionary = s.units[FOE]
			if foe.shield > 0:
				s.log.append({"t": "shield_hit", "unit": FOE, "amount": foe.shield, "shield": 0})
				foe.shield = 0
			h.energy = mini(h.max_energy, h.energy + 2)
			_hit(s, FOE, "cannon", gun * 1.9, "hull", false, true)
		"Argent": # ขาไปตัดชิ้นส่วนที่เล็ง ขากลับตัดตัวยาน ทั้งสองครั้งอ้อมโล่
			if target != "hull":
				_hit(s, FOE, "cannon", gun * 1.3, target, false, true)
			if s.result == "":
				_hit(s, FOE, "cannon", gun * (1.3 if target != "hull" else 2.4), "hull", false, true)
		_:
			var gold := 15 + 10 * int(enemy(s).zone)
			s.stolen += gold
			s.log.append({"t": "steal", "gold": gold})
			var left: Array = s.units[FOE].parts.keys().filter(func(p: String) -> bool: return not s.units[FOE].broken.has(p))
			var part: String = "hull" if left.is_empty() else left[rng.randi() % left.size()]
			if part != "hull":
				s.units[FOE].parts[part] = 0
			_hit(s, FOE, "cannon", gun * 1.5, part, false, true)


# ================================================================ ตาศัตรู
static func _foe_turn(s: Dictionary, _rng: RandomNumberGenerator) -> void:
	if s.stunned:
		s.stunned = false
		s.log.append({"t": "stunned"})
	elif s.next == "charge":
		s.charged = true
		s.log.append({"t": "charge"})
	else:
		s.charged = false
		s.pending = s.next # รอผู้เล่นเลือกวิธีรับ


static func _defend(s: Dictionary, rng: RandomNumberGenerator, defense: String, energy: int) -> void:
	var weapon: String = s.pending
	s.pending = ""
	var n: int = SpaceData.WEAPONS[weapon].checks
	var c := fire_chance(s, FOE, weapon)
	if defense == "evade": # การหลบมีช่องของตัวเองแล้ว ไม่หักซ้ำ
		c = clampf(c + s.units[HERO].evade / 100.0, 0.1, 0.97)
	var slots := _roll(rng, n, c)
	var hits := _count(slots)
	s.log.append({"t": "check", "unit": FOE, "skill": weapon, "chance": c, "slots": slots, "energy": 0, "perfect": hits == n})
	if hits == 0:
		s.log.append({"t": "miss", "unit": FOE})
		return
	var d: Dictionary = SpaceData.DEFENSES[defense]
	var dc := defense_chance(s, defense, weapon, energy)
	var ds := _roll(rng, d.checks, dc)
	var ok := _count(ds)
	s.log.append({"t": "check", "unit": HERO, "skill": defense, "defense": true, "chance": dc, "slots": ds, "energy": energy, "perfect": ok == int(d.checks)})
	_gain_overdrive(s, 14.0 * ok / int(d.checks))
	var mult := 1.0
	match defense:
		"brace":
			mult = 1.0 - 0.35 * ok
			if ok == int(d.checks):
				s.units[HERO].energy = mini(s.units[HERO].max_energy, s.units[HERO].energy + 1)
		"evade":
			mult = 0.0 if ok > 0 else 1.2
		"flak":
			mult = 1.0 - 0.3 * ok if ok < int(d.checks) else 0.0
	if s.guard:
		mult *= REROUTE_MULT
	var raw := raw_damage(s, FOE, weapon, hits)
	if mult <= 0.0:
		s.log.append({"t": "avoid", "unit": HERO, "how": defense})
	else:
		var dealt := _hit(s, HERO, weapon, raw * mult)
		if weapon == "beam" and enemy(s).has("drain") and s.result == "":
			_repair(s, FOE, ceili(dealt * enemy(s).drain), "drain")
	if defense == "brace" and ok > 0 and has_module(s, "mirror") and s.result == "":
		_hit(s, FOE, weapon, raw * (1.0 - mult) * 0.4)


# ================================================================ ตัวช่วย
static func _shield_up(s: Dictionary, who: int, amount: int) -> void:
	var u: Dictionary = s.units[who]
	var got := mini(amount, u.max_shield - u.shield)
	if got > 0:
		u.shield += got
		s.log.append({"t": "shield_up", "unit": who, "amount": got, "shield": u.shield})


static func _repair(s: Dictionary, who: int, amount: int, cause: String) -> void:
	var u: Dictionary = s.units[who]
	var got := mini(amount, u.max_hull - u.hull)
	if got > 0:
		u.hull += got
		s.log.append({"t": "repair", "unit": who, "amount": got, "hull": u.hull, "cause": cause})


static func _end(s: Dictionary, result: String) -> void:
	if s.result == "":
		s.result = result
		s.pending = ""
		s.log.append({"t": "end", "result": result})
