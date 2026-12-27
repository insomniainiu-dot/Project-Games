extends SceneTree
## วาดท่าต่อสู้ของมอนสเตอร์ 10 ตัว จากแบบเดียวกับตัวบนกระดาน (monster_shapes/<id>.txt)
##   ได้ไฟล์: monsters/battle/<id>.png  12 คอลัมน์ x 8 แถว ลำดับท่าตาม ANIMS (BattleActor ใช้ลำดับเดียวกัน)
##           art/pixellab_src/monster_poses_battle/<id>.pxo  เปิดแก้ใน Pixelorama ได้ (แก้แล้ว export ทับ .png)
## Run (ต้องมีหน้าต่าง): godot --path . --script res://scripts/tools/gen_monster_battle.gd -- [only=goblin,skeleton] [force] [anims=attack,hit preview=<โฟลเดอร์>]
## ข้ามตัวที่มี .pxo แล้ว ใส่ force เพื่อวาดทับ · ใส่ preview = แค่วาดดูตัวอย่าง ไม่เขียนลงเกม
##
## ท่า = คีย์เฟรม [เฟรม, {ค่า}, จังหวะ]  ค่าที่ไม่ใส่ = ท่าตั้งการ์ด (stance)   จังหวะ: "" นุ่ม, "in" เร่งเข้า, "out" ผ่อน
##   rh / lh = ตำแหน่งมือขวา/ซ้าย (x ขวาของจอ, y สูง, z ไปข้างหน้า) · w = อาวุธ (ก้มหน้า, เอียง, หมุน) เป็นเรเดียน
##   fl / fr = เท้าก้าว · lean/twist/roll = ลำตัวก้ม/บิด/เอียง · bob = ย่อ · fwd = พุ่ง · head = (ก้ม, หัน) · fall = ล้ม

const ClassGen := preload("res://scripts/tools/gen_class_sprites.gd")
const SHAPES := "res://scripts/tools/monster_shapes/"
const OUT := "res://monsters/battle/"
const PXO := "res://art/pixellab_src/monster_poses_battle/"
const COLS := 12
const PAD := 10 # พิกเซลใต้เท้า
const ANIMS := {"stance": 8, "run": 8, "attack": 14, "skill": 14, "cast": 14, "guard": 6, "dodge": 6, "hit": 6, "death": 14}
const ZERO := {"rh": Vector3.ZERO, "lh": Vector3.ZERO, "w": Vector3.ZERO, "fl": Vector3.ZERO, "fr": Vector3.ZERO, "orb": Vector3.ZERO, "head": Vector2.ZERO,
	"lean": 0.0, "twist": 0.0, "roll": 0.0, "bob": 0.0, "fwd": 0.0, "sway": 0.0, "glow": 0.0, "open": 0.0, "fall": 0.0, "lift": 0.0, "grip": 0.0}

const DODGE := [[0, {}], [2, {"bob": -0.55, "lean": -0.42, "fwd": -0.35, "head": Vector2(0.3, 0), "fl": Vector3(0, 0, -1.0), "fr": Vector3(0, 0.3, 0.4)}, "out"],
	[3, {"bob": -0.5, "lean": -0.38, "fwd": -0.35, "head": Vector2(0.3, 0), "fl": Vector3(0, 0, -1.0), "fr": Vector3(0, 0.1, 0.4)}], [5, {}]]
const HIT := [[0, {"lean": -0.3, "twist": -0.1, "fwd": -0.15, "head": Vector2(-0.35, 0)}],
	[1, {"lean": -0.5, "twist": -0.15, "roll": 0.1, "bob": -0.3, "fwd": -0.3, "head": Vector2(-0.45, 0.1), "fl": Vector3(0, 0, -0.95)}, "out"],
	[2, {"lean": -0.42, "twist": -0.1, "roll": 0.1, "bob": -0.35, "fwd": -0.3, "head": Vector2(-0.2, 0.1), "fl": Vector3(0, 0, -0.95)}], [5, {}]]
## เข่าทรุด แล้วหงายหลัง
const DEATH := [[0, {"lean": -0.35, "head": Vector2(-0.4, 0)}], [1, {"lean": -0.5, "head": Vector2(-0.45, 0.1), "bob": -0.2}, "out"],
	[5, {"lean": 0.35, "head": Vector2(0.5, 0), "bob": -0.85, "fr": Vector3(0, 0, 0.55), "fl": Vector3(0, 0, -0.6)}],
	[7, {"lean": 0.1, "head": Vector2(0.2, 0), "bob": -0.8, "fall": -0.35, "fr": Vector3(0, 0, 0.5), "fl": Vector3(0, 0, 0)}, "in"],
	[10, {"lean": -0.1, "head": Vector2(-0.2, 0.2), "bob": -0.15, "fall": -1.5, "lift": 0.45, "fr": Vector3(0, 0.1, 0.2), "fl": Vector3(0, 0, 0.1)}, "in"],
	[11, {"lean": 0.12, "head": Vector2(0.1, 0.2), "bob": -0.15, "fall": -1.42, "lift": 0.52, "fr": Vector3(0, 0.3, 0.3), "fl": Vector3(0, 0, 0.1)}],
	[13, {"lean": 0.0, "head": Vector2(-0.1, 0.4), "bob": -0.1, "fall": -1.52, "lift": 0.42, "fr": Vector3(0, 0, 0.1), "fl": Vector3(0, 0, 0.1)}, "out"]]
## พวกชุดคลุมลอยได้: ร่างยวบลงไปกองกับพื้น
const CRUMPLE := [[0, {"lean": -0.25, "head": Vector2(-0.4, 0)}], [2, {"lean": -0.35, "roll": 0.1, "head": Vector2(-0.45, 0.1), "bob": 0.2}, "out"],
	[6, {"lean": 0.15, "roll": 0.1, "head": Vector2(0.5, 0), "bob": -0.9}, "in"], [10, {"lean": 0.35, "roll": 0.2, "head": Vector2(0.7, 0.2), "bob": -2.0, "glow": -0.4}, "in"], [13, {"lean": 0.42, "roll": 0.25, "head": Vector2(0.8, 0.3), "bob": -2.2, "glow": -0.8}, "out"]]

