class_name PlanetLook
## สีและภาพของดาวแต่ละดวงและแต่ละพื้นที่ (ใช้โดย planet_kit.gd) · ข้อมูลผังและเคสอยู่ที่ game/space/planet_data.gd

## ลายพื้นใน art/planet/ground.png
const SAND := 0
const PLATES := 1
const MOSS := 2
const SLABS := 3
const PEBBLES := 4

## แสงของดาว (คีย์เดียวกับ ShipKit.SHIP_MOODS) · rock = สีหน้าผา · sun_rot = ทิศแดด · air = สีฝุ่น/หิมะที่ลอย
const MOODS := {
	"ashara": {
		"sun": Color(1.0, 0.86, 0.66), "sun_energy": 3.2, "sun_rot": Vector3(-40, 148, 0), "lamps": 0.8,
		"fill": Color(0.86, 0.8, 0.82), "fill_energy": 0.55, "ambient": Color(0.4, 0.52, 0.8), "ambient_energy": 0.7,
		"hull": Color(1.0, 0.95, 0.88), "haze_density": 0.003, "stone": Color(0.42, 0.38, 0.33), "far_stone": Color(0.12, 0.14, 0.15), "sand_light": Color(0.85, 0.65, 0.42), "sky_low": Color(0.87, 0.68, 0.45),
		"shadow_tint": Vector3(0.82, 0.97, 1.14), "light_tint": Vector3(1.05, 1.0, 0.92),
		"rock": Color(0.62, 0.38, 0.25), "air": Color(1.0, 0.86, 0.62, 0.5), "wind": Vector3(1.4, 0.05, 0.2),
	},
	"palewick": {
		"sun": Color(0.86, 0.94, 1.0), "sun_energy": 2.25, "sun_rot": Vector3(-36, 156, 0), "lamps": 1.1,
		"fill": Color(0.66, 0.76, 0.94), "fill_energy": 0.5, "ambient": Color(0.36, 0.5, 0.78), "ambient_energy": 0.72,
		"hull": Color(0.92, 0.98, 1.04), "haze_density": 0.004, "stone": Color(0.36, 0.42, 0.5), "far_stone": Color(0.1, 0.13, 0.18), "sand_light": Color(0.8, 0.88, 0.94), "sky_low": Color(0.6, 0.74, 0.86),
		"shadow_tint": Vector3(0.84, 0.97, 1.16), "light_tint": Vector3(0.99, 1.0, 1.02),
		"rock": Color(0.36, 0.45, 0.58), "air": Color(1.0, 1.0, 1.0, 0.85), "wind": Vector3(-0.7, -0.9, 0.2),
	},
	"brume": {
		"sun": Color(1.0, 0.8, 0.78), "sun_energy": 2.6, "sun_rot": Vector3(-34, 144, 0), "lamps": 1.35,
		"fill": Color(0.74, 0.66, 0.9), "fill_energy": 0.52, "ambient": Color(0.5, 0.42, 0.72), "ambient_energy": 0.72,
		"hull": Color(1.0, 0.94, 0.98), "haze_density": 0.004, "stone": Color(0.38, 0.32, 0.42), "far_stone": Color(0.12, 0.09, 0.15), "sand_light": Color(0.76, 0.62, 0.72), "sky_low": Color(0.84, 0.62, 0.7),
		"shadow_tint": Vector3(0.9, 0.93, 1.14), "light_tint": Vector3(1.04, 0.99, 0.97),
		"rock": Color(0.4, 0.29, 0.42), "air": Color(1.0, 0.8, 0.62, 0.8), "wind": Vector3(0.25, 0.35, 0.1),
		"sea": [Color(0.23, 0.16, 0.3), Color(0.5, 0.35, 0.48), Color(0.86, 0.64, 0.64)],
	},
}

