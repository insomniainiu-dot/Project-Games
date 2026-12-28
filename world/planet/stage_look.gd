class_name StageLook
## หน้าตาของทุกด่าน (ใช้โดย stage_area.gd / planet_land.gd): ลายพื้น สี ร่องกลาง ของที่วาง และแหล่งแสง · กล้องและแสงแดดเหมือนกันทุกด่าน (stage_camera.gd)
## wall/road/soil = ลายผา ถนน ดิน (art/stage/) · *_tint = ย้อมสี · gap = ร่องกลาง {"y": ลึก, "fill": [มืด, สว่าง, เรือง, ความเร็ว, ระดับ] หรือไม่มี}
## hill = สูงของเนินซ้าย ขวา · back = ผาหลัง [[z, สูงขึ้น, ความชัน]] · bridge/step = [ลาย, สี, ราว]
## big = ของชิ้นใหญ่ด้านหลัง · things = [ชื่อของ, จำนวน, ขนาดต่ำสุด, สูงสุด] · glow = แหล่งแสง [ชื่อของ, จำนวน, ขนาด, ขนาด]
## grass = [จำนวน, สีมืด, สีสว่าง, สัดส่วนที่มีดอก] · leaf = สีพุ่มไม้ (ว่าง = ไม่มี) · gem = สีผลึก

const CLIFF := [[-13.4, 2.2, 0.3], [-16.6, 1.9, 0.3], [-20.5, 4.0, 0.4]]
const LOW := [[-13.6, 1.3, 1.2], [-18.0, 1.6, 2.0], [-22.0, 2.4, 2.0]] # เนินทราย/หิมะ
const WALL := [[-14.2, 3.4, 0.2], [-19.0, 3.6, 0.2]]
const OPEN := [[-13.8, 0.8, 0.3], [-17.5, -9.0, 0.6]] # ขอบเกาะ เห็นฟ้าด้านหลัง

