class_name ShipState
extends RefCounted
## ยานของผู้เล่น (GameState.ship): เลเวลชิ้นส่วน ตัวถัง ชุดซ่อม โมดูล ของที่เก็บได้ และสิ่งที่ทำไปแล้วบนแผนที่อวกาศ

var levels := SpaceData.START_LEVELS.duplicate()
var hull := 0
var kits := 1
var scrap := 0 ## Salvage: เศษเหล็กไว้อัปเกรดยาน
var modules: Array[String] = [] # ที่ติดตั้งอยู่
var module_bag: Array[String] = [] # มีแต่ไม่ได้ติดตั้ง
var charge := 0 # พลังงานจากการตักแก๊ส ใช้ในการต่อสู้ครั้งถัดไป
var done := {} # สถานที่ -> วันที่ทำกิจกรรมล่าสุด
var beaten: Array[String] = [] # บอสที่ชนะแล้ว
var cases := {} # เคสบนดาว ดู PlanetCases
var flying := false # เซฟกลางอวกาศ: กด Continue แล้วกลับมาที่แผนที่
var pos := Vector2.ZERO
var travel := "" # วิธีเดินทางในอวกาศ: "fly" = ขับเอง, "dice" = ทอยเต๋า, "" = ยังไม่เคยเลือก


func _init() -> void:
	hull = max_hull()


func stats() -> Dictionary:
	return SpaceData.stats(levels, modules)


func max_hull() -> int:
	return stats().hull


func speed() -> float:
	return SpaceData.speed(levels.engine)


## รูปร่างยาน 1..3 ตามเลเวลรวม
func look() -> int:
	var sum := 0
	for p: String in levels:
		sum += int(levels[p])
	return 1 if sum < 12 else (2 if sum < 22 else 3)


func repair(amount: int) -> int:
	var before := hull
	hull = clampi(hull + amount, 1, max_hull())
	return hull - before


## ค่าซ่อมเต็มลำที่อู่
func repair_cost() -> int:
	return ceili((max_hull() - hull) * SpaceData.REPAIR_PRICE)


## ซ่อมเท่าที่มีเงินจ่าย คืนตัวถังที่ได้
func buy_repair(p: PlayerStats) -> int:
	var pay := mini(p.gold, repair_cost())
	p.gold -= pay
	return repair(floori(pay / SpaceData.REPAIR_PRICE))


func add_scrap(amount: int) -> int:
	var got := roundi(amount * (1.5 if modules.has("crane") else 1.0))
	scrap += got
	return got


# ================================================================ อัปเกรด
## "" = อัปเกรดได้
func why_not(part: String, gold: int) -> String:
	if levels[part] >= SpaceData.MAX_LEVEL:
		return "Fully upgraded"
	var c := SpaceData.upgrade_cost(levels[part])
	if gold < c.gold:
		return "Not enough Gold"
	return "Not enough Salvage" if scrap < c.scrap else ""


func upgrade(part: String, p: PlayerStats) -> bool:
	if why_not(part, p.gold) != "":
		return false
	var c := SpaceData.upgrade_cost(levels[part])
	p.gold -= c.gold
	scrap -= c.scrap
	var before := max_hull()
	levels[part] += 1
	hull += max_hull() - before
	return true


func add_module(id: String) -> bool:
	if not SpaceData.MODULES.has(id) or modules.has(id) or module_bag.has(id):
		return false
	if modules.size() < SpaceData.MODULE_SLOTS:
		modules.append(id)
	else:
		module_bag.append(id)
	return true


## ติดตั้ง / ถอดโมดูล (เต็มแล้ว = สลับกับตัวแรก)
func toggle_module(id: String) -> void:
	if modules.has(id):
		modules.erase(id)
		module_bag.append(id)
	elif module_bag.has(id):
		module_bag.erase(id)
		if modules.size() >= SpaceData.MODULE_SLOTS:
			module_bag.append(modules.pop_front())
		modules.append(id)


## โมดูลที่ยังไม่มี (ของบอสไม่นับ)
func missing_modules() -> Array:
	return SpaceData.MODULES.keys().filter(func(id: String) -> bool: return id != "regent_core" and not modules.has(id) and not module_bag.has(id))


