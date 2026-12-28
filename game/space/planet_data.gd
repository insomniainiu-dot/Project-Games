class_name PlanetData
## ข้อมูลของดาวที่ลงไปเดินได้: พื้นที่ ทางเชื่อม ของที่ตั้งอยู่ ศัตรู และเคส (ตัวเลขสมดุลของการสำรวจดาวอยู่ที่นี่ทั้งหมด)
## ผังจริงที่คำนวณจากข้อมูลนี้: planet_map.gd · กติกาเคส: planet_cases.gd · สีและภาพ: world/planet/planet_look.gd
## เพิ่มพื้นที่: เติมใน "areas" + "links" แล้วเติมสีใน PlanetLook · tests/planet_tests.gd ตรวจให้ว่าเดินถึงทุกจุด

const CASE_DAYS := 4 # จบเคสแล้วมีเคสเดิมกลับมาอีกในกี่วัน
const REPEAT := 0.5 # รางวัลเมื่อทำซ้ำ
const CACHES := 2 # ลังของต่อพื้นที่ (เปิดได้วันละครั้ง)
const CACHE_GOLD := Vector2i(12, 30)
const CACHE_SCRAP := Vector2i(3, 7)
const CACHE_ITEM := {"item": "Medkit", "chance": 0.2}
const LOSE_GOLD := 0.15 # แพ้บนดาว: เสียเงินส่วนนี้ แล้วถูกพากลับยาน
const LOSE_HP := 0.5
const REST_HEAL := 0.5 # พักที่ยานวันละครั้ง
const PLANET_BONUS := {"gold": 200, "scrap": 25} # ทำครบทุกเคสของดาวครั้งแรก (แถมโมดูลยาน)
const BOSS_EASE := 0.82 # มินิบอสของเคสอ่อนกว่ามินิบอสของอีเวนต์ (sim: tools/planet_simulate.gd)

## ทอยเต๋าเดินบนดาว
const GAP := 4.0 # ช่องห่างกันกี่เมตร
const HUNT := 4 # ศัตรูที่เดินอยู่เห็นผู้เล่นในระยะกี่ช่อง แล้วขยับเข้าหาตาละช่อง

## ชนิดเคส: ไอคอนของเป้าหมาย และเป้าหมายใช้จุดไหนของพื้นที่
const KINDS := {
	"hunt": {"icon": "skull"}, # ล้มศัตรูที่มีป้าย n ตัว
	"collect": {"icon": "bag"}, # เก็บของ n ชิ้น
	"repair": {"icon": "energy"}, # เปิดเครื่อง n เครื่องตามลำดับที่ใบ้ไว้ ผิด = เริ่มใหม่
	"escort": {"icon": "talk"}, # หาคนหลง สู้ตัวที่เฝ้า แล้วพากลับมา
	"boss": {"icon": "skull"}, # ล้มจ่าฝูงที่รัง
}