## โครงแต่ละตัว: rh/lh = มือในแบบ, sh = หัวไหล่ซ้าย, arm = ความยาวแขน, grip = จุดจับด้ามของมือซ้าย (เทียบมือขวา)
const RIGS := {
	"goblin": {
		"size": Vector2i(130, 96), "yaw": 52.0, "rh": Vector3(-1.25, 1.5, 0.95), "lh": Vector3(1.25, 1.55, 0.7), "sh": Vector3(0.85, 2.6, 0.2), "arm": 1.58,
		"stance": {"rh": Vector3(-1.0, 1.9, 1.4), "lh": Vector3(1.2, 1.8, 0.7), "w": Vector3(0.35, -0.25, 0.5), "fr": Vector3(0, 0, 0.5), "fl": Vector3(0, 0, -0.5), "bob": -0.22, "lean": 0.08},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.4, 3.5, -0.7), "lh": Vector3(1.0, 2.4, 1.3), "w": Vector3(-0.8, -0.2, 0.4), "lean": -0.16, "twist": -0.3, "bob": -0.45, "fwd": -0.3}, "out"],
			[5, {"rh": Vector3(-1.4, 3.6, -0.8), "lh": Vector3(1.0, 2.4, 1.4), "w": Vector3(-1.0, -0.2, 0.4), "lean": -0.2, "twist": -0.35, "bob": -0.5, "fwd": -0.35}],
			[7, {"rh": Vector3(-0.8, 3.6, 1.2), "lh": Vector3(1.4, 2.0, 0.0), "w": Vector3(0.6, 0.0, 0.4), "lean": 0.15, "bob": -0.05, "fwd": 0.4, "lift": 0.15, "fr": Vector3(0, 0.5, 0.9)}, "in"],
			[8, {"rh": Vector3(-0.6, 2.4, 1.7), "lh": Vector3(1.4, 2.4, -0.6), "w": Vector3(1.1, 0.1, 0.2), "lean": 0.4, "twist": 0.2, "bob": -0.5, "fwd": 0.7, "fr": Vector3(0, 0, 1.1), "fl": Vector3(0, 0, -0.9)}],
			[10, {"rh": Vector3(-0.2, 1.6, 1.4), "lh": Vector3(1.4, 2.3, -0.7), "w": Vector3(1.6, 0.3, 0.1), "lean": 0.48, "twist": 0.3, "bob": -0.55, "fwd": 0.7, "fr": Vector3(0, 0, 1.1), "fl": Vector3(0, 0, -0.9)}, "out"], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.5, 2.6, 1.5), "lh": Vector3(0.6, 2.4, 1.4), "w": Vector3(0.0, 0.9, 0.3), "bob": -0.6, "lean": -0.05, "head": Vector2(0.25, 0)}, "out"], [5, {"rh": Vector3(-0.5, 2.55, 1.5), "lh": Vector3(0.6, 2.35, 1.4), "w": Vector3(0.0, 0.9, 0.3), "bob": -0.55, "lean": -0.05, "head": Vector2(0.25, 0)}]],
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
	"goblin_chief": {
		"size": Vector2i(200, 144), "yaw": 48.0, "rh": Vector3(-1.75, 1.7, 0.95), "lh": Vector3(1.7, 1.45, 0.65), "sh": Vector3(1.05, 2.75, 0.1), "arm": 2.0, "grip": Vector3(0.18, -0.95, 0.05),
		"stance": {"rh": Vector3(-1.2, 2.2, 1.3), "lh": Vector3(1.0, 1.5, 1.2), "w": Vector3(0.15, 0.35, 0.3), "grip": 1.0, "fr": Vector3(0, 0, 0.45), "fl": Vector3(0, 0, -0.45), "bob": -0.15, "lean": 0.05},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.4, 3.6, -0.6), "w": Vector3(-0.9, 0.2, 0.3), "grip": 1.0, "lean": -0.18, "twist": -0.3, "bob": -0.35, "fwd": -0.25}, "out"],
			[5, {"rh": Vector3(-1.4, 3.7, -0.7), "w": Vector3(-1.05, 0.2, 0.3), "grip": 1.0, "lean": -0.22, "twist": -0.35, "bob": -0.38, "fwd": -0.3}],
			[7, {"rh": Vector3(-0.9, 3.9, 1.3), "w": Vector3(0.45, 0.2, 0.2), "grip": 1.0, "lean": 0.12, "bob": -0.05, "fwd": 0.3, "fr": Vector3(0, 0.4, 0.8)}, "in"],
			[8, {"rh": Vector3(-0.6, 3.0, 1.9), "w": Vector3(1.3, 0.2, 0.1), "grip": 1.0, "lean": 0.36, "twist": 0.15, "bob": -0.4, "fwd": 0.55, "fr": Vector3(0, 0, 0.95), "fl": Vector3(0, 0, -0.7)}],
			[10, {"rh": Vector3(-0.5, 2.8, 1.8), "w": Vector3(1.45, 0.2, 0.1), "grip": 1.0, "lean": 0.42, "twist": 0.2, "bob": -0.45, "fwd": 0.55, "fr": Vector3(0, 0, 0.95), "fl": Vector3(0, 0, -0.7)}, "out"], [13, {}]],
		"skill": [[0, {}], [3, {"rh": Vector3(-1.0, 3.2, 0.4), "w": Vector3(-0.5, 0.2, 0.2), "grip": 1.0, "lean": 0.12, "bob": -0.6, "fwd": -0.2}],
			[5, {"rh": Vector3(-0.8, 4.5, -0.5), "w": Vector3(-1.3, 0.15, 0.2), "grip": 1.0, "lean": -0.25, "bob": -0.1, "fwd": -0.2, "head": Vector2(-0.2, 0)}, "out"],
			[7, {"rh": Vector3(-0.7, 4.6, 0.3), "w": Vector3(-0.7, 0.15, 0.1), "grip": 1.0, "lean": -0.1, "lift": 0.9, "fwd": 0.5, "fr": Vector3(0, 0.6, 0.7), "fl": Vector3(0, 0.2, -0.8)}, "out"],
			[8, {"rh": Vector3(-0.5, 3.1, 2.0), "w": Vector3(1.4, 0.2, 0.0), "grip": 1.0, "lean": 0.55, "bob": -0.6, "fwd": 0.8, "fr": Vector3(0, 0, 0.8), "fl": Vector3(0, 0, -0.7)}],
			[10, {"rh": Vector3(-0.5, 3.0, 2.0), "w": Vector3(1.45, 0.2, 0.0), "grip": 1.0, "lean": 0.6, "bob": -0.7, "fwd": 0.8, "fr": Vector3(0, 0, 0.8), "fl": Vector3(0, 0, -0.7)}, "out"], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-1.0, 2.7, 1.5), "w": Vector3(0.1, 1.15, 0.2), "grip": 1.0, "bob": -0.45, "lean": -0.06, "head": Vector2(0.2, 0)}, "out"], [5, {"rh": Vector3(-1.0, 2.65, 1.5), "w": Vector3(0.1, 1.15, 0.2), "grip": 1.0, "bob": -0.42, "lean": -0.06, "head": Vector2(0.2, 0)}]],
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
	"skeleton": {
		"size": Vector2i(150, 116), "yaw": 50.0, "rh": Vector3(-1.5, 2.15, 0.7), "lh": Vector3(1.15, 1.9, 0.55), "sh": Vector3(0.68, 3.5, 0.0), "arm": 1.78,
		"stance": {"rh": Vector3(-1.0, 2.5, 1.2), "lh": Vector3(1.1, 2.3, 0.7), "w": Vector3(0.3, -0.1, 0.8), "fr": Vector3(0, 0, 0.5), "fl": Vector3(0, 0, -0.55), "bob": -0.2, "lean": 0.08},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.1, 4.4, -0.8), "lh": Vector3(0.8, 3.0, 1.4), "w": Vector3(-0.3, -0.1, 0.8), "lean": -0.16, "twist": -0.3, "bob": -0.35, "fwd": -0.3}, "out"],
			[5, {"rh": Vector3(-1.1, 4.5, -0.9), "lh": Vector3(0.8, 3.0, 1.5), "w": Vector3(-0.45, -0.1, 0.8), "lean": -0.2, "twist": -0.35, "bob": -0.4, "fwd": -0.35}],
			[7, {"rh": Vector3(-0.6, 4.4, 1.2), "lh": Vector3(1.2, 2.6, 0.0), "w": Vector3(0.6, 0.0, 0.7), "lean": 0.14, "bob": -0.05, "fwd": 0.4, "fr": Vector3(0, 0.5, 0.9)}, "in"],
			[8, {"rh": Vector3(-0.4, 2.8, 1.6), "lh": Vector3(1.2, 2.8, -0.7), "w": Vector3(1.15, 0.05, 0.3), "lean": 0.36, "twist": 0.2, "bob": -0.5, "fwd": 0.75, "fr": Vector3(0, 0, 1.15), "fl": Vector3(0, 0, -0.95)}],
			[10, {"rh": Vector3(0.0, 2.0, 1.2), "lh": Vector3(1.2, 2.7, -0.8), "w": Vector3(1.6, 0.2, 0.2), "lean": 0.42, "twist": 0.3, "bob": -0.55, "fwd": 0.75, "fr": Vector3(0, 0, 1.15), "fl": Vector3(0, 0, -0.95)}, "out"], [13, {}]],
		"cast": [[0, {}], [4, {"rh": Vector3(-1.2, 2.4, -0.3), "lh": Vector3(0.6, 3.0, 0.9), "w": Vector3(-0.4, -0.3, 0.6), "glow": 0.7, "lean": -0.12, "twist": 0.25, "bob": -0.3, "fwd": -0.2}, "out"],
			[6, {"rh": Vector3(-1.2, 2.3, -0.5), "lh": Vector3(0.8, 3.2, 0.5), "w": Vector3(-0.5, -0.3, 0.6), "glow": 1.0, "lean": -0.2, "twist": 0.35, "bob": -0.35, "fwd": -0.3}],
			[8, {"rh": Vector3(-1.3, 2.3, -0.7), "lh": Vector3(0.3, 3.5, 1.75), "w": Vector3(-0.6, -0.3, 0.6), "glow": 1.15, "lean": 0.25, "twist": -0.2, "bob": -0.3, "fwd": 0.35, "fr": Vector3(0, 0, 0.8), "fl": Vector3(0, 0, -0.7)}, "in"],
			[9, {"rh": Vector3(-1.3, 2.3, -0.7), "lh": Vector3(0.3, 3.5, 1.75), "w": Vector3(-0.6, -0.3, 0.6), "lean": 0.28, "twist": -0.25, "bob": -0.32, "fwd": 0.35, "fr": Vector3(0, 0, 0.8), "fl": Vector3(0, 0, -0.7)}],
			[10, {"rh": Vector3(-1.3, 2.3, -0.6), "lh": Vector3(0.3, 3.4, 1.7), "w": Vector3(-0.5, -0.3, 0.6), "lean": 0.25, "twist": -0.2, "bob": -0.3, "fwd": 0.3, "fr": Vector3(0, 0, 0.8), "fl": Vector3(0, 0, -0.7)}], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.5, 3.1, 1.5), "lh": Vector3(0.5, 2.9, 1.4), "w": Vector3(0.0, 0.9, 0.4), "bob": -0.5, "lean": -0.05, "head": Vector2(0.2, 0)}, "out"], [5, {"rh": Vector3(-0.5, 3.05, 1.5), "lh": Vector3(0.5, 2.85, 1.4), "w": Vector3(0.0, 0.9, 0.4), "bob": -0.46, "lean": -0.05, "head": Vector2(0.2, 0)}]],
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
	"bone_lord": {
		"size": Vector2i(190, 140), "yaw": 44.0, "rh": Vector3(-1.95, 2.95, 1.0), "lh": Vector3(1.75, 3.1, 1.15), "sh": Vector3(1.15, 4.1, 0.1), "arm": 2.2,
		"stance": {"rh": Vector3(-1.7, 3.0, 1.3), "lh": Vector3(1.6, 3.2, 1.2), "w": Vector3(0.08, 0.0, 0.0)},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.7, 4.6, -0.3), "lh": Vector3(1.0, 3.6, 1.7), "w": Vector3(-0.75, 0.0, 0.0), "lean": -0.14, "twist": -0.3, "bob": 0.15, "fwd": -0.3}, "out"],
			[5, {"rh": Vector3(-1.7, 4.7, -0.4), "lh": Vector3(1.0, 3.6, 1.8), "w": Vector3(-0.9, 0.0, 0.0), "lean": -0.18, "twist": -0.35, "bob": 0.2, "fwd": -0.35}],
			[7, {"rh": Vector3(-1.2, 4.6, 1.5), "lh": Vector3(1.6, 3.2, 0.3), "w": Vector3(0.35, 0.0, 0.0), "lean": 0.12, "bob": 0.1, "fwd": 0.4}, "in"],
			[8, {"rh": Vector3(-0.9, 3.4, 2.0), "lh": Vector3(1.8, 3.4, -0.3), "w": Vector3(1.2, 0.0, 0.0), "lean": 0.3, "twist": 0.2, "bob": -0.15, "fwd": 0.7}],
			[10, {"rh": Vector3(-0.8, 3.0, 1.9), "lh": Vector3(1.8, 3.3, -0.4), "w": Vector3(1.3, 0.0, 0.0), "lean": 0.34, "twist": 0.25, "bob": -0.2, "fwd": 0.7}, "out"], [13, {}]],
		"cast": [[0, {}], [4, {"rh": Vector3(-1.8, 4.0, 0.9), "lh": Vector3(1.1, 4.5, 1.2), "w": Vector3(-0.15, 0.0, 0.0), "glow": 0.7, "lean": -0.1, "bob": 0.35, "head": Vector2(-0.15, 0)}, "out"],
			[6, {"rh": Vector3(-1.8, 4.2, 0.8), "lh": Vector3(1.0, 4.9, 0.9), "w": Vector3(-0.25, 0.0, 0.0), "glow": 1.1, "lean": -0.16, "bob": 0.45, "head": Vector2(-0.2, 0)}],
			[8, {"rh": Vector3(-1.4, 3.4, 1.8), "lh": Vector3(0.6, 4.0, 2.2), "w": Vector3(0.5, 0.0, 0.0), "glow": 1.3, "lean": 0.22, "bob": 0.0, "fwd": 0.4, "head": Vector2(0.1, 0)}, "in"],
			[9, {"rh": Vector3(-1.4, 3.3, 1.8), "lh": Vector3(0.6, 4.0, 2.2), "w": Vector3(0.55, 0.0, 0.0), "glow": -0.4, "lean": 0.24, "fwd": 0.42, "head": Vector2(0.1, 0)}],
			[10, {"rh": Vector3(-1.4, 3.3, 1.7), "lh": Vector3(0.7, 3.9, 2.1), "w": Vector3(0.5, 0.0, 0.0), "glow": -0.4, "lean": 0.2, "fwd": 0.4}], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.7, 3.5, 2.0), "lh": Vector3(0.7, 3.8, 1.9), "w": Vector3(0.0, 0.7, 0.0), "glow": 0.4, "bob": -0.15, "lean": -0.06}, "out"], [5, {"rh": Vector3(-0.7, 3.45, 2.0), "lh": Vector3(0.7, 3.75, 1.9), "w": Vector3(0.0, 0.7, 0.0), "glow": 0.3, "bob": -0.12, "lean": -0.06}]],
		"robed": true, "dodge": DODGE, "hit": HIT, "death": CRUMPLE,
	},
	"dust_stalker": {
		"size": Vector2i(170, 104), "yaw": 56.0, "rh": Vector3.ZERO, "lh": Vector3.ZERO,
		"stance": {"bob": -0.12, "open": 0.12},
		"attack": [[0, {}], [4, {"bob": -0.6, "fwd": -0.7, "lean": 0.1, "head": Vector2(-0.15, 0), "open": 0.2, "sway": 0.3, "fl": Vector3(0, 0, 0.55), "fr": Vector3(0, 0, -0.5)}, "out"],
			[5, {"bob": -0.68, "fwd": -0.8, "lean": 0.12, "head": Vector2(-0.2, 0), "open": 0.35, "sway": 0.35, "fl": Vector3(0, 0, 0.6), "fr": Vector3(0, 0, -0.6)}],
			[7, {"bob": 0.15, "fwd": 0.6, "lift": 0.8, "lean": -0.38, "head": Vector2(-0.1, 0), "open": 0.95, "sway": -0.3, "fl": Vector3(0, 0.8, 1.0), "fr": Vector3(0, 0.0, -0.7)}, "in"],
			[8, {"bob": -0.1, "fwd": 1.1, "lift": 0.25, "lean": 0.05, "head": Vector2(0.35, 0), "open": 0.1, "sway": -0.4, "fl": Vector3(0, 0.0, 0.5), "fr": Vector3(0, 0.2, -0.6)}],
			[9, {"bob": -0.45, "fwd": 1.1, "lean": 0.08, "head": Vector2(0.4, 0.35), "open": 0.05, "fl": Vector3(0, 0, 0.45), "fr": Vector3(0, 0, -0.1)}],
			[10, {"bob": -0.4, "fwd": 1.0, "lean": 0.05, "head": Vector2(0.3, -0.35), "open": 0.05, "fl": Vector3(0, 0, 0.45), "fr": Vector3(0, 0, -0.1)}], [13, {}]],
		"guard": [[0, {}], [2, {"bob": -0.65, "fwd": -0.3, "lean": 0.1, "head": Vector2(0.35, 0), "open": 0.4, "sway": 0.3}, "out"], [5, {"bob": -0.6, "fwd": -0.3, "lean": 0.1, "head": Vector2(0.35, 0), "open": 0.4, "sway": 0.2}]],
		"dodge": [[0, {}], [2, {"bob": 0.1, "fwd": -0.5, "lift": 0.5, "lean": -0.3, "fl": Vector3(0, 0.6, 0.1), "sway": 0.4}, "out"], [3, {"bob": -0.2, "fwd": -0.5, "lift": 0.2, "lean": -0.2, "fl": Vector3(0, 0.3, 0.1), "sway": 0.2}], [5, {}]],
		"hit": [[0, {"lean": -0.2, "fwd": -0.2, "head": Vector2(-0.4, 0.3), "open": 0.7}], [1, {"lean": -0.28, "roll": 0.2, "fwd": -0.35, "bob": -0.1, "head": Vector2(-0.5, 0.5), "open": 0.9, "sway": 0.4, "fl": Vector3(0, 0.4, -0.2)}, "out"], [2, {"lean": -0.15, "roll": 0.15, "fwd": -0.35, "bob": -0.25, "head": Vector2(-0.2, 0.4), "open": 0.6, "sway": 0.3}], [5, {}]],
		"death": [[0, {"lean": -0.2, "head": Vector2(-0.4, 0.3), "open": 0.8}], [2, {"lean": -0.35, "roll": 0.2, "head": Vector2(-0.6, 0.3), "open": 1.0, "bob": -0.1, "fl": Vector3(0, 0.5, 0.0)}, "out"],
			[7, {"lean": 0.12, "roll": 0.2, "head": Vector2(0.3, 0.2), "open": 0.4, "bob": -0.8, "fl": Vector3(0, 0, 0.8), "fr": Vector3(0, 0, -0.5)}, "in"],
			[10, {"lean": 0.1, "roll": 0.3, "head": Vector2(0.55, 0.3), "open": 0.5, "bob": -1.15, "fl": Vector3(0, 0, 1.0), "fr": Vector3(0, 0, -0.8)}, "in"], [13, {"lean": 0.1, "roll": 0.35, "head": Vector2(0.6, 0.35), "open": 0.55, "bob": -1.2, "fl": Vector3(0, 0, 1.0), "fr": Vector3(0, 0, -0.8)}, "out"]],
	},
	"rockhide_grazer": {
		"size": Vector2i(190, 136), "yaw": 56.0, "rh": Vector3.ZERO, "lh": Vector3.ZERO,
		"stance": {"head": Vector2(0.1, 0)},
		"attack": [[0, {}], [4, {"fwd": -0.6, "bob": -0.25, "lean": 0.05, "head": Vector2(0.55, 0), "fl": Vector3(0, 0.0, 0.3), "fr": Vector3(0, 0.5, -0.2)}, "out"],
			[5, {"fwd": -0.7, "bob": -0.3, "lean": 0.06, "head": Vector2(0.6, 0), "fl": Vector3(0, 0, 0.35)}],
			[7, {"fwd": 0.5, "bob": -0.2, "lean": 0.08, "head": Vector2(0.55, 0), "fl": Vector3(0, 0.3, 0.5), "fr": Vector3(0, 0, 0.1)}, "in"],
			[8, {"fwd": 1.0, "bob": 0.0, "lean": -0.12, "head": Vector2(-0.35, 0), "fl": Vector3(0, 0, 0.2), "fr": Vector3(0, 0.25, 0.3)}],
			[10, {"fwd": 1.0, "bob": 0.05, "lean": -0.16, "head": Vector2(-0.6, 0.15), "fl": Vector3(0, 0, 0.2), "fr": Vector3(0, 0.3, 0.3)}, "out"], [13, {}]],
		"skill": [[0, {}], [2, {"bob": -0.3, "head": Vector2(0.4, 0), "fwd": -0.2}], [5, {"lean": -0.5, "bob": 0.0, "fwd": -0.5, "head": Vector2(-0.1, 0), "fl": Vector3(0, 1.9, 0.0), "fr": Vector3(0, 1.6, -0.2)}, "out"],
			[7, {"lean": -0.42, "bob": 0.05, "fwd": 0.1, "head": Vector2(0.15, 0), "fl": Vector3(0, 1.8, 0.4), "fr": Vector3(0, 1.7, 0.4)}],
			[8, {"lean": 0.08, "bob": -0.35, "fwd": 0.5, "head": Vector2(0.5, 0), "fl": Vector3(0, 0, 0.4), "fr": Vector3(0, 0, 0.4)}],
			[10, {"lean": 0.1, "bob": -0.4, "fwd": 0.5, "head": Vector2(0.55, 0), "fl": Vector3(0, 0, 0.4), "fr": Vector3(0, 0, 0.4)}, "out"], [13, {}]],
		"guard": [[0, {}], [2, {"bob": -0.55, "lean": 0.05, "head": Vector2(0.65, 0)}, "out"], [5, {"bob": -0.5, "lean": 0.05, "head": Vector2(0.62, 0)}]],
		"dodge": [[0, {}], [2, {"fwd": -0.5, "lean": -0.12, "bob": -0.1, "head": Vector2(0.2, 0.3), "fl": Vector3(0, 0.3, -0.2)}, "out"], [3, {"fwd": -0.5, "lean": -0.08, "bob": -0.15, "head": Vector2(0.2, 0.3)}], [5, {}]],
		"hit": [[0, {"lean": -0.08, "fwd": -0.15, "head": Vector2(-0.3, 0.3)}], [1, {"lean": -0.12, "roll": 0.08, "fwd": -0.3, "head": Vector2(-0.45, 0.45), "fl": Vector3(0, 0.3, -0.2)}, "out"], [2, {"lean": -0.06, "roll": 0.08, "fwd": -0.3, "bob": -0.15, "head": Vector2(-0.2, 0.4)}], [5, {}]],
		"death": [[0, {"head": Vector2(-0.4, 0.3)}], [2, {"lean": -0.15, "head": Vector2(-0.55, 0.3), "fl": Vector3(0, 0.4, 0)}, "out"], [6, {"lean": 0.22, "roll": 0.05, "bob": -0.5, "head": Vector2(0.3, 0.1), "fl": Vector3(0, 0, 0.5), "fr": Vector3(0, 0, 0.4)}, "in"],
			[10, {"lean": 0.05, "roll": 0.12, "bob": -1.35, "head": Vector2(0.35, 0.2), "fl": Vector3(0, 0, 0.6), "fr": Vector3(0, 0, 0.5)}, "in"], [13, {"lean": 0.05, "roll": 0.13, "bob": -1.4, "head": Vector2(0.4, 0.25), "fl": Vector3(0, 0, 0.6), "fr": Vector3(0, 0, 0.5)}, "out"]],
	},
	"ash_trooper": {
		"size": Vector2i(176, 124), "yaw": 52.0, "rh": Vector3(-1.45, 2.25, 0.65), "lh": Vector3(1.32, 1.8, 0.35), "sh": Vector3(0.966, 2.98, 0.0), "arm": 1.62,
		"stance": {"rh": Vector3(-1.1, 2.0, 1.1), "lh": Vector3(1.2, 2.0, 0.8), "w": Vector3(0.75, 0.0, 0.0), "fr": Vector3(0, 0, 0.5), "fl": Vector3(0, 0, -0.55), "bob": -0.2, "lean": 0.06},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.5, 2.9, -0.9), "lh": Vector3(0.7, 2.7, 1.4), "w": Vector3(1.35, 0.0, 0.0), "lean": -0.12, "twist": -0.35, "bob": -0.4, "fwd": -0.35}, "out"],
			[5, {"rh": Vector3(-1.5, 2.9, -1.1), "lh": Vector3(0.7, 2.7, 1.5), "w": Vector3(1.4, 0.0, 0.0), "lean": -0.16, "twist": -0.4, "bob": -0.45, "fwd": -0.45}],
			[7, {"rh": Vector3(-1.1, 2.8, 0.9), "lh": Vector3(1.3, 2.2, 0.0), "w": Vector3(1.5, 0.0, 0.0), "lean": 0.12, "twist": -0.05, "bob": -0.2, "fwd": 0.4, "fr": Vector3(0, 0.4, 1.0)}, "in"],
			[8, {"rh": Vector3(-0.7, 2.8, 1.6), "lh": Vector3(1.4, 2.3, -0.7), "w": Vector3(1.57, 0.0, 0.0), "lean": 0.3, "twist": 0.2, "bob": -0.5, "fwd": 0.85, "fr": Vector3(0, 0, 1.25), "fl": Vector3(0, 0, -1.0)}],
			[10, {"rh": Vector3(-0.7, 2.8, 1.6), "lh": Vector3(1.4, 2.3, -0.7), "w": Vector3(1.6, 0.0, 0.0), "lean": 0.32, "twist": 0.22, "bob": -0.52, "fwd": 0.85, "fr": Vector3(0, 0, 1.25), "fl": Vector3(0, 0, -1.0)}, "out"], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.6, 2.6, 1.4), "lh": Vector3(0.5, 2.3, 1.4), "w": Vector3(0.0, -0.75, 0.0), "bob": -0.5, "lean": -0.05, "head": Vector2(0.2, 0)}, "out"], [5, {"rh": Vector3(-0.6, 2.55, 1.4), "lh": Vector3(0.5, 2.25, 1.4), "w": Vector3(0.0, -0.75, 0.0), "bob": -0.46, "lean": -0.05, "head": Vector2(0.2, 0)}]],
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
	"dune_raider": {
		"size": Vector2i(136, 100), "yaw": 52.0, "rh": Vector3(-1.38, 1.85, 0.55), "lh": Vector3(1.3, 1.8, 0.4), "sh": Vector3(0.92, 2.98, 0.0), "arm": 1.58,
		"stance": {"rh": Vector3(-0.9, 2.1, 1.2), "lh": Vector3(1.2, 2.0, 0.7), "w": Vector3(0.6, 0.0, 0.7), "fr": Vector3(0, 0, 0.5), "fl": Vector3(0, 0, -0.55), "bob": -0.25, "lean": 0.12},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.2, 3.9, -0.7), "lh": Vector3(0.8, 2.6, 1.3), "w": Vector3(-0.7, 0.0, 0.6), "lean": -0.14, "twist": -0.3, "bob": -0.4, "fwd": -0.3}, "out"],
			[5, {"rh": Vector3(-1.2, 4.0, -0.8), "lh": Vector3(0.8, 2.6, 1.4), "w": Vector3(-0.9, 0.0, 0.6), "lean": -0.18, "twist": -0.35, "bob": -0.45, "fwd": -0.35}],
			[7, {"rh": Vector3(-0.7, 3.8, 1.1), "lh": Vector3(1.3, 2.2, 0.0), "w": Vector3(0.7, 0.0, 0.5), "lean": 0.15, "bob": -0.05, "fwd": 0.4, "fr": Vector3(0, 0.45, 0.9)}, "in"],
			[8, {"rh": Vector3(-0.6, 2.8, 1.5), "lh": Vector3(1.4, 2.4, -0.7), "w": Vector3(1.1, 0.0, 0.0), "lean": 0.36, "twist": 0.2, "bob": -0.48, "fwd": 0.7, "fr": Vector3(0, 0, 1.1), "fl": Vector3(0, 0, -0.9)}],
			[10, {"rh": Vector3(-0.2, 2.2, 1.4), "lh": Vector3(1.4, 2.3, -0.8), "w": Vector3(1.6, 0.1, 0.0), "lean": 0.42, "twist": 0.3, "bob": -0.52, "fwd": 0.7, "fr": Vector3(0, 0, 1.1), "fl": Vector3(0, 0, -0.9)}, "out"], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.5, 2.9, 1.3), "lh": Vector3(0.5, 2.7, 1.3), "w": Vector3(0.0, 0.8, 0.3), "bob": -0.55, "lean": -0.05, "head": Vector2(0.2, 0)}, "out"], [5, {"rh": Vector3(-0.5, 2.85, 1.3), "lh": Vector3(0.5, 2.65, 1.3), "w": Vector3(0.0, 0.8, 0.3), "bob": -0.5, "lean": -0.05, "head": Vector2(0.2, 0)}]],
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
	"veiled_oracle": {
		"size": Vector2i(170, 128), "yaw": 42.0, "rh": Vector3(-1.75, 2.75, 0.85), "lh": Vector3(1.75, 2.75, 0.85), "sh": Vector3(1.05, 3.7, 0.0), "arm": 2.15,
		"stance": {},
		"attack": [[0, {}], [4, {"rh": Vector3(-1.5, 3.4, -0.7), "lh": Vector3(1.5, 3.4, -0.4), "orb": Vector3(0, 0.6, -0.5), "glow": 0.3, "lean": -0.16, "bob": 0.25, "fwd": -0.35}, "out"],
			[5, {"rh": Vector3(-1.5, 3.5, -0.8), "lh": Vector3(1.5, 3.5, -0.5), "orb": Vector3(0, 0.7, -0.6), "glow": 0.4, "lean": -0.2, "bob": 0.3, "fwd": -0.4}],
			[7, {"rh": Vector3(-1.2, 3.6, 1.2), "lh": Vector3(1.2, 3.6, 1.2), "orb": Vector3(0, 0.6, 0.4), "glow": 0.5, "lean": 0.1, "bob": 0.1, "fwd": 0.3}, "in"],
			[8, {"rh": Vector3(-0.8, 3.1, 1.9), "lh": Vector3(0.8, 3.1, 1.9), "orb": Vector3(0, 0.2, 1.3), "glow": 0.9, "lean": 0.3, "bob": -0.15, "fwd": 0.7}],
			[10, {"rh": Vector3(-0.8, 3.0, 1.9), "lh": Vector3(0.8, 3.0, 1.9), "orb": Vector3(0, 0.1, 1.1), "glow": 0.2, "lean": 0.32, "bob": -0.18, "fwd": 0.7}, "out"], [13, {}]],
		"cast": [[0, {}], [4, {"rh": Vector3(-2.0, 4.8, 0.5), "lh": Vector3(2.0, 4.8, 0.5), "orb": Vector3(0, 1.0, 0.0), "glow": 0.5, "lean": -0.1, "bob": 0.5, "head": Vector2(-0.15, 0)}, "out"],
			[6, {"rh": Vector3(-2.0, 5.1, 0.3), "lh": Vector3(2.0, 5.1, 0.3), "orb": Vector3(0, 1.3, -0.1), "glow": 0.9, "lean": -0.15, "bob": 0.65, "head": Vector2(-0.2, 0)}],
			[8, {"rh": Vector3(-0.9, 3.6, 2.0), "lh": Vector3(0.9, 3.6, 2.0), "orb": Vector3(0, 0.6, 0.9), "glow": 1.0, "lean": 0.22, "bob": 0.1, "fwd": 0.4, "head": Vector2(0.1, 0)}, "in"],
			[9, {"rh": Vector3(-0.9, 3.6, 2.0), "lh": Vector3(0.9, 3.6, 2.0), "orb": Vector3(0, 0.6, 0.9), "glow": -0.5, "lean": 0.24, "bob": 0.05, "fwd": 0.42, "head": Vector2(0.1, 0)}],
			[10, {"rh": Vector3(-1.0, 3.5, 1.9), "lh": Vector3(1.0, 3.5, 1.9), "orb": Vector3(0, 0.4, 0.6), "glow": -0.4, "lean": 0.2, "bob": 0.0, "fwd": 0.4}], [13, {}]],
		"guard": [[0, {}], [2, {"rh": Vector3(-0.6, 3.6, 1.6), "lh": Vector3(0.6, 3.4, 1.7), "orb": Vector3(0, 0.6, 0.6), "glow": 0.4, "bob": -0.1, "lean": -0.06, "head": Vector2(0.15, 0)}, "out"], [5, {"rh": Vector3(-0.6, 3.55, 1.6), "lh": Vector3(0.6, 3.35, 1.7), "orb": Vector3(0, 0.6, 0.6), "glow": 0.3, "bob": -0.08, "lean": -0.06, "head": Vector2(0.15, 0)}]],
		"robed": true, "dodge": DODGE, "hit": HIT, "death": CRUMPLE,
	},
	"raider_warlord": {
		"size": Vector2i(196, 140), "yaw": 48.0, "rh": Vector3(-1.95, 1.95, 0.75), "lh": Vector3(1.85, 1.6, 0.45), "sh": Vector3(1.25, 2.98, 0.0), "arm": 1.95, "grip": Vector3(0.1, -1.0, 0.05),
		"stance": {"rh": Vector3(-1.2, 2.3, 1.3), "lh": Vector3(1.0, 1.6, 1.1), "w": Vector3(0.15, 0.35, 0.3), "grip": 1.0, "fr": Vector3(0, 0, 0.45), "fl": Vector3(0, 0, -0.45), "bob": -0.15, "lean": 0.05},
		"attack": [[0, {}], [4, {"rh": Vector3(-2.5, 3.2, -0.7), "lh": Vector3(0.6, 2.7, 1.5), "w": Vector3(-0.6, -0.5, 0.0), "lean": -0.1, "twist": -0.6, "bob": -0.4, "fwd": -0.25}, "out"],
			[5, {"rh": Vector3(-2.5, 3.2, -0.9), "lh": Vector3(0.6, 2.7, 1.6), "w": Vector3(-0.75, -0.5, 0.0), "lean": -0.12, "twist": -0.7, "bob": -0.45, "fwd": -0.3}],
			[7, {"rh": Vector3(-1.7, 3.3, 1.2), "lh": Vector3(1.6, 2.4, 0.5), "w": Vector3(0.7, -0.4, 0.0), "lean": 0.1, "twist": -0.1, "bob": -0.2, "fwd": 0.3, "fr": Vector3(0, 0.35, 0.8)}, "in"],
			[8, {"rh": Vector3(-0.9, 2.9, 1.9), "lh": Vector3(1.8, 2.4, -0.4), "w": Vector3(1.35, -0.1, 0.0), "lean": 0.24, "twist": 0.2, "bob": -0.4, "fwd": 0.6, "fr": Vector3(0, 0, 0.95), "fl": Vector3(0, 0, -0.7)}],
			[10, {"rh": Vector3(-0.4, 2.6, 1.8), "lh": Vector3(1.8, 2.4, -0.7), "w": Vector3(1.5, 0.1, 0.2), "lean": 0.28, "twist": 0.4, "bob": -0.45, "fwd": 0.6, "fr": Vector3(0, 0, 0.95), "fl": Vector3(0, 0, -0.7)}, "out"], [13, {}]],
		"skill": "goblin_chief", "guard": "goblin_chief",
		"dodge": DODGE, "hit": HIT, "death": DEATH,
	},
}