## โมดูลที่อู่ขายวันนี้ ("" = มีครบแล้ว)
func stock_module(day: int) -> String:
	var left := missing_modules()
	return "" if left.is_empty() else left[(day * 7 + 3) % left.size()]


# ================================================================ กิจกรรมรายวัน
func can_do(place: String, day: int, every := 1) -> bool:
	return not done.has(place) or day - int(done[place]) >= every


# ================================================================ ต่อสู้
func battle_config(p: PlayerStats, enemy: String, seed_value: int, ambush := false) -> Dictionary:
	return {"seed": seed_value, "enemy": enemy, "ambush": ambush, "ship": {"name": "Your ship", "job": p.job, "hull": hull, "kits": kits,
		"levels": levels.duplicate(), "modules": modules.duplicate(), "charge": charge}}


## เขียนผลกลับ คืนของรางวัล {"gold", "scrap", "exp", "module"} (ไม่ชนะ = ว่าง)
func apply_result(p: PlayerStats, final: Dictionary) -> Dictionary:
	hull = maxi(1, final.units[0].hull)
	kits = final.units[0].kits
	charge = 0
	p.gold += int(final.stolen)
	if final.result == "lose":
		var lost := {"lost_gold": roundi(p.gold * SpaceData.TOW_GOLD), "lost_scrap": roundi(scrap * SpaceData.TOW_SCRAP)}
		p.gold -= lost.lost_gold
		scrap -= lost.lost_scrap
		hull = ceili(max_hull() * 0.5)
		return lost
	if final.result != "win":
		return {}
	var e: Dictionary = SpaceData.ENEMIES[final.config.enemy]
	var part := SpaceData.REMATCH if beaten.has(final.config.enemy) else 1.0
	var out := {"gold": roundi(e.gold * p.gold_mult() * part), "scrap": add_scrap(roundi(e.scrap * part)), "exp": e.exp, "module": ""}
	p.gold += out.gold
	if e.get("boss", false) and not beaten.has(final.config.enemy):
		beaten.append(final.config.enemy)
	if e.has("module") and add_module(e.module):
		out.module = e.module
	return out


# ================================================================ เซฟ
func to_dict() -> Dictionary:
	return {"levels": levels.duplicate(), "hull": hull, "kits": kits, "scrap": scrap, "modules": modules.duplicate(), "module_bag": module_bag.duplicate(),
		"charge": charge, "done": done.duplicate(), "cases": cases.duplicate(true), "beaten": beaten.duplicate(), "flying": flying, "pos": [pos.x, pos.y], "travel": travel}


## ข้อมูลจากเซฟ (ไม่มี = ยานใหม่)
func from_dict(d: Dictionary) -> void:
	levels = SpaceData.START_LEVELS.duplicate()
	for part: String in d.get("levels", {}):
		if levels.has(part):
			levels[part] = clampi(int(d.levels[part]), 0, SpaceData.MAX_LEVEL)
	var known := func(id: String) -> bool: return SpaceData.MODULES.has(id)
	modules.assign(d.get("modules", []).filter(known).slice(0, SpaceData.MODULE_SLOTS))
	module_bag.assign(d.get("module_bag", []).filter(func(id: String) -> bool: return known.call(id) and not modules.has(id)))
	hull = clampi(int(d.get("hull", max_hull())), 1, max_hull())
	kits = clampi(int(d.get("kits", 1)), 0, SpaceData.KITS_MAX)
	scrap = maxi(0, int(d.get("scrap", 0)))
	charge = int(d.get("charge", 0))
	done = {}
	for k: String in d.get("done", {}):
		done[k] = int(d.done[k])
	cases = PlanetCases.clean(d.get("cases", {}))
	beaten.assign(d.get("beaten", []).filter(func(id: String) -> bool: return SpaceData.ENEMIES.has(id)))
	flying = bool(d.get("flying", false))
	var at: Array = d.get("pos", [0, 0])
	pos = Vector2(at[0], at[1])
	travel = d.get("travel", "") if d.get("travel", "") in ["fly", "dice"] else ""
