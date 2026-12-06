class_name GameData
## ข้อมูลเกมทั้งหมด (อาชีพ / ไอเทม / มอนสเตอร์ / ช่องกระดาน / เมือง)
## เพิ่ม-แก้ของในเกมได้ที่ไฟล์นี้ไฟล์เดียว ไม่ต้องแตะโค้ดส่วนอื่น

# ---------------------------------------------------------------- อาชีพ
# base = ค่าเริ่มต้นที่ Lv1, grow = ค่าที่เพิ่มต่อเลเวล
const JOBS := {
	"Mage": {
		"desc": "Strong magic, weak body.",
		"base": {"hp": 26, "atk": 5, "def": 4, "mag": 10, "spd": 6},
		"grow": {"hp": 5, "atk": 1, "def": 1, "mag": 3, "spd": 1},
	},
	"Fighter": {
		"desc": "Hits hard, takes hits.",
		"base": {"hp": 34, "atk": 9, "def": 7, "mag": 2, "spd": 5},
		"grow": {"hp": 7, "atk": 3, "def": 2, "mag": 0, "spd": 1},
	},
	"Rogue": {
		"desc": "Fast, lucky with gold.",
		"base": {"hp": 28, "atk": 7, "def": 5, "mag": 4, "spd": 10},
		"grow": {"hp": 5, "atk": 2, "def": 1, "mag": 1, "spd": 3},
	},
}

# ---------------------------------------------------------------- ไอเทม
# type: "use" = ใช้แล้วหมดไป, "weapon"/"armor"/"accessory" = อุปกรณ์สวมใส่
const ITEMS := {
	"Herb": {"type": "use", "price": 15, "heal": 20, "desc": "Heal 20 HP."},
	"Big Herb": {"type": "use", "price": 40, "heal": 60, "desc": "Heal 60 HP."},
	"Smoke Ball": {"type": "use", "price": 25, "escape": true, "desc": "Escape a battle for sure."},
	# อาวุธ
	"Oak Staff": {"type": "weapon", "price": 0, "atk": 1, "mag": 2, "desc": "A plain staff."},
	"Moon Rod": {"type": "weapon", "price": 90, "atk": 2, "mag": 6, "desc": "A rod that glows under the moon."},
	"Iron Blade": {"type": "weapon", "price": 110, "atk": 6, "desc": "A sturdy iron sword."},
	"Hunter Bow": {"type": "weapon", "price": 150, "atk": 5, "spd": 3, "desc": "Light and quick."},
	"Sun Staff": {"type": "weapon", "price": 220, "atk": 3, "mag": 10, "desc": "Burns with solar magic."},
	"War Axe": {"type": "weapon", "price": 260, "atk": 11, "spd": -1, "desc": "Heavy, but hits like a cart."},
	# ชุดเกราะ
	"Travel Cloak": {"type": "armor", "price": 0, "def": 1, "desc": "A worn cloak."},
	"Leather Vest": {"type": "armor", "price": 70, "def": 4, "desc": "Simple leather protection."},
	"Rune Robe": {"type": "armor", "price": 120, "def": 3, "mag": 3, "spd": 1, "desc": "Stitched with runes."},
	"Chain Mail": {"type": "armor", "price": 180, "def": 8, "spd": -1, "desc": "Linked steel rings."},
	"Knight Plate": {"type": "armor", "price": 300, "hp": 10, "def": 13, "spd": -2, "desc": "Full plate of a royal knight."},
	# เครื่องประดับ
	"Lucky Charm": {"type": "accessory", "price": 60, "spd": 3, "desc": "A four-leaf clover in glass."},
	"Power Ring": {"type": "accessory", "price": 100, "atk": 3, "desc": "Makes your grip stronger."},
	"Life Pendant": {"type": "accessory", "price": 120, "hp": 15, "desc": "Warm to the touch."},
	"Sage Earring": {"type": "accessory", "price": 140, "mag": 4, "desc": "Whispers old spells."},

	# ---- แผนที่ 1 "ป่าทมิฬ" (ร้านค้าดู maps/station/station_shop.gd)
	"Healing Moss": {"type": "use", "price": 15, "heal": 20, "desc": "Heal 20 HP."},
	"Elder Moss": {"type": "use", "price": 40, "heal": 60, "desc": "Heal 60 HP."},
	"Smoke Pouch": {"type": "use", "price": 25, "escape": true, "desc": "Vanish in a cloud of smoke. Escape for sure."},
	"Walking Stick": {"type": "weapon", "price": 0, "atk": 2, "desc": "A sturdy stick from the village."},
	"Thorn Dagger": {"type": "weapon", "price": 80, "atk": 5, "spd": 1, "desc": "Small, sharp, and quick."},
	"Hunter's Knife": {"type": "weapon", "price": 120, "atk": 7, "desc": "Well-balanced skinning knife."},
	"Wisp Lantern": {"type": "weapon", "price": 150, "atk": 3, "mag": 8, "desc": "A trapped wisp lashes out (boosts Magic)."},
	"Yew Longbow": {"type": "weapon", "price": 180, "atk": 9, "mag": 2, "desc": "Quiet, deadly, reliable."},
	"Woodcutter's Axe": {"type": "weapon", "price": 260, "atk": 12, "spd": -1, "desc": "Fells trees and trolls alike."},
	"Wool Cloak": {"type": "armor", "price": 0, "def": 1, "desc": "Warm, scratchy, homespun."},
	"Hide Jerkin": {"type": "armor", "price": 70, "def": 4, "desc": "Tough tanned leather."},
	"Bark Mail": {"type": "armor", "price": 160, "def": 8, "spd": -1, "desc": "Hardened bark scales sewn on leather."},
	"Ironwood Plate": {"type": "armor", "price": 280, "hp": 10, "def": 12, "spd": -2, "desc": "Plates carved from ironwood."},
	"Swift Boots": {"type": "accessory", "price": 70, "spd": 3, "desc": "Light boots for fleet feet."},
	"Owl Feather": {"type": "accessory", "price": 100, "atk": 3, "desc": "Grants an owl's keen eye."},
	"Root Talisman": {"type": "accessory", "price": 110, "def": 3, "desc": "Old roots ward off blows."},
	"Heartwood Amulet": {"type": "accessory", "price": 120, "hp": 15, "desc": "Beats softly like a second heart."},

	# ---- แผนที่ 2 "ป่าลึก" (ขายที่รถเข็นพ่อค้าเร่ ดู maps/station/station_shop.gd)
	"Sap Tonic": {"type": "use", "price": 30, "heal": 35, "desc": "Heal 35 HP."},
	"Moonflower Elixir": {"type": "use", "price": 70, "heal": 100, "desc": "Heal 100 HP."},
	"Moonsteel Sword": {"type": "weapon", "price": 220, "atk": 10, "spd": 1, "desc": "Forged under a full moon."},
	"Witchwood Staff": {"type": "weapon", "price": 300, "atk": 4, "mag": 13, "desc": "Cut from a witch's tree (boosts Magic)."},
	"Grave Maul": {"type": "weapon", "price": 360, "atk": 15, "spd": -2, "desc": "A gravedigger's heavy hammer."},
	"Shadow Shroud": {"type": "armor", "price": 220, "def": 6, "spd": 2, "desc": "Woven from dusk itself."},
	"Treant Plate": {"type": "armor", "price": 420, "hp": 15, "def": 16, "spd": -2, "desc": "Bark shed by an ancient treant."},
	"Raven Charm": {"type": "accessory", "price": 180, "mag": 3, "spd": 4, "desc": "A raven skull that whispers warnings."},
	"Stone Heart": {"type": "accessory", "price": 200, "def": 5, "hp": 10, "desc": "A heavy, cold stone that steadies you."},
}