func _initialize() -> void:
	var only: PackedStringArray = []
	var anims: Array = ANIMS.keys()
	var force := false
	var preview := ""
	for a in OS.get_cmdline_user_args():
		if a == "force": force = true
		if a.begins_with("only="): only = a.substr(5).split(",")
		if a.begins_with("anims="): anims = Array(a.substr(6).split(","))
		if a.begins_with("preview="): preview = a.substr(8)
	for id: String in RIGS:
		if not only.is_empty() and not only.has(id):
			continue
		if preview == "" and FileAccess.file_exists(PXO + id + ".pxo") and not force:
			print("skip (exists): ", id)
			continue
		var frames := await _render(id, anims)
		if preview != "":
			_sheet(frames, frames[0].get_size(), 7).save_png("%s/%s_%s.png" % [preview, id, "_".join(anims)])
		else:
			_save(id, _crop(frames))
		print("wrote ", id, " ", frames.size())
	quit()


# ================================================================ คีย์เฟรม → ค่าทุกเฟรม
func _track(id: String, anim: String) -> Array[Dictionary]:
	var rig: Dictionary = RIGS[id].duplicate()
	for k: String in rig: # ใช้ท่าร่วมกับอีกตัว
		if rig[k] is String:
			rig[k] = RIGS[rig[k]][k]
	var base: Dictionary = ZERO.duplicate()
	base.rh = rig.rh
	base.lh = rig.lh
	base.merge(rig.stance, true)
	var n: int = ANIMS[anim]
	var keys: Array = [[0, {}]] if anim == "stance" else rig.get(anim, rig.attack if anim in ["skill", "cast"] else [[0, {}]])
	var out: Array[Dictionary] = []
	for f in n:
		var a: Array = keys[0]
		var b: Array = keys[0]
		for k: Array in keys:
			if k[0] <= f:
				a = k
				b = k
			else:
				b = k
				break
		var x := 0.0 if a[0] == b[0] else float(f - a[0]) / float(b[0] - a[0])
		match b[2] if b.size() > 2 else "":
			"in": x = x * x
			"out": x = 1.0 - (1.0 - x) * (1.0 - x)
			_: x = x * x * (3.0 - 2.0 * x)
		var p := {}
		for c: String in base:
			p[c] = lerp(a[1].get(c, base[c]), b[1].get(c, base[c]), x)
		p.t = TAU * f / float(n) if anim in ["stance", "run"] else 0.0
		p.walk = 1.0 if anim == "run" and rig.get("walks", true) else 0.0
		p.yaw = deg_to_rad(74.0 if anim == "run" else float(rig.yaw))
		out.append(p)
	_solve(rig, out, anim)
	return out


