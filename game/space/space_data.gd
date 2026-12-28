class_name SpaceData
## ข้อมูลของแผนที่อวกาศ: สถานที่ ยานศัตรู อาวุธ ชิ้นส่วนอัปเกรด โมดูล (ตัวเลขสมดุลของยานอยู่ที่นี่ทั้งหมด)
## กติกาต่อสู้: combat/space/ship_battle.gd · ยานของผู้เล่น: game/space/ship_state.gd · ลอง: tools/space_simulate.gd

const MAX_LEVEL := 5
const MODULE_SLOTS := 2
const KITS_MAX := 3
const KIT_PRICE := 30
const KIT_HEAL := 0.35 # ชุดซ่อม 1 ชุดคืนตัวถังกี่ส่วน
const REPAIR_PRICE := 0.5 # Gold ต่อตัวถัง 1 แต้มที่อู่
const START_LEVELS := {"hull": 1, "shield": 1, "reactor": 1, "engine": 1, "cannon": 1, "beam": 1, "missile": 0}

## ชิ้นส่วนของยาน (Lv 0 = ยังไม่ติดตั้ง)
const PARTS := {
	"hull": {"name": "Hull", "desc": "How much damage the ship can take, and how thick its plating is."},
	"shield": {"name": "Shield", "desc": "Soaks damage before the hull and recovers a little every round."},
	"reactor": {"name": "Reactor", "desc": "Energy pays for beams and torpedoes, or makes any check safer."},
	"engine": {"name": "Engine", "desc": "Flies faster on the star map, evades better, escapes more often."},
	"cannon": {"name": "Autocannon", "desc": "Free to fire. Strong against hull, weak against shields."},
	"beam": {"name": "Ion Lance", "desc": "Melts shields, but barely scratches a hull."},
	"missile": {"name": "Torpedoes", "desc": "The biggest hit on a bare hull. Shields stop most of it."},
}

const COST_GOLD := 35
const COST_SCRAP := 5

## อาวุธ: checks = จำนวนช่องเช็ค · acc = % ต่อช่อง · cost = พลังงาน · mult = ตัวคูณแรง · vs_* = ผลต่อโล่/ตัวถัง
const WEAPONS := {
	"cannon": {"name": "Autocannon", "checks": 3, "acc": 72, "cost": 0, "mult": 1.0, "vs_shield": 0.6, "vs_hull": 1.0, "perfect": "All hit: x1.5 damage"},
	"beam": {"name": "Ion Lance", "checks": 2, "acc": 84, "cost": 1, "mult": 1.0, "vs_shield": 2.0, "vs_hull": 0.6, "perfect": "All hit: shields can't recover this round"},
	"missile": {"name": "Torpedoes", "checks": 4, "acc": 66, "cost": 2, "mult": 1.7, "vs_shield": 0.5, "vs_hull": 1.15, "perfect": "All hit: double damage to the targeted part"},
	"main_gun": {"name": "Main Gun", "checks": 2, "acc": 88, "cost": 0, "mult": 2.3, "vs_shield": 1.0, "vs_hull": 1.0, "perfect": ""},
}

## วิธีรับ: vs = % ที่บวกเมื่อเจออาวุธนั้น (ไม่มีคีย์ = ใช้ไม่ได้)
const DEFENSES := {
	"brace": {"name": "Shields Up", "checks": 2, "base": 66, "per": "shield", "step": 3, "vs": {"cannon": 0, "beam": 18, "missile": -16, "main_gun": 6},
		"desc": "Each pass cuts the damage by 35%.\nBest against beams. Both pass: +1 Energy."},
	"evade": {"name": "Evade", "checks": 1, "base": 34, "per": "engine", "step": 5, "vs": {"cannon": 16, "beam": -18, "missile": 0, "main_gun": 4},
		"desc": "Pass: no damage at all. Fail: 20% more.\nBest against cannons."},
	"flak": {"name": "Point Defense", "checks": 3, "base": 44, "per": "cannon", "step": 4, "vs": {"cannon": -14, "missile": 24, "main_gun": -20},
		"desc": "Each pass shoots down 30% of the attack.\nBest against torpedoes. Can't stop beams."},
}

## ส่วนของศัตรูที่เล็งได้: hp = สัดส่วนของตัวถัง
const TARGETS := {
	"hull": {"name": "Hull", "desc": "Full damage to the hull."},
	"guns": {"name": "Guns", "hp": 0.26, "desc": "Broken: its attacks do 40% less, and it can't fire a main gun."},
	"engine": {"name": "Engines", "hp": 0.2, "desc": "Broken: it can't evade, and you can always escape."},
	"shield": {"name": "Shield core", "hp": 0.2, "desc": "Broken: its shield drops and never comes back."},
}
const AIM_PENALTY := 12
const AIM_HULL_SHARE := 0.6 # เล็งชิ้นส่วน: ตัวถังรับแค่นี้