const ITEM_SHOP_STOCK := ["Herb", "Big Herb", "Smoke Ball"] # ร้านไอเทม (ช่อง Shop)
# ร้านอาวุธ (บ้านข้างปราสาท / ช่อง Smithy) แยกตามหมวด
const SMITHY_STOCK := {
	"weapon": ["Moon Rod", "Iron Blade", "Hunter Bow", "Sun Staff", "War Axe"],
	"armor": ["Leather Vest", "Rune Robe", "Chain Mail", "Knight Plate"],
	"accessory": ["Lucky Charm", "Power Ring", "Life Pendant", "Sage Earring"],
}
const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armor", "accessory": "Accessory"}
const STAT_KEYS := ["hp", "atk", "def", "mag", "spd"]
const MAX_ITEMS := 6
const MAX_GEAR := 8 # อุปกรณ์สำรอง (ที่ยังไม่ได้สวม) เก็บได้กี่ชิ้น
const SELL_RATE := 0.5 # ขายคืนได้ครึ่งราคา


## ข้อความค่าพลังของอุปกรณ์ เช่น "ATK+6 SPD-1"
static func stat_text(item: String) -> String:
	var d: Dictionary = ITEMS[item]
	var parts := PackedStringArray()
	for k in STAT_KEYS:
		var v: int = d.get(k, 0)
		if v != 0:
			parts.append("%s%+d" % [str(k).to_upper(), v])
	return " ".join(parts)