## จำกัดความยาวแขน จับด้ามสองมือ และให้ผ้าสะบัดตามหลังการเคลื่อนไหว
func _solve(rig: Dictionary, ps: Array[Dictionary], anim: String) -> void:
	var sway := 0.0
	var vel := 0.0
	var was: float = ps[0].fwd + ps[0].lean * 1.5
	for f in ps.size():
		var p := ps[f]
		var drop := smoothstep(5.0, 10.0, float(f)) if anim == "death" else 0.0
		p.w.x -= p.lean # มุมอาวุธในคีย์เฟรมเทียบกับพื้น ไม่ใช่กับลำตัว
		if rig.has("sh"):
			var sh: Vector3 = rig.sh
			if rig.get("robed", false):
				p.w = p.w.lerp(Vector3(1.45 - p.lean, 0.0, 0.3), drop)
			else: # มือตกลงข้างตัว อาวุธนอนกับพื้น
				p.grip *= 1.0 - drop
				p.rh = p.rh.lerp(Vector3(-sh.x - 0.55, sh.y - rig.arm * 0.75, -0.6), drop)
				p.lh = p.lh.lerp(Vector3(sh.x + 0.5, sh.y - rig.arm * 0.7, -0.35), drop)
				p.w = p.w.lerp(Vector3(-0.05, -0.55, 0.0), drop)
			p.rh = _reach(Vector3(-sh.x, sh.y, sh.z), p.rh, rig.arm)
			if p.grip > 0.0: # มือซ้ายจับด้าม
				var g: Vector3 = rig.grip
				var on := g.rotated(Vector3(0, 0, 1), -p.w.y).rotated(Vector3(1, 0, 0), p.w.x).rotated(Vector3(0, 1, 0), p.w.z)
				p.lh = p.lh.lerp(p.rh + on, p.grip)
			p.lh = _reach(sh, p.lh, rig.arm)
			p.rh -= rig.rh
			p.lh -= rig.lh
		var now: float = p.fwd + p.lean * 1.5
		vel = vel * 0.55 + (now - was) * 0.35 - sway * 0.35
		sway += vel
		was = now
		p.sway += clampf(sway, -0.35, 0.35) + (0.14 + 0.05 * sin(p.t) if anim == "run" else 0.0)


