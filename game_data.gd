class_name GameData
## ข้อมูลเกมทั้งหมด (อาชีพ / ไอเทม / มอนสเตอร์ / ช่องกระดาน / เมือง)
## เพิ่ม-แก้ของในเกมได้ที่ไฟล์นี้ไฟล์เดียว ไม่ต้องแตะโค้ดส่วนอื่น

# ---------------------------------------------------------------- อาชีพ (ธีม Sci-Fi, ดู docs/class_passive_design.md)
# base = ค่าเริ่มต้นที่ Lv1, grow = ค่าที่เพิ่มต่อเลเวล
# gold_mult (ไม่ใส่ = 1.0): ตัวคูณเงินจากช่องกระดานและมอนสเตอร์ (ระบบ board_perk เต็มอยู่ใน T-067)
# ท่าประจำอาชีพอยู่ที่ CCBalance.JOB_SKILL
# start_weapon = อาวุธเริ่มต้น (เปลี่ยนอาชีพแล้วยังถืออาวุธเริ่มต้นเดิมอยู่ = สลับเป็นของอาชีพใหม่ให้)
# suggested = ลำดับโหนด Passive Tree ที่แนะนำ (ปุ่ม "Suggested" ในหน้า Passive) — จุดเริ่มของต้นดูที่ PassiveTree.NODES (job)
const JOBS := {
	"Vanguard": {
		"desc": "Frontline tank. Hits hard, takes hits.",
		"base": {"hp": 34, "atk": 9, "def": 8, "mag": 2, "spd": 5, "lck": 4},
		"grow": {"hp": 7, "atk": 3, "def": 2, "mag": 0, "spd": 1, "lck": 0},
		"start_weapon": "Service Baton",
		"suggested": ["assault_l", "reinforced_plating", "assault_r", "adrenal_surge", "assault_out", "breacher", "assault_in", "hub"],
	},
	"Marksman": {
		"desc": "Sharpshooter. High firepower and critical hits.",
		"base": {"hp": 28, "atk": 8, "def": 4, "mag": 3, "spd": 5, "lck": 8},
		"grow": {"hp": 5, "atk": 2, "def": 1, "mag": 0, "spd": 1, "lck": 2},
		"start_weapon": "Training Carbine",
		"suggested": ["precision_r", "weak_point", "precision_l", "steady_aim", "precision_out", "quick_draw", "precision_in", "hub"],
	},
	"Engineer": {
		"desc": "Drone builder. Solid tech and armor.",
		"base": {"hp": 30, "atk": 5, "def": 7, "mag": 9, "spd": 4, "lck": 3},
		"grow": {"hp": 6, "atk": 1, "def": 2, "mag": 2, "spd": 1, "lck": 0},
		"start_weapon": "Utility Rod",
		"suggested": ["machine_l", "overclocked_drones", "machine_r", "auto_repair", "machine_out", "kinetic_barrier", "machine_in", "hub"],
	},
	"Psion": {
		"desc": "Psychic. Huge tech power, fragile body.",
		"base": {"hp": 26, "atk": 4, "def": 4, "mag": 11, "spd": 5, "lck": 4},
		"grow": {"hp": 5, "atk": 0, "def": 1, "mag": 3, "spd": 1, "lck": 1},
		"start_weapon": "Focus Rod",
		"suggested": ["psi_l", "deep_focus", "psi_r", "plasma_feed", "psi_out", "psi_shield", "psi_in", "hub"],
	},
	"Infiltrator": {
		"desc": "Fast and sneaky. Finds extra credits.",
		"base": {"hp": 28, "atk": 6, "def": 4, "mag": 3, "spd": 9, "lck": 6},
		"grow": {"hp": 5, "atk": 1, "def": 1, "mag": 0, "spd": 3, "lck": 1},
		"start_weapon": "Combat Knife",
		"suggested": ["shadow_l", "light_step", "shadow_r", "pickpocket", "shadow_out", "second_chance", "shadow_in", "hub"],
		"gold_mult": 1.25,
	},
}
const START_JOB := "Psion"
const FREE_RESET_LEVEL := 5 # รีเซ็ต Passive Tree ฟรีถึงเลเวลนี้
const RESET_COST_PER_LEVEL := 10 # หลังจากนั้นเสีย 10 × เลเวล

# ชื่อค่าพลังที่ผู้เล่นเห็น (คีย์ในโค้ดยังเป็น hp/atk/def/mag/spd) · lck = อัตราคริ (CCBalance.CRIT_PER_LCK)
const STAT_LABELS := {"hp": "HP", "atk": "ATK", "def": "ARM", "mag": "TEC", "spd": "SPD", "lck": "LCK"}


static func stat_label(key: String) -> String:
	return STAT_LABELS.get(key, key.to_upper())