## dark/bright = สีพื้น · ground = ลายพื้น · light = คูณสีแดดเมื่อยืนในพื้นที่ · tint = ย้อมของตกแต่ง · map = สีบนแผนที่ย่อ
const AREAS := {
	"ashara": {
		"flats": {"dark": Color(0.5, 0.34, 0.2), "bright": Color(0.86, 0.66, 0.43), "ground": SAND, "light": Color(1, 1, 1), "map": Color(0.8, 0.62, 0.4)},
		"glass": {"dark": Color(0.2, 0.17, 0.2), "bright": Color(0.52, 0.42, 0.37), "ground": PLATES, "light": Color(1.0, 0.93, 0.82), "map": Color(0.95, 0.76, 0.38)},
		"quarter": {"dark": Color(0.4, 0.32, 0.24), "bright": Color(0.76, 0.66, 0.5), "ground": SLABS, "light": Color(0.96, 0.98, 1.0), "map": Color(0.72, 0.68, 0.58)},
		"canyon": {"dark": Color(0.36, 0.14, 0.09), "bright": Color(0.74, 0.37, 0.22), "ground": PEBBLES, "light": Color(1.0, 0.86, 0.76), "map": Color(0.76, 0.36, 0.24)},
		"oasis": {"dark": Color(0.2, 0.25, 0.1), "bright": Color(0.52, 0.55, 0.26), "ground": MOSS, "light": Color(0.98, 1.0, 0.9), "map": Color(0.46, 0.66, 0.34)},
	},
	"palewick": {
		"camp": {"dark": Color(0.45, 0.56, 0.7), "bright": Color(0.86, 0.93, 0.97), "ground": SAND, "light": Color(1.0, 0.98, 0.95), "map": Color(0.86, 0.92, 0.96)},
		"shards": {"dark": Color(0.18, 0.36, 0.5), "bright": Color(0.56, 0.8, 0.88), "ground": PLATES, "light": Color(0.82, 0.96, 1.05), "map": Color(0.42, 0.76, 0.9)},
		"drill": {"dark": Color(0.2, 0.22, 0.27), "bright": Color(0.52, 0.55, 0.6), "ground": PEBBLES, "light": Color(1.0, 0.94, 0.86), "map": Color(0.55, 0.55, 0.6)},
		"bones": {"dark": Color(0.42, 0.45, 0.56), "bright": Color(0.82, 0.82, 0.86), "ground": SAND, "light": Color(0.9, 0.9, 1.05), "map": Color(0.72, 0.7, 0.74)},
		"vents": {"dark": Color(0.07, 0.19, 0.2), "bright": Color(0.26, 0.48, 0.43), "ground": MOSS, "light": Color(0.86, 1.04, 1.0), "map": Color(0.3, 0.72, 0.62)},
	},
	"brume": {
		"raft": {"dark": Color(0.23, 0.23, 0.29), "bright": Color(0.56, 0.54, 0.58), "ground": SLABS, "light": Color(1.0, 0.95, 0.88), "map": Color(0.62, 0.6, 0.64)},
		"reef": {"dark": Color(0.33, 0.13, 0.22), "bright": Color(0.72, 0.38, 0.42), "ground": MOSS, "light": Color(1.0, 0.84, 0.8), "map": Color(0.88, 0.46, 0.48)},
		"skimmer": {"dark": Color(0.27, 0.19, 0.32), "bright": Color(0.6, 0.46, 0.58), "ground": PEBBLES, "light": Color(0.98, 0.92, 0.92), "map": Color(0.66, 0.5, 0.64)},
		"nests": {"dark": Color(0.13, 0.12, 0.23), "bright": Color(0.38, 0.35, 0.54), "ground": PLATES, "light": Color(0.8, 0.82, 1.08), "map": Color(0.42, 0.4, 0.68)},
		"garden": {"dark": Color(0.3, 0.38, 0.45), "bright": Color(0.72, 0.8, 0.83), "ground": MOSS, "light": Color(0.94, 0.98, 1.05), "map": Color(0.78, 0.86, 0.9)},
	},
}
## ทางเชื่อมเหนือเมฆ (Old Brume)
const BRIDGE := {"dark": Color(0.2, 0.19, 0.24), "bright": Color(0.52, 0.47, 0.5), "ground": SLABS, "map": Color(0.5, 0.46, 0.52)}

## ของที่ใช้ภาพจากโฟลเดอร์อื่น (ที่เหลืออยู่ art/planet/)
const BORROWED := {"tent": "desert", "crates": "desert", "jars": "desert", "condenser": "desert", "brazier": "desert", "boulder": "desert", "grass": "desert",
	"bone": "desert", "spire": "desert", "tree": "desert", "shrub": "desert"}
const SWAY := ["grass", "shrub", "reed", "snow_tuft", "moss", "reef_tuft", "bloom", "palm", "paletree"] # ไหวตามลม
## ของที่มีไฟในตัว: [สี, ความแรง, รัศมี, ความสูง]
const LAMPS := {
	"brazier": [Color(1.0, 0.5, 0.18), 2.4, 4.5, 0.6], "glass_a": [Color(1.0, 0.74, 0.3), 0.9, 3.0, 1.0], "obelisk": [Color(1.0, 0.74, 0.36), 1.2, 4.0, 1.8],
	"dome": [Color(1.0, 0.76, 0.4), 2.4, 6.0, 1.2], "ice_b": [Color(0.5, 0.86, 1.0), 0.9, 4.0, 1.6], "vent": [Color(0.3, 0.95, 0.8), 1.5, 3.6, 0.8],
	"raftlamp": [Color(1.0, 0.78, 0.42), 2.4, 6.0, 2.4], "lantern_a": [Color(1.0, 0.72, 0.42), 1.9, 4.8, 1.9], "lantern_b": [Color(1.0, 0.56, 0.72), 1.1, 3.0, 0.9],
	"rod": [Color(0.72, 0.62, 1.0), 2.0, 5.0, 3.6], "nest": [Color(0.5, 1.0, 0.84), 1.0, 2.8, 0.8], "monolith": [Color(0.6, 0.84, 1.0), 1.1, 4.0, 1.8], "paletree": [Color(0.66, 0.86, 1.0), 0.7, 4.0, 1.8],
	"derrick": [Color(1.0, 0.76, 0.4), 1.8, 5.0, 1.6], "hull": [Color(1.0, 0.72, 0.4), 1.8, 5.0, 1.6],
}
## ของที่พ่นไอ [ความสูง, สี]
const STEAM := {"vent": [1.2, Color(0.8, 1.0, 0.96, 0.3)]}


## ไฟล์ภาพของชื่อนี้ ("" = ไม่มี)
static func art(kind: String) -> String:
	var f := "res://art/%s/%s.png" % [BORROWED.get(kind, "planet"), kind]
	return f if ResourceLoader.exists(f) else ""