func _reach(sh: Vector3, hand: Vector3, arm: float) -> Vector3:
	var d := hand - sh
	return hand if d.length() <= arm else sh + d.normalized() * arm


# ================================================================ เรนเดอร์
func _render(id: String, anims: Array) -> Array[Image]:
	var size: Vector2i = RIGS[id].size
	var shader := Shader.new()
	shader.code = HEAD + FileAccess.get_file_as_string(SHAPES + id + ".txt") + TAIL
	var ps: Array[Dictionary] = []
	for a: String in anims:
		ps.append_array(_track(id, a))
	const N := 6 # ทีละ 6 เฟรม ไม่ให้การ์ดจอค้าง
	var vp := SubViewport.new()
	vp.size = Vector2i(size.x * N, size.y)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var mats: Array[ShaderMaterial] = []
	for i in N:
		var rect := ColorRect.new()
		rect.position = Vector2(size.x * i, 0)
		rect.size = size
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("cell", Vector2(size))
		m.set_shader_parameter("origin", rect.position)
		m.set_shader_parameter("pad", float(PAD))
		m.set_shader_parameter("unit", 10.0)
		rect.material = m
		vp.add_child(rect)
		mats.append(m)
	var frames: Array[Image] = []
	for from in range(0, ps.size(), N):
		for i in N:
			var p := ps[mini(from + i, ps.size() - 1)]
			mats[i].set_shader_parameter("ph", p.t)
			mats[i].set_shader_parameter("walking", p.walk)
			mats[i].set_shader_parameter("yaw", p.yaw)
			for k: String in ZERO:
				if k != "grip":
					mats[i].set_shader_parameter("P_" + k, p[k])
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for i in mini(N, ps.size() - from):
			frames.append(_clean(img.get_region(Rect2i(size.x * i, 0, size.x, size.y))))
	vp.queue_free()
	return frames