# ---------------------------------------------------------------- ไอเทม
# type: "use" = ใช้แล้วหมดไป, "weapon"/"armor"/"accessory" = อุปกรณ์สวมใส่
# battle (ไอเทมใช้แล้วหมด): ใช้ในการต่อสู้ได้ตอนไหน "attack" = เทิร์นบุก, "defense" = เทิร์นป้องกัน, "any" = ทั้งสอง
#   ผลในการต่อสู้: heal / buff {สเตตัส: +ค่า} (ตลอดการต่อสู้นั้น) / damage (โดนแน่นอน) / poison {turns, damage} / escape
# die_body / die_rune (ไม่ใส่ก็ได้): ใน Dice Duel เต๋าลูกของช่องนั้น (อาวุธ=ลูก 1, เกราะ=ลูก 2, เครื่องประดับ=ลูก 3) ได้ Body/Rune นี้
const ITEMS := {
	"Medkit": {"type": "use", "battle": "defense", "price": 15, "heal": 20, "desc": "Heal 20 HP. (Battle: defense turn)"},
	"Big Medkit": {"type": "use", "battle": "defense", "price": 40, "heal": 60, "desc": "Heal 60 HP. (Battle: defense turn)"},
	"Stim Shot": {"type": "use", "battle": "defense", "price": 45, "buff": {"atk": 4, "mag": 4}, "desc": "ATK and TEC +4 for this battle. (Battle: defense turn)"},
	"Armor Gel": {"type": "use", "battle": "defense", "price": 40, "buff": {"def": 5}, "desc": "ARM +5 for this battle. (Battle: defense turn)"},
	"Plasma Grenade": {"type": "use", "battle": "attack", "price": 35, "damage": 12, "desc": "Deal 12 damage, never misses. (Battle: attack turn)"},
	"Toxin Dart": {"type": "use", "battle": "attack", "price": 30, "poison": {"turns": 3, "damage": 4}, "desc": "Poison: 4 damage for 3 turns. (Battle: attack turn)"},
	"Smoke Bomb": {"type": "use", "battle": "any", "price": 25, "escape": true, "desc": "Escape a battle for sure. (Battle: any turn)"},
	# ใช้ในอีเวนต์ (EventData cost "use_item") — ใช้ในการต่อสู้ไม่ได้
	"Sedative Dart": {"type": "use", "event_item": true, "price": 40, "desc": "Calms a rampaging beast without a fight. (Used in events)"},
	"Phase Stabilizer": {"type": "use", "fabricator_item": true, "price": 60, "desc": "Use when overclocking: a failure won't drop the level. (Used at a Fabricator)"},
	# อาวุธ — weapon_type กำหนดท่า Attack (CCBalance.WEAPON_TYPES)
	# อาวุธเริ่มต้นของแต่ละอาชีพ (JOBS "start_weapon") ราคา 0 ไม่ขายในร้าน · ค่าพลังรวม 3 เท่ากันทุกชิ้น
	"Service Baton": {"type": "weapon", "weapon_type": "melee", "price": 0, "atk": 3, "desc": "Standard-issue shock baton."},
	"Training Carbine": {"type": "weapon", "weapon_type": "bow", "price": 0, "atk": 2, "spd": 1, "desc": "A cadet's practice rifle."},
	"Utility Rod": {"type": "weapon", "weapon_type": "rod", "price": 0, "atk": 1, "mag": 2, "desc": "A multitool that doubles as a tech focus."},
	"Focus Rod": {"type": "weapon", "weapon_type": "rod", "price": 0, "mag": 3, "desc": "A simple psionic amplifier."},
	"Combat Knife": {"type": "weapon", "weapon_type": "melee", "price": 0, "atk": 2, "spd": 1, "desc": "Small, quiet, always within reach."},
	"Ion Rod": {"type": "weapon", "weapon_type": "rod", "price": 90, "atk": 2, "mag": 6, "desc": "Hums with charged particles."},
	"Plasma Blade": {"type": "weapon", "weapon_type": "melee", "price": 110, "atk": 6, "desc": "A sturdy blade with a heated edge."},
	"Pulse Rifle": {"type": "weapon", "weapon_type": "bow", "price": 150, "atk": 6, "spd": 3, "die_body": "quick", "desc": "Light and quick. (Quick die)"},
	"Solar Lance": {"type": "weapon", "weapon_type": "rod", "price": 220, "atk": 3, "mag": 10, "die_rune": "spark", "desc": "Channels focused starlight. (Spark rune)"},
	"Gravity Hammer": {"type": "weapon", "weapon_type": "heavy", "price": 260, "atk": 9, "spd": -2, "die_body": "heavy", "desc": "Heavy, but hits like a cargo hauler. (Heavy die)"},
	# อาวุธ Unique: ค่าตายตัว มีข้อดี + ข้อเสีย — ไม่ขายในร้าน ได้จากมอนสเตอร์ (MONSTERS "unique_chance")
	#   mods = ผลพิเศษ (คีย์เดียวกับ PassiveTree mods รวมด้วย CCBalance.merge_mods)
	#   grants = ท่าติดอาวุธ (ใช้ได้เลยโดยไม่กินช่อง gem) · pros / cons = ข้อความที่ผู้เล่นเห็น
	"Voidreaver": {"type": "weapon", "weapon_type": "heavy", "rarity": "unique", "price": 400, "atk": 12, "spd": -4,
		"mods": {"attack_mult": 1.2, "no_dodge": true},
		"pros": ["Attack damage x1.2"], "cons": ["You can't Dodge", "SPD -4"], "desc": "A hull-cutter ripped off a derelict warship."},
	"Siphon Edge": {"type": "weapon", "weapon_type": "melee", "rarity": "unique", "price": 400, "atk": 8, "lck": 3,
		"mods": {"stat_pct.hp": -15}, "grants": "blood_siphon",
		"pros": ["Grants Blood Siphon: heals 50% of the damage it deals"], "cons": ["Max HP -15%"], "desc": "The blade drinks. So do you."},
	"Singularity Rod": {"type": "weapon", "weapon_type": "rod", "rarity": "unique", "price": 450, "atk": 2, "mag": 12,
		"mods": {"imperfect_mult": 0.8}, "grants": "singularity",
		"pros": ["Grants Singularity: 4 slots, TEC x2.4, Perfect ignores resist + stuns"], "cons": ["Singularity costs 2 Focus and 10% max HP", "Every non-Perfect hit deals x0.8"],
		"desc": "A pocket black hole on a stick. Handle with care."},
	"Ricochet Repeater": {"type": "weapon", "weapon_type": "bow", "rarity": "unique", "price": 400, "atk": 6, "spd": 4, "lck": 4, "def": -3,
		"grants": "ricochet",
		"pros": ["Grants Ricochet: 3 slots, SPD check, Perfect hits twice", "SPD +4, LCK +4"], "cons": ["ARM -3"], "desc": "Every shot finds a second target. Usually the same one."},
	"Warden's Bulwark": {"type": "weapon", "weapon_type": "melee", "rarity": "unique", "price": 400, "atk": 3, "def": 6, "hp": 15,
		"mods": {"start_barrier": 14, "attack_mult": 0.8},
		"pros": ["Start each battle with a 14 Barrier", "ARM +6, HP +15"], "cons": ["Attack damage x0.8"], "desc": "A riot shield with a stun baton bolted on."},
	# ชุดเกราะ
	"Flight Suit": {"type": "armor", "price": 0, "def": 1, "desc": "A worn pilot's jumpsuit."},
	"Kevlar Vest": {"type": "armor", "price": 70, "def": 4, "desc": "Simple ballistic protection."},
	"Psi Weave": {"type": "armor", "price": 120, "def": 3, "mag": 3, "spd": 1, "desc": "Fabric woven with psionic circuitry."},
	"Mesh Armor": {"type": "armor", "price": 180, "def": 8, "spd": -1, "desc": "Interlocking alloy mesh."},
	"Exo Frame": {"type": "armor", "price": 300, "hp": 10, "def": 13, "spd": -2, "die_body": "heavy", "desc": "A powered exoskeleton. (Heavy die)"},
	# เกราะ Unique
	"Reactive Plating": {"type": "armor", "rarity": "unique", "price": 380, "def": 11,
		"mods": {"block_cut": 0.35, "counter_mult": 1.1, "dodge_penalty": -35},
		"pros": ["Block cuts 35% per slot (was 30%)", "Counter hits back with ATK x1.1 (was x0.8)"], "cons": ["Dodge chance -35% (was -20%)"],
		"desc": "Plates that punch back when struck."},
	"Phase Cloak": {"type": "armor", "rarity": "unique", "price": 380, "def": 6, "spd": 3,
		"mods": {"dodge_penalty": 0, "first_strike": true, "stat_pct.hp": -15},
		"pros": ["Dodge has no penalty", "Always act first in round 1", "SPD +3"], "cons": ["Max HP -15%"],
		"desc": "Shifts you a few millimetres out of phase."},
	"Overclock Rig": {"type": "armor", "rarity": "unique", "price": 400, "def": 8, "mag": 5,
		"mods": {"start_focus": 1, "imperfect_mult": 0.9},
		"pros": ["Start battles with +1 Focus", "ARM +8, TEC +5"], "cons": ["Every non-Perfect hit deals x0.9"],
		"desc": "Runs your nervous system past spec."},
	# เครื่องประดับ
	"Lucky Chip": {"type": "accessory", "price": 60, "spd": 1, "lck": 5, "desc": "A glitched casino chip that always lands right."},
	"Servo Bracer": {"type": "accessory", "price": 100, "atk": 3, "desc": "Motorized grip assist."},
	"Med Implant": {"type": "accessory", "price": 120, "hp": 15, "desc": "Keeps your vitals topped up."},
	"Neuro Earpiece": {"type": "accessory", "price": 140, "mag": 4, "die_rune": "twin", "desc": "Whispers tactical data. (Twin rune)"},
	"Beacon Relic": {"type": "accessory", "price": 200, "def": 2, "mag": 2, "lck": 3, "desc": "A Concord keepsake. Only given, never sold."}, # รางวัลอีเวนต์ฝ่ายดี
	# เครื่องประดับ Unique
	"Gambler's Die": {"type": "accessory", "rarity": "unique", "price": 350, "lck": 10,
		"mods": {"perfect_mult": 1.4, "imperfect_mult": 0.8},
		"pros": ["Perfect hits deal x1.4", "LCK +10"], "cons": ["Every non-Perfect hit deals x0.8"],
		"desc": "Loaded. Nobody knows which way."},
	"Drone Uplink": {"type": "accessory", "rarity": "unique", "price": 380, "mag": 5, "atk": -2,
		"mods": {"drone_turns": 1, "drone_mult": 1.3}, "grants": "deploy_drone",
		"pros": ["Grants Deploy Drone (works for any job)", "Drones last +1 turn and hit x1.3", "TEC +5"], "cons": ["ATK -2"],
		"desc": "A pocket hangar on your wrist."},
	"Lazarus Chip": {"type": "accessory", "rarity": "unique", "price": 380, "lck": -3,
		"mods": {"reroll_first_fail": 1, "regen": 3, "stat_pct.hp": -10},
		"pros": ["Re-roll your first failed slot each battle", "Regenerate 3 HP per turn"], "cons": ["Max HP -10%", "LCK -3"],
		"desc": "Restarts your heart. Sometimes twice."},
	"Lucky Charm": {"type": "accessory", "price": 60, "spd": 3, "desc": "A four-leaf clover in glass."},
	"Power Ring": {"type": "accessory", "price": 100, "atk": 3, "desc": "Makes your grip stronger."},
	"Life Pendant": {"type": "accessory", "price": 120, "hp": 15, "desc": "Warm to the touch."},
	"Sage Earring": {"type": "accessory", "price": 140, "mag": 4, "desc": "Whispers old spells."},

	# ---- แผนที่ 1 "ป่าทมิฬ" (ร้านค้าดู maps/station/station_shop.gd)
	"Healing Moss": {"type": "use", "battle": "defense", "price": 15, "heal": 20, "desc": "Heal 20 HP. (Battle: defense turn)"},
	"Elder Moss": {"type": "use", "battle": "defense", "price": 40, "heal": 60, "desc": "Heal 60 HP. (Battle: defense turn)"},
	"Smoke Pouch": {"type": "use", "battle": "any", "price": 25, "escape": true, "desc": "Vanish in a cloud of smoke. Escape for sure. (Battle: any turn)"},
	"Walking Stick": {"type": "weapon", "weapon_type": "melee", "price": 0, "atk": 2, "desc": "A sturdy stick from the village."},
	"Thorn Dagger": {"type": "weapon", "weapon_type": "melee", "price": 80, "atk": 5, "spd": 1, "desc": "Small, sharp, and quick."},
	"Hunter's Knife": {"type": "weapon", "weapon_type": "melee", "price": 120, "atk": 7, "desc": "Well-balanced skinning knife."},
	"Wisp Lantern": {"type": "weapon", "weapon_type": "rod", "price": 150, "atk": 3, "mag": 8, "desc": "A trapped wisp lashes out (boosts Magic)."},
	"Yew Longbow": {"type": "weapon", "weapon_type": "bow", "price": 180, "atk": 9, "mag": 2, "desc": "Quiet, deadly, reliable."},
	"Woodcutter's Axe": {"type": "weapon", "weapon_type": "heavy", "price": 260, "atk": 12, "spd": -1, "desc": "Fells trees and trolls alike."},
	"Wool Cloak": {"type": "armor", "price": 0, "def": 1, "desc": "Warm, scratchy, homespun."},
	"Hide Jerkin": {"type": "armor", "price": 70, "def": 4, "desc": "Tough tanned leather."},
	"Bark Mail": {"type": "armor", "price": 160, "def": 8, "spd": -1, "desc": "Hardened bark scales sewn on leather."},
	"Ironwood Plate": {"type": "armor", "price": 280, "hp": 10, "def": 12, "spd": -2, "desc": "Plates carved from ironwood."},
	"Swift Boots": {"type": "accessory", "price": 70, "spd": 3, "desc": "Light boots for fleet feet."},
	"Owl Feather": {"type": "accessory", "price": 100, "atk": 3, "desc": "Grants an owl's keen eye."},
	"Root Talisman": {"type": "accessory", "price": 110, "def": 3, "desc": "Old roots ward off blows."},
	"Heartwood Amulet": {"type": "accessory", "price": 120, "hp": 15, "desc": "Beats softly like a second heart."},

	# ---- แผนที่ 2 "ป่าลึก" (ขายที่รถเข็นพ่อค้าเร่ ดู maps/station/station_shop.gd)
	"Sap Tonic": {"type": "use", "battle": "defense", "price": 30, "heal": 35, "desc": "Heal 35 HP. (Battle: defense turn)"},
	"Moonflower Elixir": {"type": "use", "battle": "defense", "price": 70, "heal": 100, "desc": "Heal 100 HP. (Battle: defense turn)"},
	"Moonsteel Sword": {"type": "weapon", "weapon_type": "melee", "price": 220, "atk": 10, "spd": 1, "desc": "Forged under a full moon."},
	"Witchwood Staff": {"type": "weapon", "weapon_type": "rod", "price": 300, "atk": 4, "mag": 13, "desc": "Cut from a witch's tree (boosts Magic)."},
	"Grave Maul": {"type": "weapon", "weapon_type": "heavy", "price": 360, "atk": 15, "spd": -2, "desc": "A gravedigger's heavy hammer."},
	"Shadow Shroud": {"type": "armor", "price": 220, "def": 6, "spd": 2, "desc": "Woven from dusk itself."},
	"Treant Plate": {"type": "armor", "price": 420, "hp": 15, "def": 16, "spd": -2, "desc": "Bark shed by an ancient treant."},
	"Raven Charm": {"type": "accessory", "price": 180, "mag": 3, "spd": 4, "desc": "A raven skull that whispers warnings."},
	"Stone Heart": {"type": "accessory", "price": 200, "def": 5, "hp": 10, "desc": "A heavy, cold stone that steadies you."},
}