## ไม้ตายของกัปตันตามอาชีพ (ใช้เมื่อเกจ Overdrive เต็ม)
const CAPTAIN := {
	"Vanguard": {"name": "Ramming Speed", "desc": "Crash through the shield for heavy hull damage.\nCosts you 6% of your own hull."},
	"Marksman": {"name": "Called Shot", "desc": "Never misses. Breaks the part you are aiming at, or hits the hull hard."},
	"Engineer": {"name": "Emergency Refit", "desc": "Repairs 40% of the hull and fills the shield."},
	"Psion": {"name": "Mind Static", "desc": "Overloads their systems, the crew loses its next turn, and your Energy fills up."},
	"Infiltrator": {"name": "Boarding Party", "desc": "Breaks a random part, does some hull damage and steals Gold."},
	"Onyx": {"name": "Blackout Shot", "desc": "Shorts out their shield, then hits the hull.\nYou recover 2 Energy."},
	"Argent": {"name": "Orbital Cut", "desc": "Sends a blade around their shield.\nCuts the part you aim at, then the hull."},
}

const MODULES := {
	"auto_repair": {"name": "Repair Mites", "desc": "Recover 4% hull every round."},
	"overcharger": {"name": "Overcharger", "desc": "Start every battle with full Energy."},
	"targeting": {"name": "Targeting Lens", "desc": "+8% on every weapon check."},
	"crane": {"name": "Salvage Crane", "desc": "+50% Salvage from wrecks and asteroids."},
	"mirror": {"name": "Mirror Plating", "desc": "Shields Up sends back 40% of the damage it stops."},
	"breaker": {"name": "Breaker Rounds", "desc": "+60% damage to targeted parts."},
	"regent_core": {"name": "Regent Core", "desc": "Overdrive fills 60% faster."},
}

## ยานศัตรู: power = แรงของอาวุธแต่ละชนิด · plan = น้ำหนักการเลือกท่า ("charge" = ชาร์จปืนใหญ่ 1 ตา) · zone = เขตที่เจอ
const ENEMIES := {
	"Scrap Skiff": {"art": "skiff", "zone": 1, "hull": 40, "shield": 0, "armor": 1, "evade": 4, "acc": 0, "power": {"cannon": 21},
		"plan": {"cannon": 1}, "gold": 26, "scrap": 6, "exp": 10, "speed": 3.6},
	"Needle Drone": {"art": "needle", "zone": 1, "hull": 28, "shield": 18, "armor": 0, "evade": 14, "acc": 4, "power": {"beam": 21, "cannon": 17},
		"plan": {"beam": 3, "cannon": 1}, "gold": 24, "scrap": 7, "exp": 11, "speed": 5.2},
	"Redline Cutter": {"art": "cutter", "zone": 2, "hull": 76, "shield": 22, "armor": 3, "evade": 8, "acc": 4, "power": {"cannon": 34, "missile": 24},
		"plan": {"cannon": 3, "missile": 2}, "gold": 52, "scrap": 12, "exp": 22, "speed": 4.6},
	"Void Leech": {"art": "leech", "zone": 2, "hull": 92, "shield": 0, "armor": 2, "evade": 10, "acc": 6, "power": {"beam": 34, "cannon": 27}, "drain": 0.5, "alive": true,
		"plan": {"beam": 2, "cannon": 1}, "gold": 40, "scrap": 15, "exp": 24, "speed": 4.0},
	"Siege Barge": {"art": "barge", "zone": 3, "hull": 128, "shield": 30, "armor": 5, "evade": 0, "acc": 4, "power": {"cannon": 42, "missile": 34, "main_gun": 36},
		"plan": {"cannon": 2, "missile": 2, "charge": 2}, "gold": 88, "scrap": 22, "exp": 40, "speed": 2.8},
	"The Red Regent": {"art": "regent", "zone": 4, "hull": 215, "shield": 50, "armor": 5, "evade": 3, "acc": 6, "power": {"cannon": 46, "beam": 42, "missile": 36, "main_gun": 38},
		"plan": {"cannon": 3, "beam": 2, "missile": 2, "charge": 2}, "gold": 400, "scrap": 60, "exp": 160, "speed": 0.0, "boss": true, "module": "regent_core"},
}