## ขอบคม: ทึบหรือใสเท่านั้น และลบพิกเซลลอยเดี่ยว
func _clean(img: Image) -> Image:
	var src := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			var c := src.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var near := 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if Rect2i(Vector2i.ZERO, img.get_size()).has_point(q) and src.get_pixelv(q).a > 0.5:
					near += 1
			img.set_pixel(x, y, Color(c, 1.0) if c.a > 0.5 and near > 0 else Color(0, 0, 0, 0))
	return img


## ตัดขอบว่างเท่ากันทุกเฟรม (กลางตัวอยู่กลางช่องเสมอ เท้าสูงจากล่าง PAD)
func _crop(frames: Array[Image]) -> Array[Image]:
	var size := frames[0].get_size()
	var used := Rect2i()
	for f in frames:
		var r := f.get_used_rect()
		if r.position.x <= 0 or r.end.x >= size.x or r.position.y <= 0 or r.end.y >= size.y:
			print("  TOUCHES EDGE frame ", frames.find(f), " ", r)
		used = r if used.size == Vector2i.ZERO else used.merge(r)
	@warning_ignore("integer_division")
	var half := maxi(size.x / 2 - used.position.x, used.end.x - size.x / 2) + 1
	var top := maxi(used.position.y - 1, 0)
	var out: Array[Image] = []
	for f in frames:
		@warning_ignore("integer_division")
		out.append(f.get_region(Rect2i(size.x / 2 - half, top, half * 2, size.y - top)))
	return out