const ITEM_SHOP_STOCK := ["Medkit", "Big Medkit", "Stim Shot", "Armor Gel", "Plasma Grenade", "Toxin Dart", "Smoke Bomb"] # ร้านไอเทม (ช่อง Shop) — Sedative Dart ขายที่ Freeport Exchange (FactionShop)
# ร้านอาวุธ (บ้านข้างปราสาท / ช่อง Smithy) แยกตามหมวด
const SMITHY_STOCK := {
	"weapon": ["Ion Rod", "Plasma Blade", "Pulse Rifle", "Solar Lance", "Gravity Hammer"],
	"armor": ["Kevlar Vest", "Psi Weave", "Mesh Armor", "Exo Frame"],
	"accessory": ["Lucky Chip", "Servo Bracer", "Med Implant", "Neuro Earpiece"],
}
const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armor", "accessory": "Accessory"}
const STAT_KEYS := ["hp", "atk", "def", "mag", "spd", "lck"]
const MAX_ITEMS := 6
const MAX_GEAR := 8 # อุปกรณ์สำรอง (ที่ยังไม่ได้สวม) เก็บได้กี่ชิ้น
const SELL_RATE := 0.5 # ขายคืนได้ครึ่งราคา


## ข้อมูลไอเทม (ชื่อในร้าน หรือ instance id ของ Rare/Epic "ชื่อฐาน#เลข") — อุปกรณ์ให้ใช้ตัวนี้แทน ITEMS[...]
static func item(id: String) -> Dictionary:
	return ItemDB.data(id)


