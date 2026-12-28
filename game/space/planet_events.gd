class_name PlanetEvents
## เหตุการณ์ของช่องว่างบนดาว (ตอนทอยเต๋าแล้วหยุดพอดี): สุ่มตอนหยุด ไม่บอกล่วงหน้า · ตัวเลขของเหตุการณ์อยู่ที่นี่ทั้งหมด

const KINDS := {
	"calm": {"name": "Quiet ground", "icon": "hp", "weight": 4},
	"find": {"name": "Something shiny", "icon": "gold", "weight": 5},
	"hazard": {"name": "", "icon": "burn", "weight": 3}, # ชื่อตามดาว
	"ambush": {"name": "Ambush", "icon": "skull", "weight": 3},
	"medic": {"name": "Field medic", "icon": "item_medkit", "weight": 2},
}
const HAZARDS := {
	"ashara": ["Sandstorm", "The wind takes the skin off your hands."],
	"palewick": ["Thin ice", "The crust breaks. You climb out soaked and shaking."],
	"brume": ["Lightning", "It hits the ground two steps from you."],
}
const REST := 0.06
const HURT := 0.08
const GOLD := Vector2i(8, 20)
const SCRAP := Vector2i(2, 5)
const MEDIC_HEAL := 0.35
const MEDIC_PRICE := 18


## roll = 0..1 · ไม่ออกซ้ำกับครั้งก่อน
static func pick(last: String, roll: float) -> String:
	var pool := KINDS.keys().filter(func(k: String) -> bool: return k != last)
	var sum := 0
	for k: String in pool:
		sum += KINDS[k].weight
	var left := roll * sum
	for k: String in pool:
		left -= KINDS[k].weight
		if left < 0.0:
			return k
	return pool[-1]


static func title(kind: String, planet: String) -> String:
	return HAZARDS[planet][0] if kind == "hazard" else KINDS[kind].name


## ผลของ calm / find / hazard คืนข้อความสั้น (ambush กับ medic อยู่ที่ planet_visit.gd)
static func apply(kind: String, planet: String, p: PlayerStats, ship: ShipState, rng: RandomNumberGenerator) -> String:
	match kind:
		"calm":
			var got := p.heal(ceili(p.max_hp() * REST))
			return "You catch your breath: +%d HP" % got if got > 0 else "Nothing but wind."
		"find":
			if rng.randf() < 0.5:
				return "+%d Salvage" % ship.add_scrap(rng.randi_range(SCRAP.x, SCRAP.y))
			var gold := roundi(rng.randi_range(GOLD.x, GOLD.y) * p.gold_mult())
			p.gold += gold
			return "+%d Gold" % gold
		"hazard":
			var hurt := mini(ceili(p.max_hp() * HURT), p.hp - 1) # ไม่ทำให้ตาย
			p.hp -= hurt
			return "%s  -%d HP" % [HAZARDS[planet][1], hurt]
	return ""
