class_name PlanetCases
## กติกาของเคสบนดาว (logic ล้วน): รับเคส → ทำเป้าหมายให้ครบ → กลับไปหาคนให้เคส → รับรางวัล
## สถานะเก็บใน ShipState.cases: {id: {"on": กำลังทำ, "got": [เป้าหมายที่ทำแล้ว], "day": วันที่จบล่าสุด, "times": จบกี่ครั้ง}}
## เคสแต่ละชนิดดูที่ PlanetData.KINDS · id = "ดาว.พื้นที่"


static func _of(ship: ShipState, id: String) -> Dictionary:
	return ship.cases.get_or_add(id, {"on": false, "got": [], "day": 0, "times": 0})


## "new" = รับได้ · "active" = กำลังทำ · "ready" = ครบแล้ว กลับไปรับรางวัล · "done" = จบแล้ว ยังไม่มีเคสใหม่
static func status(ship: ShipState, id: String, day: int) -> String:
	if not ship.cases.has(id):
		return "new"
	var c: Dictionary = ship.cases[id]
	if c.on:
		return "ready" if c.got.size() >= int(PlanetData.case_data(id).n) else "active"
	return "new" if c.times == 0 or day - int(c.day) >= PlanetData.CASE_DAYS else "done"


static func start(ship: ShipState, id: String) -> void:
	var c := _of(ship, id)
	c.on = true
	c.got = []


static func got(ship: ShipState, id: String) -> Array:
	return ship.cases[id].got if ship.cases.has(id) else []


## ลำดับเปิดเครื่องที่ถูกต้องของเคส repair (เปลี่ยนทุกครั้งที่ทำซ้ำ)
static func order(ship: ShipState, id: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + int(ship.cases.get(id, {}).get("times", 0)) * 7919
	var out := range(int(PlanetData.case_data(id).n))
	for i in range(out.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t: int = out[i]
		out[i] = out[k]
		out[k] = t
	return out


## คำขอของคนให้เคส (เคส repair เติมลำดับให้)
static func ask_text(ship: ShipState, id: String) -> String:
	var d := PlanetData.case_data(id)
	if d.kind != "repair":
		return d.ask
	return d.ask % ", ".join(order(ship, id).map(func(i: int) -> String: return d.names[i]))


## ทำเป้าหมายที่ i · คืน "ok" / "wrong" (repair ผิดลำดับ เริ่มใหม่) / "" (ไม่ได้ทำเคสนี้ หรือทำไปแล้ว)
static func mark(ship: ShipState, id: String, i: int, day: int) -> String:
	if status(ship, id, day) != "active":
		return ""
	var c: Dictionary = ship.cases[id]
	if c.got.has(i):
		return ""
	if PlanetData.case_data(id).kind == "repair" and order(ship, id)[c.got.size()] != i:
		c.got = []
		return "wrong"
	c.got.append(i)
	return "ok"


## ออกจากดาวกลางทาง: คนที่พามาด้วยกลับไปที่เดิม
static func leave(ship: ShipState, planet: String) -> void:
	for id: String in PlanetData.cases(planet):
		if ship.cases.has(id) and PlanetData.case_data(id).kind == "escort":
			ship.cases[id].got = []


## จบเคส: จ่ายรางวัล คืน {"gold", "scrap", "exp", "ups", "item", "gear", "bonus": {...}} (ยังไม่ครบ = ว่าง)
## rng ใช้สุ่มอุปกรณ์และโมดูล
static func finish(ship: ShipState, p: PlayerStats, id: String, day: int, rng: RandomNumberGenerator) -> Dictionary:
	if status(ship, id, day) != "ready":
		return {}
	var d := PlanetData.case_data(id)
	var c: Dictionary = ship.cases[id]
	var first: bool = c.times == 0
	var k := 1.0 if first else PlanetData.REPEAT
	c.on = false
	c.got = []
	c.day = day
	c.times += 1
	var out := {"gold": roundi(d.gold * k * p.gold_mult()), "scrap": ship.add_scrap(roundi(d.scrap * k)), "exp": roundi(d.exp * k), "ups": 0, "item": "", "gear": "", "bonus": {}}
	p.gold += out.gold
	if first and d.has("item") and p.add_item(d.item):
		out.item = d.item
	if first and d.get("gear", false):
		out.gear = ItemDB.random_drop(rng)
	var planet := id.get_slice(".", 0)
	if first and cleared(ship, planet) == PlanetData.cases(planet).size():
		var b := {"gold": roundi(PlanetData.PLANET_BONUS.gold * p.gold_mult()), "scrap": ship.add_scrap(PlanetData.PLANET_BONUS.scrap), "module": ""}
		p.gold += b.gold
		var left := ship.missing_modules()
		if not left.is_empty():
			b.module = left[rng.randi_range(0, left.size() - 1)]
			ship.add_module(b.module)
		out.bonus = b
	out.ups = p.gain_exp(out.exp)
	return out


## ดาวนี้เคยจบไปแล้วกี่เคส
static func cleared(ship: ShipState, planet: String) -> int:
	return PlanetData.cases(planet).keys().filter(func(id: String) -> bool: return int(ship.cases.get(id, {}).get("times", 0)) > 0).size()


## ข้อความความคืบหน้าสั้น ๆ
static func goal_text(ship: ShipState, id: String, day: int) -> String:
	var d := PlanetData.case_data(id)
	if status(ship, id, day) == "ready":
		return "Return to %s" % d.giver if d.kind != "escort" else "Bring %s to %s" % [d.who, d.giver]
	var n := "%d / %d" % [got(ship, id).size(), d.n]
	match d.kind:
		"hunt":
			return "Defeat the %ss  %s" % [d.foe, n]
		"collect":
			return "Find: %s  %s" % [d.what, n]
		"repair":
			return "Switch on: %s" % " > ".join(order(ship, id).map(func(i: int) -> String: return d.names[i] if not got(ship, id).has(i) else "(%s)" % d.names[i]))
		"escort":
			return "Find %s" % d.who
	return "Defeat the %s" % d.foe


## ข้อมูลเซฟ -> สถานะที่ใช้ได้ (ทิ้งเคสที่ไม่รู้จัก)
static func clean(raw: Dictionary) -> Dictionary:
	var out := {}
	for id: String in raw:
		if not PlanetData.has_case(id) or not raw[id] is Dictionary:
			continue
		var r: Dictionary = raw[id]
		var n := int(PlanetData.case_data(id).n)
		var list: Array = []
		for i in r.get("got", []):
			if int(i) >= 0 and int(i) < n and not list.has(int(i)):
				list.append(int(i))
		out[id] = {"on": bool(r.get("on", false)), "got": list, "day": int(r.get("day", 0)), "times": maxi(0, int(r.get("times", 0)))}
	return out