## ข้อความค่าพลังของอุปกรณ์ เช่น "ATK+6 SPD-1" (รวม affix แล้ว)
static func stat_text(item_id: String) -> String:
	var d := item(item_id)
	var parts := PackedStringArray()
	for k in STAT_KEYS:
		var v: int = d.get(k, 0)
		if v != 0:
			parts.append("%s%+d" % [stat_label(k), v])
	return " ".join(parts)


static func sell_price(item_id: String) -> int:
	return int(item(item_id).price * SELL_RATE)


## ประเภทอาวุธของไอเทม ("" = ไม่ใช่อาวุธ)
static func weapon_type(item_id: String) -> String:
	var d := item(item_id)
	if d.get("type", "") != "weapon":
		return ""
	return d.get("weapon_type", CCBalance.DEFAULT_WEAPON_TYPE)


## คำอธิบายท่า Attack ของอาวุธ เช่น "Attack: Cleave (4 slots, ATK)"
static func weapon_attack_text(item_id: String) -> String:
	var wt := weapon_type(item_id)
	if wt == "":
		return ""
	var a := CCBalance.weapon_attack(wt)
	return "Attack: %s (%d slots, %s%s)" % [a.name, a.slots, stat_label(a.check), ", tech" if a.kind == "magic" else ""]