## สถานที่บนแผนที่ (x, z) · kind = land (ลงกระดานด่าน) / dock (อู่) / mine / skim / wreck / fort · size = เส้นผ่านศูนย์กลาง (เมตร)
const PLACES := {
	"ashara": {"name": "Ashara", "kind": "land", "stage": "desert", "pos": Vector2(-34, 9), "size": 8.4, "icon": "planet", "desc": "A desert world. Explore the surface, or play Stage 1: The Desert."},
	"anvil": {"name": "Anvil Dock", "kind": "dock", "pos": Vector2(-19, -4), "size": 4.4, "icon": "wrench", "desc": "Shipyard: upgrades, repairs, modules and repair kits."},
	"palewick": {"name": "Palewick", "kind": "mine", "pos": Vector2(-9, 19), "size": 5.2, "icon": "drill", "desc": "A frozen moon full of ore. Drill for Salvage, or land and explore."},
	"night_flyer": {"name": "The Night Flyer", "kind": "land", "stage": "ship", "pos": Vector2(7, -14), "size": 7.6, "icon": "ship", "desc": "Stage 2: Aboard the Night Flyer."},
	"brume": {"name": "Old Brume", "kind": "skim", "pos": Vector2(21, 14), "size": 10.4, "icon": "gas", "desc": "A gas giant with reefs floating in its clouds. Skim fuel, or land and explore."},
	"quiet_star": {"name": "The Quiet Star", "kind": "wreck", "pos": Vector2(33, -13), "size": 5.0, "icon": "wreck", "desc": "A derelict liner. Board it to look for a data core."},
	"bastion": {"name": "Redline Bastion", "kind": "fort", "pos": Vector2(50, 5), "size": 6.0, "icon": "skull", "desc": "Home of the Red Regent, the boss of this sector."},
}
const HALF := Vector2(62, 31) # ครึ่งขนาดแผนที่
const STAGE_PLACE := {"desert": "ashara", "ship": "night_flyer"}

const WRECK_DAYS := 3 # ซากยานมีของใหม่ทุกกี่วัน
const MINE_RISK := [0.0, 0.16, 0.3, 0.45, 0.6, 0.75] # โอกาสถ้ำถล่มของการเจาะครั้งที่ n
const MINE_GAIN := [4, 5, 7, 9, 12, 16]
const MODULE_PRICE := 120
const BOSS := "The Red Regent"
const REMATCH := 0.3 # สู้บอสซ้ำได้รางวัลแค่นี้
const ZONES := {1: "Home space", 2: "The Drift", 3: "Redline space"}
const TOW_GOLD := 0.12
const TOW_SCRAP := 0.3


## ค่าพลังของยานที่เลเวลชิ้นส่วนนี้
static func stats(lv: Dictionary, modules: Array = []) -> Dictionary:
	return {"hull": 52 + 18 * int(lv.hull), "armor": int(lv.hull), "shield": 6 + 10 * int(lv.shield), "regen": 1 + 2 * int(lv.shield),
		"energy": 2 + int(lv.reactor), "charge": 1 if int(lv.reactor) < 4 else 2, "evade": 4 * int(lv.engine), "acc": 8 if modules.has("targeting") else 0,
		"power": {"cannon": 12 + 5 * int(lv.cannon), "beam": 11 + 5 * int(lv.beam), "missile": 0 if int(lv.missile) == 0 else 15 + 5 * int(lv.missile)}}


## ความเร็วบนแผนที่ (เมตร/วินาที)
static func speed(engine_level: int) -> float:
	return 6.4 + 0.7 * engine_level


static func upgrade_cost(level: int) -> Dictionary:
	var n := level + 1 if level > 0 else 2 # ติดตั้งครั้งแรกราคาเท่า Lv 2
	return {"gold": COST_GOLD * (n - 1), "scrap": COST_SCRAP * (n - 1)}


## ข้อความ "ตอนนี้ → ถัดไป" ของชิ้นส่วน
static func effect_text(part: String, level: int) -> String:
	if level <= 0:
		return "Not installed"
	var lv := START_LEVELS.duplicate()
	lv[part] = level
	var s := stats(lv)
	match part:
		"hull":
			return "%d hull, %d plating" % [s.hull, s.armor]
		"shield":
			return "%d shield, +%d a round" % [s.shield, s.regen]
		"reactor":
			return "%d Energy, +%d a round" % [s.energy, s.charge]
		"engine":
			return "Speed %.1f, evade +%d%%" % [speed(level), level * int(DEFENSES.evade.step)]
		_:
			return "Power %d" % s.power[part]


## เขตของตำแหน่งบนแผนที่ (ไกลจากบ้าน = ศัตรูแรงขึ้น)
static func zone_at(p: Vector2) -> int:
	return 1 if p.x < -4.0 else (2 if p.x < 24.0 else 3)


static func enemies_in(zone: int) -> Array:
	return ENEMIES.keys().filter(func(id: String) -> bool: return ENEMIES[id].zone == zone)