const PLACES := {
	# ================================================================ Ashara ทะเลทราย
	"ashara.flats": { # ค่ายกู้ซาก: เต็นท์ใหญ่ ยานจอด กระถางไฟ
		"wall": "strata", "road": "cobble", "soil": "sand", "wall_tint": Color(1.05, 0.92, 0.82), "road_tint": Color(1.12, 1.0, 0.84), "soil_tint": Color(0.84, 0.76, 0.7),
		"gap": {"y": -1.5}, "hill": [1.3, 1.5], "back": LOW, "bridge": ["plank", Color(1.15, 1.0, 0.85), "rope"], "step": ["plank", Color(1.15, 1.02, 0.9)],
		"big": "camp", "things": [["crate", 4, 0.7, 0.95], ["jar", 7, 0.5, 0.8], ["barrel", 3, 0.9, 1.0], ["boulder", 8, 0.5, 1.1], ["banner", 3, 0.9, 1.1], ["bone", 3, 0.7, 1.0]],
		"glow": [["brazier", 5, 0.9, 1.1]], "gem": Color(1.0, 0.55, 0.2),
		"grass": [900, Color(0.42, 0.34, 0.2), Color(0.72, 0.58, 0.32), 0.0], "leaf": [Color(0.34, 0.33, 0.16)], "bushes": 6, "trees": 0,
	},
	"ashara.glass": { # ฟ้าผ่าจนทรายเป็นแก้ว: ผลึกเหลืองนวลยักษ์
		"wall": "crackle", "road": "cobble", "soil": "crackle", "wall_tint": Color(0.72, 0.6, 0.56), "road_tint": Color(1.0, 0.86, 0.72), "soil_tint": Color(0.62, 0.52, 0.5),
		"gap": {"y": -1.9, "fill": [Color(0.24, 0.08, 0.03), Color(0.9, 0.42, 0.1), 0.7, 0.4, -1.35]}, "hill": [1.6, 1.3], "back": CLIFF, "bridge": ["slab", Color(0.72, 0.62, 0.58), "wall"], "step": ["slab", Color(0.8, 0.7, 0.62)],
		"big": "shards", "things": [["boulder", 9, 0.5, 1.2], ["spire", 4, 0.8, 1.3], ["bone", 2, 0.7, 0.9]],
		"glow": [["crystal", 13, 0.7, 1.3]], "gem": Color(1.0, 0.68, 0.2),
		"grass": [500, Color(0.3, 0.24, 0.18), Color(0.6, 0.46, 0.26), 0.0], "leaf": [], "bushes": 0, "trees": 0,
	},
	"ashara.quarter": { # เมืองเก่าใต้ทราย: ซุ้มประตูหัก เสา อักษรทอง
		"wall": "slab", "road": "slab", "soil": "sand", "wall_tint": Color(1.24, 1.1, 0.92), "road_tint": Color(1.3, 1.18, 1.0), "soil_tint": Color(0.88, 0.82, 0.74),
		"gap": {"y": -1.6}, "hill": [1.2, 1.6], "back": WALL, "bridge": ["slab", Color(1.05, 0.96, 0.84), "wall"], "step": ["slab", Color(1.15, 1.05, 0.92)],
		"big": "gate", "things": [["column", 5, 0.9, 1.1], ["column_low", 9, 0.8, 1.1], ["jar", 6, 0.5, 0.85], ["boulder", 5, 0.4, 0.8]],
		"glow": [["obelisk", 5, 0.8, 1.05]], "gem": Color(1.0, 0.74, 0.3),
		"grass": [1100, Color(0.24, 0.3, 0.16), Color(0.5, 0.52, 0.26), 0.02], "leaf": [Color(0.2, 0.3, 0.14), Color(0.3, 0.36, 0.17)], "bushes": 9, "trees": 0,
	},
	"ashara.canyon": { # หุบเขาแดง: ปากถ้ำ เสาหิน กระดูก ถ่านคุ
		"wall": "strata", "road": "cobble", "soil": "crackle", "wall_tint": Color(1.2, 0.66, 0.5), "road_tint": Color(1.12, 0.78, 0.62), "soil_tint": Color(0.86, 0.5, 0.4),
		"gap": {"y": -2.3}, "hill": [1.7, 1.5], "back": CLIFF, "bridge": ["plank", Color(1.05, 0.8, 0.68), "rope"], "step": ["strata", Color(1.25, 0.76, 0.6)],
		"big": "cave", "things": [["spire", 9, 0.8, 1.7], ["boulder", 10, 0.5, 1.3], ["rib", 5, 0.6, 1.0], ["bone", 6, 0.7, 1.1]],
		"glow": [["ember", 7, 0.7, 1.0]], "gem": Color(1.0, 0.36, 0.12),
		"grass": [500, Color(0.36, 0.2, 0.12), Color(0.66, 0.4, 0.2), 0.0], "leaf": [Color(0.36, 0.2, 0.1)], "bushes": 4, "trees": 3,
	},
	"ashara.oasis": { # แหล่งน้ำเดียวในสองร้อยกิโล: น้ำตก ปาล์ม ดอกไม้เรืองแสง
		"wall": "strata", "road": "cobble", "soil": "turf", "wall_tint": Color(0.98, 0.88, 0.76), "road_tint": Color(1.06, 0.98, 0.82), "soil_tint": Color(0.84, 0.9, 0.66),
		"gap": {"y": -1.6, "fill": [Color(0.03, 0.12, 0.16), Color(0.12, 0.42, 0.44), 0.3, 1.0, -0.55]}, "hill": [1.4, 1.4], "back": CLIFF, "bridge": ["plank", Color(1.1, 0.95, 0.8), "rope"], "step": ["strata", Color(1.08, 0.96, 0.82)],
		"big": "fall", "things": [["palm", 11, 0.8, 1.25], ["boulder", 6, 0.5, 1.0], ["jar", 3, 0.5, 0.7]],
		"glow": [["bulb", 9, 0.7, 1.1]], "gem": Color(0.3, 0.95, 0.85),
		"grass": [3000, Color(0.2, 0.3, 0.12), Color(0.46, 0.55, 0.2), 0.09], "leaf": [Color(0.17, 0.3, 0.12), Color(0.28, 0.4, 0.14), Color(0.52, 0.16, 0.14)], "bushes": 16, "trees": 0,
	},
	# ================================================================ Palewick ดวงจันทร์น้ำแข็ง
	"palewick.camp": { # โดมที่พัก เสาวิทยุ หน้าต่างมีไฟ
		"wall": "rock", "road": "cobble", "soil": "snow", "wall_tint": Color(0.5, 0.6, 0.86), "road_tint": Color(0.74, 0.8, 0.98), "soil_tint": Color(0.5, 0.55, 0.66),
		"gap": {"y": -1.3, "fill": [Color(0.12, 0.22, 0.32), Color(0.36, 0.54, 0.66), 0.08, 0.0, -0.75]}, "hill": [1.3, 1.4], "back": LOW, "bridge": ["deck", Color(1.0, 1.0, 1.05), "tube"], "step": ["deck", Color(1.1, 1.08, 1.08)],
		"big": "domes", "things": [["crate", 5, 0.7, 0.95], ["tank", 3, 0.8, 1.0], ["barrel", 3, 0.9, 1.0], ["snowrock", 8, 0.5, 1.1], ["mast", 2, 0.8, 1.0]],
		"glow": [["heater", 5, 0.9, 1.0]], "gem": Color(1.0, 0.6, 0.28),
		"grass": [700, Color(0.4, 0.48, 0.56), Color(0.7, 0.78, 0.84), 0.0], "leaf": [], "bushes": 0, "trees": 4,
	},
	"palewick.shards": { # ป่าน้ำแข็งงอก: ผลึกฟ้าร้องเพลง
		"wall": "ice", "road": "cobble", "soil": "snow", "wall_tint": Color(0.66, 0.8, 0.92), "road_tint": Color(0.58, 0.78, 1.05), "soil_tint": Color(0.42, 0.54, 0.7),
		"gap": {"y": -2.2, "fill": [Color(0.02, 0.08, 0.18), Color(0.1, 0.36, 0.6), 0.6, 0.3, -1.7]}, "hill": [1.6, 1.4], "back": CLIFF, "bridge": ["ice", Color(1.0, 1.0, 1.0), "none"], "step": ["ice", Color(1.05, 1.05, 1.05)],
		"big": "icicles", "things": [["icespike", 13, 0.7, 1.5], ["snowrock", 5, 0.5, 1.0]],
		"glow": [["crystal", 12, 0.7, 1.3]], "gem": Color(0.3, 0.74, 1.0),
		"grass": [500, Color(0.36, 0.5, 0.62), Color(0.68, 0.82, 0.9), 0.0], "leaf": [], "bushes": 0, "trees": 0,
	},
	"palewick.drill": { # เหมืองเก่า: แท่นเจาะ แร่เรืองในรอยแตก
		"wall": "rock", "road": "deck", "soil": "crackle", "wall_tint": Color(0.44, 0.54, 0.76), "road_tint": Color(1.08, 1.06, 1.06), "soil_tint": Color(0.5, 0.6, 0.8),
		"gap": {"y": -2.4}, "hill": [1.5, 1.3], "back": CLIFF, "bridge": ["deck", Color(1.0, 0.98, 0.96), "tube"], "step": ["deck", Color(1.15, 1.1, 1.05)],
		"big": "derrick", "things": [["crate", 5, 0.7, 0.95], ["tank", 3, 0.8, 1.0], ["barrel", 5, 0.9, 1.0], ["boulder", 9, 0.5, 1.2], ["pipe", 4, 0.9, 1.1]],
		"glow": [["ore", 11, 0.7, 1.1]], "gem": Color(1.0, 0.62, 0.22),
		"grass": [300, Color(0.4, 0.46, 0.54), Color(0.66, 0.72, 0.78), 0.0], "leaf": [], "bushes": 0, "trees": 0,
	},
	"palewick.bones": { # โครงกระดูกยักษ์ในหิมะ
		"wall": "rock", "road": "cobble", "soil": "snow", "wall_tint": Color(0.46, 0.52, 0.84), "road_tint": Color(0.72, 0.76, 1.02), "soil_tint": Color(0.46, 0.48, 0.63),
		"gap": {"y": -1.7}, "hill": [1.4, 1.6], "back": LOW, "bridge": ["bone", Color(0.74, 0.7, 0.66), "none"], "step": ["slab", Color(0.72, 0.78, 1.0)],
		"big": "skeleton", "things": [["rib", 9, 0.7, 1.4], ["bone", 7, 0.8, 1.2], ["snowrock", 9, 0.6, 1.3], ["icespike", 3, 0.6, 1.0]],
		"glow": [["crystal", 7, 0.6, 1.0]], "gem": Color(0.56, 0.6, 1.0),
		"grass": [600, Color(0.42, 0.46, 0.6), Color(0.74, 0.76, 0.86), 0.0], "leaf": [], "bushes": 0, "trees": 0,
	},
	"palewick.vents": { # พื้นอุ่น: ปล่องไอ บ่อน้ำแร่ มอสเขียว
		"wall": "rock", "road": "cobble", "soil": "turf", "wall_tint": Color(0.42, 0.68, 0.74), "road_tint": Color(0.78, 0.9, 0.9), "soil_tint": Color(0.5, 0.86, 0.72),
		"gap": {"y": -1.6, "fill": [Color(0.02, 0.16, 0.18), Color(0.16, 0.66, 0.6), 0.55, 0.6, -0.6]}, "hill": [1.3, 1.5], "back": CLIFF, "bridge": ["slab", Color(0.68, 0.84, 0.84), "wall"], "step": ["slab", Color(0.76, 0.92, 0.92)],
		"big": "geyser", "things": [["vent", 6, 0.7, 1.1], ["boulder", 7, 0.5, 1.1], ["snowrock", 4, 0.5, 0.9]],
		"glow": [["bulb", 6, 0.7, 1.0], ["crystal", 4, 0.6, 0.9]], "gem": Color(0.2, 1.0, 0.76),
		"grass": [2600, Color(0.08, 0.3, 0.24), Color(0.3, 0.6, 0.42), 0.05], "leaf": [Color(0.1, 0.34, 0.26), Color(0.2, 0.44, 0.3)], "bushes": 12, "trees": 0,
	},
	# ================================================================ Old Brume แนวปะการังเมฆ
	"brume.raft": { # ท่าเก็บก๊าซ: กังหัน ถังพลาสมา
		"wall": "rock", "road": "deck", "soil": "deck", "wall_tint": Color(0.72, 0.62, 0.78), "road_tint": Color(1.24, 1.12, 1.06), "soil_tint": Color(0.7, 0.64, 0.8),
		"gap": {"y": -2.6}, "hill": [1.3, 1.5], "back": OPEN, "bridge": ["deck", Color(1.1, 1.0, 1.0), "tube"], "step": ["deck", Color(1.2, 1.1, 1.05)],
		"big": "turbine", "things": [["crate", 6, 0.7, 0.95], ["barrel", 5, 0.9, 1.0], ["tank", 4, 0.8, 1.0], ["pipe", 4, 0.9, 1.1]],
		"glow": [["cell", 7, 0.8, 1.0], ["crystal", 4, 0.6, 0.9]], "gem": Color(0.62, 0.36, 1.0),
		"grass": [700, Color(0.36, 0.22, 0.46), Color(0.68, 0.36, 0.58), 0.04], "leaf": [Color(0.5, 0.18, 0.4)], "bushes": 5, "trees": 0,
	},
	"brume.reef": { # โคมทุกดวงมีชีวิต: เห็ดยักษ์
		"wall": "coral", "road": "cobble", "soil": "turf", "wall_tint": Color(0.86, 0.62, 0.68), "road_tint": Color(1.06, 0.86, 0.84), "soil_tint": Color(0.98, 0.58, 0.64),
		"gap": {"y": -2.0}, "hill": [1.5, 1.4], "back": CLIFF, "bridge": ["plank", Color(1.0, 0.76, 0.78), "rope"], "step": ["coral", Color(1.15, 0.86, 0.86)],
		"big": "lanterns", "things": [["coral", 11, 0.7, 1.2], ["boulder", 4, 0.5, 0.9]],
		"glow": [["shroom", 15, 0.7, 1.4]], "gem": Color(1.0, 0.5, 0.4),
		"grass": [2800, Color(0.42, 0.14, 0.26), Color(0.82, 0.36, 0.42), 0.05], "leaf": [Color(0.62, 0.2, 0.28), Color(0.44, 0.14, 0.34)], "bushes": 12, "trees": 0,
	},
	"brume.skimmer": { # ซากยาน Marigold ในทุ่งม่วง (ไม่มีน้ำ ไม่มีโคม): ร่องผลึก
		"wall": "rock", "road": "cobble", "soil": "soil", "wall_tint": Color(0.86, 0.72, 0.98), "road_tint": Color(0.94, 0.86, 0.98), "soil_tint": Color(1.12, 0.94, 1.14),
		"gap": {"y": -1.9}, "hill": [1.4, 1.5], "back": CLIFF, "bridge": ["hull", Color(0.72, 0.52, 0.43), "tube"], "step": ["plank", Color(1.15, 1.05, 1.0)],
		"big": "wreck", "things": [], "glow": [], "gem": Color(0.62, 0.32, 1.0),
		"grass": [3500, Color(0.42, 0.24, 0.5), Color(0.8, 0.38, 0.6), 0.07], "leaf": [Color(0.62, 0.2, 0.44), Color(0.5, 0.17, 0.4), Color(0.12, 0.34, 0.38), Color(0.3, 0.18, 0.46)], "bushes": 0, "trees": 0,
	},
	"brume.nests": { # เสาล่อฟ้า รังไข่เรืองแสง
		"wall": "rock", "road": "cobble", "soil": "crackle", "wall_tint": Color(0.4, 0.46, 0.92), "road_tint": Color(0.66, 0.74, 1.2), "soil_tint": Color(0.42, 0.48, 0.98),
		"gap": {"y": -2.4}, "hill": [1.6, 1.5], "back": CLIFF, "bridge": ["hull", Color(0.6, 0.58, 0.72), "tube"], "step": ["slab", Color(0.6, 0.66, 1.1)],
		"big": "rods", "things": [["spire", 7, 0.7, 1.4], ["boulder", 9, 0.5, 1.2]],
		"glow": [["nest", 6, 0.8, 1.1], ["crystal", 6, 0.6, 1.0]], "gem": Color(0.46, 0.5, 1.0),
		"grass": [700, Color(0.24, 0.22, 0.46), Color(0.46, 0.42, 0.76), 0.03], "leaf": [Color(0.24, 0.2, 0.5)], "bushes": 5, "trees": 0,
	},
	"brume.garden": { # แท่งหินกระซิบกับต้นไม้สีซีด
		"wall": "slab", "road": "slab", "soil": "turf", "wall_tint": Color(0.72, 0.82, 0.98), "road_tint": Color(0.96, 1.02, 1.1), "soil_tint": Color(0.78, 1.02, 1.14),
		"gap": {"y": -1.5}, "hill": [1.3, 1.3], "back": CLIFF, "bridge": ["slab", Color(0.9, 0.98, 1.08), "wall"], "step": ["slab", Color(1.0, 1.06, 1.14)],
		"big": "stones", "things": [["monolith", 5, 0.7, 1.0], ["boulder", 4, 0.4, 0.8]],
		"glow": [["bulb", 8, 0.7, 1.1], ["crystal", 3, 0.6, 0.8]], "gem": Color(0.5, 0.84, 1.0),
		"grass": [3300, Color(0.34, 0.46, 0.54), Color(0.74, 0.84, 0.86), 0.12], "leaf": [Color(0.5, 0.64, 0.7), Color(0.66, 0.72, 0.82)], "bushes": 10, "trees": 8,
	},
}