static func gem_name(gem: String) -> String:
	return CCBalance.ACTIONS[gem].name


## "common" / "rare" / "epic" / "unique" (ดู ItemDB.TIERS)
static func rarity(item_id: String) -> String:
	return item(item_id).get("rarity", "common")


static func unique_items() -> Array:
	return ITEMS.keys().filter(func(it): return rarity(it) == "unique")


## ชื่อที่แสดง: Unique = "★ ชื่อ", Rare/Epic = "◆ ชื่อฐาน (Rare)"
static func display_name(item_id: String) -> String:
	var base := ItemDB.base_of(item_id)
	var plus := ItemDB.plus_of(item_id)
	if plus > 0: # Overclock
		base += " +%d" % plus
	match rarity(item_id):
		"unique":
			return "★ " + base
		"rare", "epic":
			return "◆ %s (%s)" % [base, ItemDB.TIERS[rarity(item_id)].name]
	return base


## รายละเอียดพิเศษทีละบรรทัด: Unique = ข้อดี (+) / ข้อเสีย (-), Rare/Epic = affix ("" = ไม่มี)
static func item_lines(item_id: String) -> String:
	var lines := PackedStringArray()
	if rarity(item_id) == "unique":
		var d := item(item_id)
		for p in d.get("pros", []):
			lines.append("+ " + p)
		for c in d.get("cons", []):
			lines.append("- " + c)
	else:
		for a in ItemDB.affix_lines(item_id):
			lines.append("• " + a)
	return "\n".join(lines)