static func sell_price(item: String) -> int:
	return int(ITEMS[item].price * SELL_RATE)

# ---------------------------------------------------------------- มอนสเตอร์
# sprite: ไฟล์สไปรต์ชีต (แถว 0 = หันหน้า, แถว 1 = หันซ้าย), frames = จำนวนเฟรมต่อแถว
# moves: น้ำหนักการสุ่มท่า บุก(attack/strike/magic) และ รับ(guard/counter/ward)
const MONSTERS := {
	"Skeleton": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.0, "tint": Color.WHITE,
		"hp": 22, "atk": 8, "def": 4, "mag": 6, "spd": 5, "exp": 14, "gold": 22,
		"offense": {"attack": 5, "strike": 2, "magic": 3},
		"defense": {"guard": 4, "counter": 2, "ward": 3},
	},
	"Goblin": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.0, "tint": Color.WHITE,
		"hp": 28, "atk": 10, "def": 5, "mag": 1, "spd": 7, "exp": 16, "gold": 30,
		"offense": {"attack": 6, "strike": 4, "magic": 0},
		"defense": {"guard": 5, "counter": 3, "ward": 1},
	},
	# ผู้คุมเมือง (ใช้สไปรต์เดิม ตัวใหญ่ขึ้น + สีเปลี่ยน)
	"Goblin Chief": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.3, "tint": Color(1.0, 0.75, 0.6),
		"hp": 60, "atk": 15, "def": 9, "mag": 2, "spd": 8, "exp": 60, "gold": 120,
		"offense": {"attack": 5, "strike": 4, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	"Bone Lord": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.35, "tint": Color(0.8, 0.8, 1.15),
		"hp": 55, "atk": 12, "def": 8, "mag": 14, "spd": 7, "exp": 70, "gold": 140,
		"offense": {"attack": 4, "strike": 2, "magic": 5},
		"defense": {"guard": 3, "counter": 2, "ward": 5},
	},
	# ---- ศัตรูบนทางเดินในแผนที่ 1 "ป่าทมิฬ" (ยังยืมสไปรต์เดิม ย้อมสีใหม่)
	"Forest Bandit": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.0, "tint": Color(0.8, 0.7, 1.25),
		"hp": 24, "atk": 9, "def": 4, "mag": 1, "spd": 6, "exp": 14, "gold": 35,
		"offense": {"attack": 6, "strike": 3, "magic": 0},
		"defense": {"guard": 4, "counter": 3, "ward": 1},
	},
	"Restless Bones": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.0, "tint": Color(0.6, 0.9, 1.35),
		"hp": 30, "atk": 10, "def": 6, "mag": 8, "spd": 5, "exp": 18, "gold": 45,
		"offense": {"attack": 4, "strike": 2, "magic": 4},
		"defense": {"guard": 4, "counter": 2, "ward": 3},
	},
	"Bog Troll": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.3, "tint": Color(0.6, 1.25, 0.6),
		"hp": 45, "atk": 13, "def": 8, "mag": 2, "spd": 6, "exp": 30, "gold": 70,
		"offense": {"attack": 5, "strike": 4, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	# ---- บอสประจำจุดต่าง ๆ ในแผนที่ 1 (ขวางทาง ชนะแล้วหายไป 3 รอบ)
	"Strangler Vine": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.3, "tint": Color(0.6, 1.4, 0.5),
		"hp": 38, "atk": 9, "def": 6, "mag": 12, "spd": 4, "exp": 26, "gold": 60,
		"offense": {"attack": 3, "strike": 2, "magic": 5},
		"defense": {"guard": 3, "counter": 2, "ward": 4},
	},
	"Marsh Wraith": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.3, "tint": Color(1.5, 0.8, 0.4),
		"hp": 40, "atk": 10, "def": 7, "mag": 13, "spd": 7, "exp": 28, "gold": 65,
		"offense": {"attack": 3, "strike": 3, "magic": 5},
		"defense": {"guard": 3, "counter": 3, "ward": 4},
	},
	"Bandit Chief": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.4, "tint": Color(0.7, 0.85, 1.4),
		"hp": 55, "atk": 14, "def": 9, "mag": 3, "spd": 7, "exp": 40, "gold": 90,
		"offense": {"attack": 5, "strike": 4, "magic": 1},
		"defense": {"guard": 5, "counter": 4, "ward": 1},
	},
	# ---- แผนที่ 2 "ป่าลึก": ศัตรูสุ่มโซนไกล
	"Will-o-Wisp": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 0.9, "tint": Color(1.2, 0.6, 1.4),
		"hp": 34, "atk": 9, "def": 6, "mag": 14, "spd": 9, "exp": 24, "gold": 55,
		"offense": {"attack": 2, "strike": 2, "magic": 6},
		"defense": {"guard": 2, "counter": 3, "ward": 5},
	},
	"Dire Wolf": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.15, "tint": Color(1.35, 0.7, 0.5),
		"hp": 48, "atk": 15, "def": 9, "mag": 2, "spd": 8, "exp": 34, "gold": 80,
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 4, "counter": 4, "ward": 1},
	},
	# ---- บอสที่ยึดหมู่บ้านในแผนที่ 2 (ชนะ = ปลดปล่อยหมู่บ้าน ได้ภาษีทุกรอบ)
	"Scarecrow King": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.4, "tint": Color(1.3, 1.15, 0.5),
		"hp": 55, "atk": 13, "def": 8, "mag": 4, "spd": 5, "exp": 40, "gold": 100,
		"offense": {"attack": 5, "strike": 3, "magic": 1},
		"defense": {"guard": 5, "counter": 2, "ward": 2},
	},
	"Frost Wendigo": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.4, "tint": Color(0.65, 1.1, 1.5),
		"hp": 65, "atk": 14, "def": 9, "mag": 12, "spd": 9, "exp": 50, "gold": 120,
		"offense": {"attack": 4, "strike": 3, "magic": 4},
		"defense": {"guard": 3, "counter": 3, "ward": 4},
	},
	"Moss Golem": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.55, "tint": Color(0.9, 0.7, 0.55),
		"hp": 80, "atk": 16, "def": 12, "mag": 2, "spd": 4, "exp": 60, "gold": 140,
		"offense": {"attack": 5, "strike": 5, "magic": 0},
		"defense": {"guard": 6, "counter": 3, "ward": 1},
	},
	"Spore Queen": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.45, "tint": Color(0.7, 1.4, 0.6),
		"hp": 80, "atk": 12, "def": 10, "mag": 18, "spd": 7, "exp": 70, "gold": 150,
		"offense": {"attack": 2, "strike": 2, "magic": 6},
		"defense": {"guard": 3, "counter": 2, "ward": 5},
	},
	"Ember Treant": {
		"sprite": "res://monsters/goblin.png", "frames": 4, "scale": 1.6, "tint": Color(1.5, 0.75, 0.35),
		"hp": 95, "atk": 18, "def": 12, "mag": 14, "spd": 8, "exp": 80, "gold": 170,
		"offense": {"attack": 4, "strike": 4, "magic": 3},
		"defense": {"guard": 4, "counter": 4, "ward": 3},
	},
	"Hollow King": {
		"sprite": "res://monsters/skeleton.png", "frames": 8, "scale": 1.9, "tint": Color(0.75, 0.45, 1.5),
		"hp": 150, "atk": 21, "def": 15, "mag": 20, "spd": 9, "exp": 150, "gold": 400,
		"offense": {"attack": 4, "strike": 3, "magic": 4},
		"defense": {"guard": 4, "counter": 3, "ward": 4},
	},
}