func _sheet(frames: Array[Image], size: Vector2i, cols: int) -> Image:
	var out := Image.create_empty(size.x * cols, size.y * ceili(frames.size() / float(cols)), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		@warning_ignore("integer_division")
		out.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % cols, i / cols) * size)
	return out


func _save(id: String, frames: Array[Image]) -> void:
	for a: Array in [["attack", 16 + 8], ["skill", 30 + 8]]: # ใส่ใน BattleActor.MON ถ้าท่าเปลี่ยน
		@warning_ignore("integer_division")
		print("  reach ", a[0], " ", frames[a[1]].get_width() / 2 - frames[a[1]].get_used_rect().position.x)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PXO))
	var size := frames[0].get_size()
	_sheet(frames, size, COLS).save_png(OUT + id + ".png")
	var tags: Array[Dictionary] = []
	var at := 1
	for a: String in ANIMS:
		tags.append({"name": a, "from": at, "to": at + int(ANIMS[a]) - 1})
		at += int(ANIMS[a])
	ClassGen.save_pxo(PXO + id + ".pxo", id, size, frames, tags)


# ================================================================ โค้ดเรนเดอร์ (หน้าตาเดียวกับ gen_monsters.gd)
const HEAD := """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 cell;
uniform float yaw;
uniform vec2 origin;   // มุมซ้ายบนของช่องนี้ในภาพรวม
uniform float ph;      // จังหวะหายใจ / ก้าวเดิน
uniform float walking;
uniform float pad;  // พิกเซลใต้ระดับเท้า
uniform float unit; // กี่พิกเซลต่อ 1 หน่วยโมเดล

float hash(vec3 p) { p = fract(p * vec3(12.34, 45.61, 78.23)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec2 rot(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// ================ ท่าทาง (ค่ามาจาก gen_monster_battle.gd ทีละเฟรม)
uniform vec3 P_rh; uniform vec3 P_lh;   // มือขวา / มือซ้าย เลื่อนจากท่ายืนเท่าไร
uniform vec3 P_w;                       // อาวุธ: ก้มไปหน้า, เอียงซ้าย, หมุนรอบแกนตั้ง
uniform vec3 P_fl; uniform vec3 P_fr;   // เท้าซ้าย / ขวา (สัตว์: ขาหน้า / ขาหลัง)
uniform vec3 P_orb; uniform vec2 P_head;
uniform float P_lean; uniform float P_twist; uniform float P_roll; uniform float P_bob; uniform float P_fwd;
uniform float P_sway; uniform float P_glow; uniform float P_open; uniform float P_fall; uniform float P_lift;
vec3 rootp(vec3 p) { p -= vec3(0.0, P_lift + 0.35, P_fwd); p.yz = rot(p.yz, -P_fall); return p + vec3(0.0, 0.35, 0.0); }
vec3 tors(vec3 p, vec3 c) { p -= c + vec3(0.0, P_bob, 0.0); p.xz = rot(p.xz, P_twist); p.yz = rot(p.yz, -P_lean); p.xy = rot(p.xy, P_roll); return p + c; }
vec3 tfwd(vec3 m, vec3 c) { m -= c; m.xy = rot(m.xy, -P_roll); m.yz = rot(m.yz, P_lean); m.xz = rot(m.xz, -P_twist); return m + c + vec3(0.0, P_bob, 0.0); }
vec3 hipw(vec3 h) { h.xz = rot(h.xz, -P_twist * 0.5); return h + vec3(0.0, P_bob, 0.0); }
vec3 headp(vec3 h) { h.y += 0.35; h.xz = rot(h.xz, P_head.y); h.yz = rot(h.yz, -P_head.x); h.y -= 0.35; return h; }
vec3 wep(vec3 g) { g.xz = rot(g.xz, P_w.z); g.yz = rot(g.yz, -P_w.x); g.xy = rot(g.xy, P_w.y); return g; }
// ข้อศอก / เข่า: จุดพับระหว่าง a กับ b ยาวท่อนละ l1, l2 งอไปทาง hint
vec3 bend(vec3 a, vec3 b, float l1, float l2, vec3 hint) {
	vec3 d = b - a; float L = max(length(d), 0.001); vec3 n = d / L;
	if (L >= l1 + l2) return a + d * (l1 / (l1 + l2));
	float x = (l1 * l1 - l2 * l2 + L * L) / (2.0 * L); float h = sqrt(max(l1 * l1 - x * x, 0.0));
	vec3 s = hint - n * dot(hint, n); return a + n * x + normalize(s + 0.0001) * h;
}
float ball(vec3 p, vec3 c, vec3 r) { p -= c; float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 0.001); }
float limb(vec3 p, vec3 a, vec3 b, float ra, float rb) { vec3 pa = p - a; vec3 ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - mix(ra, rb, h); }
float block(vec3 p, vec3 c, vec3 s, float r) { vec3 q = abs(p - c) - s + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ring(vec3 p, vec3 c, float R, float r) { p -= c; return length(vec2(length(p.xz) - R, p.y)) - r; }
float hoop(vec3 p, vec3 c, float R, float r) { p -= c; return length(vec2(length(p.xy) - R, p.z)) - r; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
void put(inout vec2 r, float d, float m) { if (d < r.x) r = vec2(d, m); }
// เสื้อคลุม: กรวยจาก y0 (รัศมี r0) ถึง y1 (รัศมี r1) ชายขาดรุ่งริ่ง
float robe(vec3 p, float y0, float y1, float r0, float r1, float folds, float rag, float t) {
	p.z += P_sway * (y1 - p.y);
	float a = atan(p.x, p.z);
	float h = clamp((p.y - y0) / (y1 - y0), 0.0, 1.0);
	float r = mix(r0, r1, pow(h, 0.7)) + sin(a * folds + t) * 0.09 * (1.0 - h);
	float hem = y0 + rag * (0.5 + 0.5 * sin(a * 5.0 + 1.0)) * (0.6 + 0.4 * sin(a * 11.0));
	return max(length(p.xz) - r, max(hem - p.y, p.y - y1)) * 0.75;
}

// วัสดุ: 0 ผิว 1 ชุดยางเป็นริ้ว 2 ผ้า 3 หนัง 4 โลหะ 5 ใบมีด/กระดูก 6 เรืองแสง 7 ดำ 8 แผ่นเกราะ/หิน 9 สีเน้น
"""