# ---------------------------------------------------------------- มอนสเตอร์
# sprite: ไฟล์สไปรต์ชีต (แถว 0 = หันหน้า, แถว 1 = หันซ้าย), frames = จำนวนเฟรมต่อแถว
# cc_actions: ท่าของมอนสเตอร์ในระบบต่อสู้ช่องเช็ค {ท่า: น้ำหนักการสุ่ม} (ท่าดูใน CCBalance.ACTIONS, "guard" = ตั้งการ์ด)
# sprite: ชีตจาก scripts/tools/gen_monsters.gd (แถวบน = หันหน้า, แถวล่าง = เดินซ้าย) · feet: พิกเซลว่างใต้เท้า
# cc_defense: วิธีป้องกันของมอนสเตอร์ตอนโดนโจมตี {block/dodge/counter: น้ำหนักการสุ่ม}
# unique_chance: โอกาสดรอปอาวุธ Unique ที่ยังไม่มีเมื่อชนะ (ไม่ใส่ = UNIQUE_DROP_CHANCE)
# gear_chance: โอกาสดรอปอุปกรณ์ Rare/Epic เมื่อชนะ (ไม่ใส่ = ItemDB.GEAR_DROP_CHANCE)
# dd_job / dd_personality: อาชีพ (สกิล) และนิสัย AI ในระบบต่อสู้ Dice Duel (เก็บไว้ ยังไม่ได้ใช้)
# offense/defense: น้ำหนักการสุ่มท่าของระบบต่อสู้เดิม (battle.gd) — ไม่มีที่ไหนใช้แล้ว
const MONSTERS := {
	"Skeleton": {
		"sprite": "res://monsters/desert/skeleton.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 22, "atk": 8, "def": 4, "mag": 6, "spd": 5, "exp": 14, "gold": 22,
		"dd_job": "ninja", "dd_personality": "bluffer", "cc_actions": {"attack": 3, "spell": 1}, "cc_defense": {"block": 2, "counter": 1},
		"offense": {"attack": 5, "strike": 2, "magic": 3},
		"defense": {"guard": 4, "counter": 2, "ward": 3},
	},
	"Goblin": {
		"sprite": "res://monsters/desert/goblin.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 28, "atk": 10, "def": 5, "mag": 1, "spd": 7, "exp": 16, "gold": 30,
		"dd_job": "thief", "dd_personality": "bluffer", "cc_actions": {"attack": 1}, "cc_defense": {"block": 1, "dodge": 2},
		"offense": {"attack": 6, "strike": 4, "magic": 0},
		"defense": {"guard": 5, "counter": 3, "ward": 1},
	},
	# ผู้คุมเมือง
	"Goblin Chief": {
		"sprite": "res://monsters/desert/goblin_chief.png", "frames": 4, "feet": 7, "scale": 1.0, "tint": Color.WHITE,
		"hp": 60, "atk": 15, "def": 9, "mag": 2, "spd": 8, "exp": 60, "gold": 120,
		"dd_job": "warrior", "dd_personality": "aggressive", "cc_actions": {"attack": 3, "heavy_blow": 1, "guard": 1}, "cc_defense": {"block": 2, "counter": 2}, "unique_chance": 1.0, "gear_chance": 1.0,
		"offense": {"attack": 5, "strike": 4, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	"Bone Lord": {
		"sprite": "res://monsters/desert/bone_lord.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 55, "atk": 12, "def": 8, "mag": 14, "spd": 7, "exp": 70, "gold": 140,
		"dd_job": "magician", "dd_personality": "aggressive", "cc_actions": {"attack": 2, "spell": 2, "fireball": 1}, "cc_defense": {"block": 2, "dodge": 1}, "unique_chance": 1.0, "gear_chance": 1.0,
		"offense": {"attack": 4, "strike": 2, "magic": 5},
		"defense": {"guard": 3, "counter": 2, "ward": 5},
	},
	# มอนสเตอร์ของอีเวนต์ (EventData) — ไม่อยู่ใน WILD_MONSTERS · ค่าพลังถูกปรับตามเลเวลตอนสู้ (EventData.fight_scale)
	"Dust Stalker": {
		"sprite": "res://monsters/desert/dust_stalker.png", "frames": 4, "feet": 8, "scale": 1.0, "tint": Color.WHITE,
		"hp": 24, "atk": 9, "def": 3, "mag": 1, "spd": 9, "exp": 15, "gold": 15,
		"dd_job": "thief", "dd_personality": "aggressive", "cc_actions": {"attack": 1}, "cc_defense": {"dodge": 2, "counter": 1},
		"offense": {"attack": 6, "strike": 3, "magic": 0},
		"defense": {"guard": 2, "counter": 4, "ward": 1},
	},
	"Rockhide Grazer": { # มินิบอสของอีเวนต์ (ตัวคูณ MINI_BOSS_MULT ตอนสู้)
		"sprite": "res://monsters/desert/rockhide_grazer.png", "frames": 4, "feet": 9, "scale": 1.0, "tint": Color.WHITE,
		"hp": 36, "atk": 10, "def": 3, "mag": 1, "spd": 4, "exp": 30, "gold": 50, # ARM ต่ำ: อาชีพตีเบาก็ล้มได้ (sim: tools/event_sim.gd)
		"dd_job": "warrior", "dd_personality": "aggressive", "cc_actions": {"attack": 3, "heavy_blow": 1}, "cc_defense": {"block": 3, "counter": 1},
		"gear_chance": 1.0,
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 5, "counter": 2, "ward": 1},
	},
	# ด่าน 2 (ในยาน): เก่งกว่าด่านทะเลทรายเล็กน้อย
	"Ash Trooper": {
		"sprite": "res://monsters/desert/ash_trooper.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 30, "atk": 10, "def": 6, "mag": 2, "spd": 5, "exp": 20, "gold": 32,
		"dd_job": "warrior", "dd_personality": "aggressive", "cc_actions": {"attack": 3, "guard": 1}, "cc_defense": {"block": 3, "counter": 1},
		"offense": {"attack": 6, "strike": 3, "magic": 0},
		"defense": {"guard": 5, "counter": 3, "ward": 1},
	},
	"Dune Raider": {
		"sprite": "res://monsters/desert/dune_raider.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 26, "atk": 11, "def": 4, "mag": 2, "spd": 8, "exp": 19, "gold": 36,
		"dd_job": "thief", "dd_personality": "bluffer", "cc_actions": {"attack": 1}, "cc_defense": {"dodge": 2, "block": 1},
		"offense": {"attack": 6, "strike": 4, "magic": 0},
		"defense": {"guard": 3, "counter": 4, "ward": 1},
	},
	"Veiled Oracle": { # ผู้คุม Crew Deck
		"sprite": "res://monsters/desert/veiled_oracle.png", "frames": 4, "feet": 5, "scale": 1.0, "tint": Color.WHITE,
		"hp": 62, "atk": 12, "def": 9, "mag": 16, "spd": 8, "exp": 85, "gold": 165,
		"dd_job": "magician", "dd_personality": "aggressive", "cc_actions": {"attack": 2, "spell": 2, "fireball": 1}, "cc_defense": {"block": 2, "dodge": 1}, "unique_chance": 1.0, "gear_chance": 1.0,
		"offense": {"attack": 3, "strike": 2, "magic": 6},
		"defense": {"guard": 3, "counter": 2, "ward": 5},
	},
	"Raider Warlord": { # ผู้คุม Reactor Deck
		"sprite": "res://monsters/desert/raider_warlord.png", "frames": 4, "feet": 6, "scale": 1.0, "tint": Color.WHITE,
		"hp": 70, "atk": 17, "def": 10, "mag": 2, "spd": 8, "exp": 80, "gold": 150,
		"dd_job": "warrior", "dd_personality": "aggressive", "cc_actions": {"attack": 3, "heavy_blow": 1, "guard": 1}, "cc_defense": {"block": 2, "counter": 2}, "unique_chance": 1.0, "gear_chance": 1.0,
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 5, "counter": 4, "ward": 1},
	},
	# ---- ศัตรูบนทางเดินในแผนที่ 1"ป่าทมิฬ" (ยังยืมสไปรต์เดิม ย้อมสีใหม่)
	"Forest Bandit": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.0, "tint": Color(0.8, 0.7, 1.25),
		"hp": 24, "atk": 9, "def": 4, "mag": 1, "spd": 6, "exp": 14, "gold": 35,
		"cc_actions": {"attack": 1}, "cc_defense": {"block": 1, "dodge": 1},
		"offense": {"attack": 6, "strike": 3, "magic": 0},
		"defense": {"guard": 4, "counter": 3, "ward": 1},
	},
	"Restless Bones": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.0, "tint": Color(0.6, 0.9, 1.35),
		"hp": 30, "atk": 10, "def": 6, "mag": 8, "spd": 5, "exp": 18, "gold": 45,
		"cc_actions": {"attack": 3, "spell": 2}, "cc_defense": {"block": 2, "counter": 1},
		"offense": {"attack": 4, "strike": 2, "magic": 4},
		"defense": {"guard": 4, "counter": 2, "ward": 3},
	},
	"Bog Troll": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.3, "tint": Color(0.6, 1.25, 0.6),
		"hp": 45, "atk": 13, "def": 8, "mag": 2, "spd": 6, "exp": 30, "gold": 70,
		"cc_actions": {"attack": 3, "heavy_blow": 1}, "cc_defense": {"block": 2, "counter": 1},
		"offense": {"attack": 5, "strike": 4, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	# ---- บอสประจำจุดต่าง ๆ ในแผนที่ 1 (ขวางทาง ชนะแล้วหายไป 3 รอบ)
	"Strangler Vine": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.3, "tint": Color(0.6, 1.4, 0.5),
		"hp": 38, "atk": 9, "def": 6, "mag": 12, "spd": 4, "exp": 26, "gold": 60,
		"cc_actions": {"attack": 2, "spell": 3}, "cc_defense": {"block": 1},
		"offense": {"attack": 3, "strike": 2, "magic": 5},
		"defense": {"guard": 3, "counter": 2, "ward": 4},
	},
	"Marsh Wraith": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.3, "tint": Color(1.5, 0.8, 0.4),
		"hp": 40, "atk": 10, "def": 7, "mag": 13, "spd": 7, "exp": 28, "gold": 65,
		"cc_actions": {"attack": 2, "spell": 3}, "cc_defense": {"block": 2, "dodge": 1},
		"offense": {"attack": 3, "strike": 3, "magic": 5},
		"defense": {"guard": 3, "counter": 3, "ward": 4},
	},
	"Bandit Chief": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.4, "tint": Color(0.7, 0.85, 1.4),
		"hp": 55, "atk": 14, "def": 9, "mag": 3, "spd": 7, "exp": 40, "gold": 90,
		"cc_actions": {"attack": 3, "heavy_blow": 1, "guard": 1}, "cc_defense": {"block": 2, "counter": 2},
		"offense": {"attack": 5, "strike": 4, "magic": 1},
		"defense": {"guard": 5, "counter": 4, "ward": 1},
	},
	# ---- แผนที่ 2 "ป่าลึก": ศัตรูสุ่มโซนไกล
	"Will-o-Wisp": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 0.9, "tint": Color(1.2, 0.6, 1.4),
		"hp": 34, "atk": 9, "def": 6, "mag": 14, "spd": 9, "exp": 24, "gold": 55,
		"cc_actions": {"attack": 1, "spell": 3}, "cc_defense": {"block": 1, "dodge": 2},
		"offense": {"attack": 2, "strike": 2, "magic": 6},
		"defense": {"guard": 2, "counter": 3, "ward": 5},
	},
	"Dire Wolf": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.15, "tint": Color(1.35, 0.7, 0.5),
		"hp": 48, "atk": 15, "def": 9, "mag": 2, "spd": 8, "exp": 34, "gold": 80,
		"cc_actions": {"attack": 3, "heavy_blow": 1}, "cc_defense": {"dodge": 1, "counter": 1},
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	# ---- บอสที่ยึดหมู่บ้านในแผนที่ 2 (ชนะ = ปลดปล่อยหมู่บ้าน ได้ภาษีทุกรอบ)
	"Scarecrow King": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.4, "tint": Color(1.3, 1.15, 0.5),
		"hp": 55, "atk": 13, "def": 8, "mag": 4, "spd": 5, "exp": 40, "gold": 100,
		"cc_actions": {"attack": 4, "heavy_blow": 1}, "cc_defense": {"block": 3, "counter": 1},
		"offense": {"attack": 5, "strike": 3, "magic": 1},
		"defense": {"guard": 5, "counter": 2, "ward": 2},
	},
	"Frost Wendigo": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.4, "tint": Color(0.65, 1.1, 1.5),
		"hp": 65, "atk": 14, "def": 9, "mag": 12, "spd": 9, "exp": 50, "gold": 120,
		"cc_actions": {"attack": 2, "spell": 2, "heavy_blow": 1}, "cc_defense": {"block": 1, "dodge": 1},
		"offense": {"attack": 4, "strike": 3, "magic": 4},
		"defense": {"guard": 3, "counter": 3, "ward": 4},
	},
	"Moss Golem": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.55, "tint": Color(0.9, 0.7, 0.55),
		"hp": 80, "atk": 16, "def": 12, "mag": 2, "spd": 4, "exp": 60, "gold": 140,
		"cc_actions": {"attack": 2, "heavy_blow": 2, "guard": 1}, "cc_defense": {"block": 3, "counter": 1},
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 6, "counter": 3, "ward": 1},
	},
	"Spore Queen": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.45, "tint": Color(0.7, 1.4, 0.6),
		"hp": 80, "atk": 12, "def": 10, "mag": 18, "spd": 7, "exp": 70, "gold": 150,
		"cc_actions": {"attack": 1, "spell": 3, "fireball": 1}, "cc_defense": {"block": 2, "dodge": 1},
		"offense": {"attack": 2, "strike": 2, "magic": 6},
		"defense": {"guard": 3, "counter": 2, "ward": 5},
	},
	"Ember Treant": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.6, "tint": Color(1.5, 0.75, 0.35),
		"hp": 95, "atk": 18, "def": 12, "mag": 14, "spd": 8, "exp": 80, "gold": 170,
		"cc_actions": {"attack": 2, "heavy_blow": 1, "fireball": 1}, "cc_defense": {"block": 2, "counter": 1},
		"offense": {"attack": 4, "strike": 4, "magic": 3},
		"defense": {"guard": 4, "counter": 4, "ward": 3},
	},
	"Hollow King": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.9, "tint": Color(0.75, 0.45, 1.5),
		"hp": 150, "atk": 21, "def": 15, "mag": 20, "spd": 9, "exp": 150, "gold": 400,
		"cc_actions": {"attack": 2, "spell": 2, "heavy_blow": 1, "fireball": 1}, "cc_defense": {"block": 2, "dodge": 1, "counter": 1},
		"offense": {"attack": 4, "strike": 3, "magic": 4},
		"defense": {"guard": 4, "counter": 3, "ward": 4},
	},
}