# มอนสเตอร์ที่สุ่มเจอในช่องต่อสู้
const WILD_MONSTERS := ["Skeleton", "Goblin"]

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
	"empty": {"color": Color(0.95, 0.95, 0.95), "name": "Empty"},
}

# เมืองที่ถูกมอนสเตอร์ยึด: ชนะผู้คุมแล้วเมืองเป็นของเรา ได้ภาษีทุกวัน
const TOWNS := {
	Vector2i(-2, 2): {"name": "Willowmere", "guard": "Goblin Chief", "tax": 20},
	Vector2i(8, 2): {"name": "Ashford", "guard": "Bone Lord", "tax": 25},
}

# ช่องพิเศษ (ช่องที่ไม่อยู่ในนี้จะสุ่มตามรูปแบบใน main.gd)
const SPECIAL_TILES := {
	Vector2i(3, -2): "castle",
	Vector2i(-2, 2): "town",
	Vector2i(8, 2): "town",
	Vector2i(3, 5): "shop",
	Vector2i(0, 0): "smithy", # หน้าบ้านร้านอาวุธ (บ้านซ้ายของปราสาท)
	Vector2i(3, -1): "empty", # หน้าปราสาท ปลอดภัย
}

# รูปแบบช่องทั่วไป วนตามลำดับ
const TILE_PATTERN := ["battle", "gold", "battle", "item", "empty", "battle", "trap", "gold", "item"]

const EXP_TO_LEVEL := 20 # exp ที่ต้องใช้ = EXP_TO_LEVEL * level