## areas: at/r = กลางและรัศมี (เมตร) · scenery = [ชื่อของ, จำนวน, รัศมีที่ชน (0 = เดินผ่านได้), ขนาดต่ำสุด, สูงสุด]
##   big = ของชิ้นใหญ่วางตายตัว [ชื่อ, ตำแหน่งจากกลางพื้นที่, รัศมีที่ชน, ขนาด] · pools = บ่อน้ำ [ตำแหน่งจากกลาง, รัศมี]
## links = ทางเชื่อม [จาก, ไป] · neck = ครึ่งความกว้างทาง · home = พื้นที่ที่ยานจอด
const PLANETS := {
	"ashara": {
		"name": "Ashara", "tag": "The Desert", "half": Vector2(78, 52), "neck": 3.4, "home": "flats", "power": 1.0, "seed": 4,
		"foes": ["Dust Stalker", "Dune Raider"], "roam": 2,
		"links": [["flats", "glass"], ["flats", "quarter"], ["glass", "canyon"], ["quarter", "canyon"], ["glass", "oasis"], ["canyon", "oasis"]],
		"areas": {
			"flats": {"name": "Landing Flats", "at": Vector2(-54, 24), "r": 15.0, "desc": "Salvagers camp in the shade of their ships.",
				"big": [["tent", Vector2(7.5, -7.5), 1.7, 1.25], ["tent", Vector2(-9.5, 4.5), 1.5, 1.05], ["condenser", Vector2(11, -2.5), 1.0, 1.1]],
				"scenery": [["crates", 7, 0.75, 0.9, 1.2], ["jars", 6, 0.5, 0.9, 1.1], ["brazier", 4, 0.45, 1.0, 1.0], ["boulder", 7, 0.7, 0.9, 1.6], ["grass", 70, 0.0, 0.7, 1.1], ["bone", 5, 0.0, 0.8, 1.0]],
				"case": {"id": "water", "kind": "collect", "title": "Missing Rations", "giver": "Quartermaster Ilse", "face": "Engineer", "n": 4, "what": "Ration box", "prop": "case_box",
					"ask": "The storm took four ration boxes off my sled.\nThey can't be far. The camp won't eat tonight without them.", "done": "All four! You eat first tonight, Commander.",
					"gold": 60, "scrap": 6, "exp": 20, "item": "Medkit"}},
			"glass": {"name": "Glass Fields", "at": Vector2(-10, 30), "r": 17.0, "desc": "Lightning melted the dunes here. The shards still hold a charge.",
				"scenery": [["glass_a", 22, 0.75, 0.8, 1.5], ["glass_b", 26, 0.45, 0.8, 1.3], ["boulder", 5, 0.7, 0.9, 1.3], ["grass", 20, 0.0, 0.6, 0.9]],
				"case": {"id": "relays", "kind": "repair", "title": "The Silent Relays", "giver": "Surveyor Tam", "face": "Psion", "n": 4, "names": ["Dawn", "Ember", "Hollow", "Lark"],
					"ask": "Four storm relays went dark. They only wake up in the right order.\nMy notes say: %s.", "done": "The whole field is humming. That's beautiful work.",
					"gold": 80, "scrap": 10, "exp": 28}},
			"quarter": {"name": "Sunken Quarter", "at": Vector2(-34, -24), "r": 18.0, "desc": "A city older than the sand on top of it.",
				"big": [["arch", Vector2(0, -8.5), 0.0, 1.35], ["obelisk", Vector2(-9, 1), 0.7, 1.5], ["obelisk", Vector2(9.5, 1), 0.7, 1.5], ["arch", Vector2(9, 9.5), 0.0, 1.0]],
				"scenery": [["column", 14, 0.65, 0.9, 1.25], ["column_low", 16, 0.65, 0.9, 1.2], ["jars", 8, 0.5, 0.9, 1.2], ["shrub", 12, 0.0, 0.9, 1.2], ["grass", 40, 0.0, 0.6, 1.0]],
				"case": {"id": "diggers", "kind": "hunt", "title": "Grave Robbers", "giver": "Archivist Noor", "face": "Vanguard", "n": 3, "foe": "Dune Raider",
					"ask": "Three raiders are breaking the walls for scrap.\nThose walls are four thousand years old. Please, stop them.", "done": "The walls are still standing. They'll remember you.",
					"gold": 90, "scrap": 8, "exp": 30}},
			"canyon": {"name": "Red Canyon", "at": Vector2(18, -22), "r": 18.0, "desc": "Narrow shadows, tall stone, and something heavy walking around.",
				"big": [["den", Vector2(5, -10), 1.9, 1.3]],
				"scenery": [["spire", 26, 0.85, 1.3, 2.6], ["boulder", 20, 0.75, 1.0, 2.0], ["tree", 9, 0.4, 0.9, 1.3], ["bone", 12, 0.0, 0.8, 1.2], ["shrub", 16, 0.0, 0.8, 1.1]],
				"case": {"id": "grazer", "kind": "boss", "title": "The Old Bull", "giver": "Herder Pell", "face": "Marksman", "n": 1, "foe": "Rockhide Grazer",
					"ask": "The biggest Rockhide I've ever seen has gone mad.\nIt sleeps in the den up north. Nobody can cross the canyon.", "done": "It's quiet again. The herd can come home.",
					"gold": 130, "scrap": 14, "exp": 40, "gear": true}},
			"oasis": {"name": "Greenwell", "at": Vector2(54, 6), "r": 18.0, "desc": "The only open water for two hundred kilometers.",
				"pools": [[Vector2(1, -2), 5.2], [Vector2(-9, 8), 2.4]],
				"scenery": [["palm", 20, 0.4, 0.9, 1.3], ["reed", 90, 0.0, 0.8, 1.3], ["shrub", 16, 0.0, 0.9, 1.2], ["boulder", 7, 0.7, 0.8, 1.2]],
				"case": {"id": "pilgrim", "kind": "escort", "title": "Lost at the Water", "giver": "Sister Wren", "face": "Psion", "n": 1, "who": "Bram", "who_face": "Infiltrator", "guard": "Dust Stalker",
					"ask": "My brother Bram went to fill our bottles and never came back.\nI can hear stalkers out there. Bring him to me, please.", "done": "Bram! You idiot. Thank you, Commander. Thank you.",
					"gold": 90, "scrap": 8, "exp": 32, "item": "Big Medkit"}},
		},
	},
	"palewick": {
		"name": "Palewick", "tag": "The Frozen Moon", "half": Vector2(76, 52), "neck": 3.2, "home": "camp", "power": 1.08, "seed": 9,
		"foes": ["Rime Stalker", "Frozen Trooper"], "roam": 2,
		"links": [["camp", "shards"], ["camp", "drill"], ["shards", "bones"], ["drill", "bones"], ["bones", "vents"], ["shards", "vents"]],
		"areas": {
			"camp": {"name": "Frostline Camp", "at": Vector2(-54, -6), "r": 15.0, "desc": "Six people, one stove, and a very good radio.",
				"big": [["dome", Vector2(5, -8), 2.5, 1.0], ["antenna", Vector2(-9, -6.5), 0.6, 1.0], ["dome", Vector2(-8, 8), 1.9, 0.72]],
				"scenery": [["crates", 9, 0.75, 0.9, 1.2], ["tanks", 3, 1.2, 1.0, 1.0], ["snowrock", 8, 0.9, 0.7, 1.2], ["snow_tuft", 50, 0.0, 0.7, 1.1]],
				"case": {"id": "antenna", "kind": "repair", "title": "Cold Radio", "giver": "Operator Juno", "face": "Engineer", "n": 4, "names": ["North", "Hearth", "Anchor", "Star"],
					"ask": "The masts froze. We haven't heard from home in nine days.\nHeat them in this order: %s.", "done": "Listen... that's my daughter's voice. Thank you.",
					"gold": 90, "scrap": 12, "exp": 32}},
			"shards": {"name": "Shard Forest", "at": Vector2(-18, -30), "r": 17.0, "desc": "Ice that grows upward, a finger's width every year.",
				"scenery": [["ice_b", 24, 0.95, 0.8, 1.4], ["ice_a", 34, 0.7, 0.8, 1.4], ["snowrock", 6, 0.9, 0.7, 1.1], ["snow_tuft", 40, 0.0, 0.7, 1.1]],
				"case": {"id": "cores", "kind": "collect", "title": "Singing Ice", "giver": "Doctor Vane", "face": "Psion", "n": 5, "what": "Singing shard", "prop": "case_ore",
					"ask": "Five of these crystals sing when you hold them.\nI need them before the next thaw. Listen for the glow.", "done": "Do you hear it? That's a whole chord.",
					"gold": 100, "scrap": 14, "exp": 34}},
			"drill": {"name": "Drill Valley", "at": Vector2(-14, 24), "r": 18.0, "desc": "The old mine. The machines stopped, the visitors didn't.",
				"big": [["derrick", Vector2(1, -7), 1.6, 1.1], ["derrick", Vector2(-10.5, 3), 1.3, 0.85]],
				"scenery": [["ore", 18, 0.8, 0.8, 1.3], ["crates", 8, 0.75, 0.9, 1.2], ["tanks", 4, 1.2, 0.9, 1.1], ["snowrock", 14, 0.9, 0.7, 1.4], ["snow_tuft", 30, 0.0, 0.7, 1.0]],
				"case": {"id": "squad", "kind": "hunt", "title": "Night Shift", "giver": "Foreman Oskar", "face": "Vanguard", "n": 3, "foe": "Frozen Trooper",
					"ask": "Dead troopers walked out of the lower shaft. Three of them.\nMy crew won't go back in until they lie down again.", "done": "Shift's back on. First round is yours.",
					"gold": 110, "scrap": 18, "exp": 38}},
			"bones": {"name": "The Long Sleep", "at": Vector2(26, 4), "r": 18.0, "desc": "Something the size of a freighter lay down here and never got up.",
				"big": [["jaw", Vector2(-9.5, -6), 2.4, 1.5], ["rib", Vector2(-2.5, -5.5), 0.5, 1.35], ["rib", Vector2(1.5, -6.2), 0.5, 1.45], ["rib", Vector2(5.5, -6), 0.5, 1.35], ["rib", Vector2(9.2, -5.4), 0.5, 1.15], ["den", Vector2(10, 5.5), 1.9, 1.2]],
				"scenery": [["rib", 6, 0.45, 0.6, 0.9], ["snowrock", 16, 0.9, 0.8, 1.5], ["ice_a", 10, 0.7, 0.7, 1.1], ["snow_tuft", 40, 0.0, 0.7, 1.1]],
				"case": {"id": "glacier", "kind": "boss", "title": "It Eats the Bones", "giver": "Scout Mirel", "face": "Infiltrator", "n": 1, "foe": "Glacier Bull",
					"ask": "A Glacier Bull is chewing on the skeleton.\nIt won't stop there. Its den is past the ribs, to the east.", "done": "Rest well, old giant. Both of you.",
					"gold": 170, "scrap": 22, "exp": 55, "gear": true}},
			"vents": {"name": "Blue Vents", "at": Vector2(54, -26), "r": 16.0, "desc": "Warm ground. The only green on the whole moon.",
				"pools": [[Vector2(-4, 1), 3.4], [Vector2(6, -5), 2.6], [Vector2(5, 7), 2.0]],
				"scenery": [["vent", 14, 0.9, 0.9, 1.5], ["moss", 60, 0.0, 0.8, 1.3], ["snowrock", 10, 0.9, 0.8, 1.2], ["ice_a", 6, 0.7, 0.7, 1.0]],
				"case": {"id": "diver", "kind": "escort", "title": "The Warm Spot", "giver": "Medic Sana", "face": "Engineer", "n": 1, "who": "Teo", "who_face": "Marksman", "guard": "Rime Stalker",
					"ask": "Teo fell asleep by a vent. People who do that don't wake up.\nGet him on his feet and walk him back here.", "done": "Teo, look at me. Good. You saved his life.",
					"gold": 110, "scrap": 12, "exp": 40, "item": "Stim Shot"}},
		},
	},
	"brume": {
		"name": "Old Brume", "tag": "The Cloud Reefs", "half": Vector2(78, 54), "neck": 1.9, "home": "raft", "power": 1.16, "seed": 6, "sky": true,
		"foes": ["Gale Stalker", "Storm Raider"], "roam": 2,
		"links": [["raft", "reef"], ["raft", "skimmer"], ["reef", "nests"], ["skimmer", "nests"], ["nests", "garden"], ["skimmer", "garden"]],
		"areas": {
			"raft": {"name": "Anchor Raft", "at": Vector2(-56, 10), "r": 14.0, "desc": "A gas harvester's dock, chained to a floating reef.",
				"big": [["tanks", Vector2(6, -7), 1.4, 1.3], ["turbine", Vector2(-8, -5), 1.2, 1.2]],
				"scenery": [["raftlamp", 9, 0.3, 1.0, 1.0], ["crates", 9, 0.75, 0.9, 1.2], ["tanks", 3, 1.2, 0.9, 1.0], ["reef_tuft", 16, 0.0, 0.7, 1.0]],
				"case": {"id": "poachers", "kind": "hunt", "title": "Fuel Thieves", "giver": "Dockmaster Rhee", "face": "Marksman", "n": 3, "foe": "Storm Raider",
					"ask": "Three raiders are cutting my fuel lines.\nIf they hit the wrong one, this raft goes down with all of us.", "done": "Pressure's holding. I owe you a tank.",
					"gold": 130, "scrap": 18, "exp": 44}},
			"reef": {"name": "Lantern Reef", "at": Vector2(-22, -28), "r": 17.0, "desc": "Every lamp here is alive.",
				"scenery": [["lantern_a", 24, 0.5, 0.8, 1.5], ["lantern_b", 32, 0.35, 0.8, 1.4], ["coral", 20, 0.7, 0.8, 1.3], ["reef_tuft", 70, 0.0, 0.8, 1.2]],
				"case": {"id": "spores", "kind": "collect", "title": "Light for the Dark Side", "giver": "Keeper Amaro", "face": "Psion", "n": 5, "what": "Lantern spore", "prop": "case_spore",
					"ask": "The lamps on the far side are dying.\nGather five fresh spores and I can light them again.", "done": "By morning there will be a new light out there.",
					"gold": 120, "scrap": 14, "exp": 42, "item": "Big Medkit"}},
			"skimmer": {"name": "Fallen Skimmer", "at": Vector2(-10, 30), "r": 17.0, "desc": "The Marigold dived too deep. The reef caught her.",
				"big": [["hull", Vector2(-5, -7), 3.2, 1.35], ["turbine", Vector2(7, -5.5), 1.2, 1.25], ["hull", Vector2(9, 7.5), 2.0, 0.8]],
				"scenery": [["turbine", 4, 1.1, 0.7, 1.0], ["crates", 10, 0.75, 0.9, 1.2], ["stormrock", 12, 0.95, 0.7, 1.2], ["lantern_b", 8, 0.35, 0.8, 1.1], ["reef_tuft", 40, 0.0, 0.7, 1.1]],
				"case": {"id": "crew", "kind": "escort", "title": "Last of the Marigold", "giver": "Captain Dove", "face": "Vanguard", "n": 1, "who": "Finn", "who_face": "Engineer", "guard": "Gale Stalker",
					"ask": "I counted my crew twice. Finn is missing.\nHe's only nineteen. Please find him.", "done": "That's everyone. The Marigold can sink now.",
					"gold": 140, "scrap": 18, "exp": 48}},
			"nests": {"name": "Storm Nests", "at": Vector2(24, -4), "r": 18.0, "desc": "The rods pull the lightning in. The eggs like it.",
				"big": [["rod", Vector2(-7, -8), 0.9, 1.35], ["rod", Vector2(7, -9), 0.9, 1.5], ["rod", Vector2(11, 4), 0.9, 1.2], ["nest", Vector2(-10.5, 3), 1.5, 1.2]],
				"scenery": [["stormrock", 24, 0.95, 0.8, 1.6], ["nest", 7, 1.3, 0.8, 1.1], ["rod", 5, 0.8, 0.8, 1.0], ["reef_tuft", 24, 0.0, 0.7, 1.0]],
				"case": {"id": "rods", "kind": "repair", "title": "Catch the Lightning", "giver": "Rigger Sol", "face": "Engineer", "n": 5, "names": ["Kite", "Bell", "Thorn", "Moth", "Crown"],
					"ask": "If the rods don't fire in sequence, the next storm hits the raft.\nWrite this down: %s.", "done": "Did you see that? It went straight down the line!",
					"gold": 150, "scrap": 22, "exp": 50}},
			"garden": {"name": "Whisper Garden", "at": Vector2(56, 22), "r": 17.0, "desc": "Nobody planted it. Nobody has found the edge of it either.",
				"big": [["monolith", Vector2(-6, -8), 0.8, 1.4], ["monolith", Vector2(0, -9.5), 0.8, 1.7], ["monolith", Vector2(6, -8), 0.8, 1.4]],
				"scenery": [["paletree", 20, 0.5, 0.9, 1.4], ["monolith", 7, 0.8, 0.7, 1.1], ["bloom", 90, 0.0, 0.8, 1.3], ["coral", 5, 0.7, 0.7, 1.0]],
				"case": {"id": "oracle", "kind": "boss", "title": "The Voice in the Garden", "giver": "Pilgrim Osei", "face": "Infiltrator", "n": 1, "foe": "Tempest Oracle",
					"ask": "Something is speaking through the stones. It knows my name.\nIt waits in the north. Make it stop.", "done": "Quiet... I had forgotten what quiet was like.",
					"gold": 230, "scrap": 30, "exp": 75, "gear": true}},
		},
	},
}


static func has(id: String) -> bool:
	return PLANETS.has(id)


static func areas(planet: String) -> Dictionary:
	return PLANETS[planet].areas


## เคสทั้งหมดของดาว {case_id เต็ม: ข้อมูล} · id เต็ม = "ดาว.พื้นที่"
static func cases(planet: String) -> Dictionary:
	var out := {}
	for a: String in areas(planet):
		out[planet + "." + a] = areas(planet)[a].case
	return out


static func case_data(id: String) -> Dictionary:
	var p := id.split(".")
	return PLANETS[p[0]].areas[p[1]].case


static func has_case(id: String) -> bool:
	var p := id.split(".")
	return p.size() == 2 and PLANETS.has(p[0]) and PLANETS[p[0]].areas.has(p[1])


## ตัวคูณค่าพลังศัตรูบนดาว (ตามเลเวลผู้เล่นและความยากของดาว)
static func fight_scale(planet: String, level: int, boss: bool) -> Dictionary:
	return EventData.fight_scale(level, boss, {}, float(PLANETS[planet].power) * (BOSS_EASE if boss else 1.0))