const UNIQUE_DROP_CHANCE := 0.04

# มอนสเตอร์ที่สุ่มเจอในช่องต่อสู้ (ด่านทะเลทราย / ด่านในยาน)
const WILD_MONSTERS := ["Skeleton", "Goblin"]
const SHIP_WILD_MONSTERS := ["Ash Trooper", "Dune Raider"]

# ---------------------------------------------------------------- ช่องกระดาน
const TILE_TYPES := {
	"castle": {"color": Color(1.25, 1.05, 0.7), "name": "Castle"},
	"town": {"color": Color(1.2, 0.95, 1.2), "name": "Town"},
	"shop": {"color": Color(0.8, 1.2, 1.2), "name": "Shop"},
	"smithy": {"color": Color(1.35, 0.85, 0.5), "name": "Smithy"},
	"battle": {"color": Color(0.6, 0.75, 1.3), "name": "Battle"},
	"item": {"color": Color(0.75, 1.25, 0.75), "name": "Item"},
	"gold": {"color": Color(1.3, 1.2, 0.55), "name": "Gold"},
	"trap": {"color": Color(1.3, 0.6, 0.6), "name": "Trap"},
	"event": {"color": Color(1.05, 0.65, 1.35), "name": "Event"}, # อีเวนต์ (EventData / EventRunner)
	"derelict": {"color": Color(0.35, 0.7, 0.7), "name": "Derelict"}, # ยานร้าง: เข้าไปสำรวจฉาก HD-2D (DerelictVisit)
	"empty": {"color": Color(0.95, 0.95, 0.95), "name": "Empty"},
}