const TAIL := """
vec2 scene(vec3 p, float t, float walk) {
	vec2 r = map(rootp(p), t, walk); return vec2(max(r.x, -0.12 - p.y) * 0.7, r.y); // ตัดส่วนที่จมพื้น
}
// ยิงแสงของพิกเซล px ได้ (ระยะ, วัสดุ) ระยะ > 50 = ไม่โดน
vec3 ray_o(vec2 px, mat3 view) { return view * vec3((px.x - cell.x * 0.5) / unit, (cell.y - pad - px.y) / unit, 14.0); }
vec2 trace(vec3 o, vec3 d, float t, float walk) {
	float s = 0.0;
	for (int i = 0; i < 110; i++) {
		vec2 r = scene(o + d * s, t, walk);
		if (r.x < 0.012) return vec2(s, r.y);
		s += r.x;
		if (s > 28.0) break;
	}
	return vec2(99.0, -1.0);
}
void fragment() {
	vec2 fc = floor(FRAGCOORD.xy);
	vec2 px = fc - origin + 0.5;
	float t = ph;
	float walk = walking;
	float a = yaw;
	float tilt = 0.24;
	mat3 ry = mat3(vec3(cos(a), 0.0, sin(a)), vec3(0.0, 1.0, 0.0), vec3(-sin(a), 0.0, cos(a)));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(tilt), -sin(tilt)), vec3(0.0, sin(tilt), cos(tilt)));
	mat3 view = transpose(ry) * rx;
	vec3 d = view * vec3(0.0, 0.0, -1.0);
	vec2 h = trace(ray_o(px, view), d, t, walk);
	COLOR = vec4(0.0);
	if (h.x < 50.0) {
		vec3 p = ray_o(px, view) + d * h.x;
		vec2 e = vec2(0.03, 0.0);
		float c0 = scene(p, t, walk).x;
		vec3 n = normalize(vec3(scene(p + e.xyy, t, walk).x, scene(p + e.yxy, t, walk).x, scene(p + e.yyx, t, walk).x) - c0 + 0.00001);
		vec3 L = view * normalize(vec3(-0.6, 0.72, 0.55));
		float dif = clamp(dot(n, L) * 0.75 + 0.25, 0.0, 1.0);
		float sh = 1.0; // เงาทอดบนตัวเอง
		float s = 0.15;
		for (int i = 0; i < 22; i++) { float q = scene(p + n * 0.05 + L * s, t, walk).x; sh = min(sh, 7.0 * q / s); s += clamp(q, 0.06, 0.4); if (sh < 0.02) break; }
		float ao = 0.0;
		for (int i = 1; i <= 4; i++) { float k = 0.13 * float(i); ao += (k - scene(p + n * k, t, walk).x) / float(i); }
		ao = clamp(1.0 - ao * 1.5, 0.2, 1.0);
		float v = (0.32 + 1.0 * dif * mix(0.3, 1.0, clamp(sh, 0.0, 1.0))) * mix(0.45, 1.0, ao);
		int m = int(h.y + 0.5);
		vec3 base = PAL[m];
		float grain = noise(p * (m == 8 ? 2.6 : 4.5));
		v *= 0.84 + 0.32 * grain;
		if (m == 1) v *= 0.84 + 0.24 * step(0.32, fract(p.y * 2.7));                              // ริ้วชุด
		if (m == 2) v *= 0.78 + 0.42 * noise(vec3(p.x * 5.0, p.y * 0.7, p.z * 5.0));             // จีบผ้า
		if (m == 4) base = mix(base, vec3(0.46, 0.27, 0.15), 0.55 * smoothstep(0.58, 0.78, noise(p * 3.1 + 7.0))); // สนิม
		base = mix(base, vec3(0.7, 0.53, 0.34), 0.6 * smoothstep(1.1, 0.1, p.y) * (0.4 + 0.6 * grain) * (m == 6 ? 0.0 : 1.0)); // ฝุ่นทรายช่วงล่าง
		vec3 vn = n * view;
		if (m == 4 || m == 9) v += pow(clamp(dot(reflect(d, n), L), 0.0, 1.0), 9.0) * 0.9 - 0.06; // โลหะวาว
		if (m == 5 || m == 0) v += 0.05;
		v = floor(clamp(v, 0.0, 1.35) * 7.0 + 0.5) / 7.0; // ลงสีเป็นขั้นแบบพิกเซลอาร์ต
		vec3 c = mix(base * vec3(0.2, 0.17, 0.3), base * vec3(1.06, 1.0, 0.9), smoothstep(0.0, 1.0, v));
		c += base * vec3(0.55, 0.45, 0.25) * max(v - 0.95, 0.0) * 1.6;
		c += vec3(0.16, 0.2, 0.34) * pow(clamp(1.0 + vn.z * -1.0, 0.0, 1.0), 3.0) * step(0.2, vn.x) * 0.55; // ขอบเย็นฝั่งเงา
		if (m == 6) c = mix(base, vec3(1.0, 0.95, 0.8), 0.35 * step(0.85, vn.z));
		// เส้นขอบ: เข้มตรงขอบตัว อ่อนตรงรอยซ้อนข้างใน
		float edge = 0.0; float inner = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 o = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
			vec2 q = trace(ray_o(px + o, view), d, t, walk);
			if (q.x > 50.0) edge = 1.0;
			else if (h.x - q.x > 0.32) inner = max(inner, 1.0);
			else if (abs(q.y - h.y) > 0.5 && h.x > q.x - 0.02) inner = max(inner, 0.4);
		}
		if (m != 6) { c *= mix(1.0, 0.4, inner); c = mix(c, c * vec3(0.16, 0.13, 0.16), edge); }
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
"""