# เมืองที่ถูกมอนสเตอร์ยึด: ชนะผู้คุมแล้วเมืองเป็นของเรา ได้ภาษีทุกวัน
# faction = ร้านฝ่ายในเมือง (FactionShop) · สวมของที่มีตราฝ่ายตรงข้าม = เข้าเมืองไม่ได้
const TOWNS := {
	Vector2i(-1, 5): {"name": "Willowmere", "guard": "Goblin Chief", "tax": 20, "faction": "concord"},
	Vector2i(18, 5): {"name": "Ashford", "guard": "Bone Lord", "tax": 25, "faction": "syndicate"},
	# ด่านในยาน: พิกัดต้องไม่ซ้ำกับเมืองของด่านอื่น (เซฟเก็บเมืองที่ยึดแล้วเป็นพิกัด)
	Vector2i(-1, 3): {"name": "Crew Deck", "guard": "Veiled Oracle", "tax": 25, "faction": "concord", "stage": "ship"},
	Vector2i(19, 3): {"name": "Reactor Deck", "guard": "Raider Warlord", "tax": 30, "faction": "syndicate", "stage": "ship"},
}

# ช่องพิเศษ (ช่องที่ไม่อยู่ในนี้จะสุ่มตามรูปแบบใน main.gd)
const SPECIAL_TILES := {
	Vector2i(9, -2): "castle", # โรงจอด Mothership
	Vector2i(-1, 5): "town",
	Vector2i(18, 5): "town",
	Vector2i(9, 10): "shop", # กลางวงรอบล่าง
	Vector2i(4, 0): "smithy", # หน้าโมดูล ARMORY (ซ้ายของโรงจอด)
	Vector2i(9, -1): "empty", # หน้าโรงจอด ปลอดภัย
}
const SHIP_SPECIAL_TILES := {
	Vector2i(9, -2): "castle", # สะพานเดินเรือ หน้าประตูหกเหลี่ยม
	Vector2i(-1, 3): "town",
	Vector2i(19, 3): "town",
	Vector2i(9, 8): "shop", # กลางทางเดินห้องเก็บของ
	Vector2i(15, 0): "smithy", # หน้าห้อง ARMORY
	Vector2i(9, -1): "empty",
}

# ---------------------------------------------------------------- ด่าน (ผังช่องของแต่ละด่านอยู่ใน Board.layout)
const START_STAGE := "desert"
const STAGES := {
	"desert": {"title": "Stage 1: The Desert", "home": "the castle", "start": Vector2i(9, -2), "special": SPECIAL_TILES, "wild": WILD_MONSTERS,
		"trap": "Falling rocks hit you"},
	"ship": {"title": "Stage 2: Aboard the Night Flyer", "home": "the bridge", "start": Vector2i(9, -2), "special": SHIP_SPECIAL_TILES, "wild": SHIP_WILD_MONSTERS,
		"trap": "A burst steam pipe scalds you"},
}


## ด่านถัดไป (วนกลับด่านแรก)
static func next_stage(stage: String) -> String:
	var ids := STAGES.keys()
	return ids[(ids.find(stage) + 1) % ids.size()]


## พิกัดเมืองของด่านนี้
static func stage_towns(stage: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in TOWNS:
		if TOWNS[cell].get("stage", START_STAGE) == stage:
			out.append(cell)
	return out


# รูปแบบช่องทั่วไป วนตามลำดับ
const TILE_PATTERN := ["battle", "gold", "battle", "item", "event", "battle", "trap", "gold", "event"]

const EXP_TO_LEVEL := 20 # exp ที่ต้องใช้ = EXP_TO_LEVEL * level
