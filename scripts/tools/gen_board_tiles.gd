extends SceneTree
## วาดหน้าช่องเดินแบบพิกเซล 48x48 ต่อชนิด: แผ่นหินแกะสลัก + จานเคลือบสีตามชนิด + สัญลักษณ์นูน
##   art/desert/tiles.png    สี (แถวเดียว เรียงตาม StageView.TILE_ART)
##   art/desert/tiles_n.png  R,G = ความลาดผิว (ให้แสงเฉียงเห็นร่อง/นูน)  B = ส่วนที่เรืองแสง
##   art/ship/tiles*.png     ชุดเดียวกันแต่เป็นแผ่นโลหะ (ด่านในยาน)
## Run:  godot --headless --path . --script res://scripts/tools/gen_board_tiles.gd

const N := 48
const DISH := 18.5 # รัศมีจานเคลือบ
const ICON := 13.5 # ครึ่งความกว้างของสัญลักษณ์

## รูปทรงในพิกัด -1..1 (y ลง): c = วงกลม, r = สี่เหลี่ยม, l = เส้น, p = หลายเหลี่ยม · ขึ้นต้น "-" = เจาะออก
const ICONS := {
	"battle": [["l", -0.75, -0.75, 0.55, 0.55, 0.13], ["l", 0.75, -0.75, -0.55, 0.55, 0.13], ["l", 0.18, 0.68, 0.68, 0.18, 0.1], ["l", -0.18, 0.68, -0.68, 0.18, 0.1], ["c", 0.76, 0.76, 0.15], ["c", -0.76, 0.76, 0.15]],
	"gold": [["c", 0, 0, 0.86], ["-c", 0, 0, 0.64], ["p", 0, -0.48, 0.36, 0, 0, 0.48, -0.36, 0]],
	"item": [["r", -0.8, -0.32, 0.8, 0.7], ["r", -0.36, -0.72, 0.36, -0.32], ["-r", -0.17, -0.5, 0.17, -0.32], ["-r", -0.13, -0.14, 0.13, 0.52], ["-r", -0.36, 0.06, 0.36, 0.32]],
	"trap": [["p", -0.92, 0.55, -0.56, -0.4, -0.2, 0.55], ["p", -0.36, 0.55, 0, -0.85, 0.36, 0.55], ["p", 0.2, 0.55, 0.56, -0.4, 0.92, 0.55], ["r", -0.92, 0.62, 0.92, 0.82]],
	"event": [["c", 0, -0.32, 0.56], ["-c", 0, -0.32, 0.27], ["-r", -0.7, -0.3, 0.0, 0.4], ["r", -0.15, 0.02, 0.15, 0.4], ["c", 0, 0.7, 0.18]],
	"shop": [["c", 0, 0.24, 0.62], ["p", -0.5, -0.85, 0.5, -0.85, 0.2, -0.36, -0.2, -0.36], ["-c", 0, 0.24, 0.32], ["c", 0, 0.24, 0.15]],
	"smithy": [["r", -0.55, -0.5, 0.8, -0.14], ["p", -0.98, -0.5, -0.5, -0.5, -0.5, -0.1], ["r", -0.24, -0.16, 0.3, 0.36], ["p", -0.55, 0.72, 0.6, 0.72, 0.32, 0.32, -0.26, 0.32]],
	"town": [["p", -0.95, 0.02, 0, -0.82, 0.95, 0.02], ["r", -0.62, 0.0, 0.62, 0.74], ["-r", -0.17, 0.22, 0.17, 0.74]],
	"castle": [["r", -0.8, -0.3, 0.8, 0.8], ["r", -0.8, -0.75, -0.42, -0.3], ["r", -0.18, -0.75, 0.18, -0.3], ["r", 0.42, -0.75, 0.8, -0.3], ["-r", -0.24, 0.2, 0.24, 0.8], ["-c", 0, 0.2, 0.24]],
	"derelict": [["p", -0.95, 0.1, 0.1, -0.42, 0.95, 0.1, 0.1, 0.5], ["-c", 0.36, 0.04, 0.16], ["l", -0.5, -0.45, 0.0, -0.15, 0.09]],
	"empty": [],
	"boss": [["c", 0, -0.12, 0.62], ["r", -0.36, 0.3, 0.36, 0.78], ["p", -0.98, -0.95, -0.28, -0.6, -0.6, -0.2], ["p", 0.98, -0.95, 0.28, -0.6, 0.6, -0.2],
		["-c", -0.26, -0.08, 0.19], ["-c", 0.26, -0.08, 0.19], ["-r", -0.17, 0.52, -0.06, 0.78], ["-r", 0.06, 0.52, 0.17, 0.78]],
}
const GRAND := ["castle", "town", "shop", "smithy", "boss"] # ช่องสำคัญ: กรอบทอง


## เนื้อแผ่นของแต่ละด่าน
const STYLES := {
	"desert": {"dark": Color(0.4, 0.31, 0.22), "light": Color(0.68, 0.55, 0.38), "metal": Color(0.56, 0.4, 0.25), "grand": Color(0.86, 0.62, 0.26)},
	"ship": {"dark": Color(0.2, 0.2, 0.225), "light": Color(0.36, 0.345, 0.345), "metal": Color(0.52, 0.43, 0.36), "grand": Color(0.86, 0.62, 0.26)},
}
var _style: Dictionary
var _ship := false


func _init() -> void:
	for id: String in STYLES:
		_style = STYLES[id]
		_ship = id == "ship"
		_make("res://art/%s/" % id)
	quit()


func _make(dir: String) -> void:
	var kinds: Array = StageView.TILE_ART
	var col := Image.create_empty(N * kinds.size(), N, false, Image.FORMAT_RGBA8)
	var nrm := Image.create_empty(N * kinds.size(), N, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	for k in kinds.size():
		_draw(kinds[k], k, col, nrm, noise)
	col.save_png(dir + "tiles.png")
	nrm.save_png(dir + "tiles_n.png")
	print("wrote ", kinds.size(), " tiles in ", dir)


func _draw(kind: String, k: int, col: Image, nrm: Image, noise: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + k
	var grand := kind in GRAND
	var tc: Color = GameData.TILE_TYPES[kind].color
	var peak := maxf(tc.r, maxf(tc.g, tc.b))
	var enamel := Color.from_hsv(tc.h, clampf(tc.s * 1.2, 0.0, 0.68) * (0.8 if _ship else 1.0), 0.55 if peak > 0.5 else 0.42)
	if kind == "castle":
		enamel = Color.from_hsv(0.95, 0.7, 0.52) # แดงทับทิม ให้จุดเริ่มต้นเด่นจากไกล
	var metal: Color = _style.grand if grand else _style.metal
	var h := PackedFloat32Array()
	h.resize(N * N)
	var c := PackedColorArray()
	c.resize(N * N)
	var glow := PackedFloat32Array()
	glow.resize(N * N)
	for y in N:
		for x in N:
			var i := y * N + x
			var p := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5)
			var e := N * 0.5 - maxf(absf(p.x), absf(p.y)) # ระยะจากขอบแผ่น
			var r := p.length()
			var stone := (_style.dark as Color).lerp(_style.light, clampf(0.55 + noise.get_noise_2d(x + k * 60, y) * 0.8 + rng.randf_range(-0.09, 0.09), 0.0, 1.0))
			h[i] = 3.0 + noise.get_noise_2d(x * 2.0 + k * 60, y * 2.0) * 0.5
			c[i] = stone
			if _ship: # แผ่นเหล็กสี่ชิ้นต่อกัน ปัดเงาเป็นเส้นนอน
				c[i] = stone.lightened(0.05 if y % 3 == 0 else 0.0)
				if absf(p.x) < 0.6 or absf(p.y) < 0.6:
					h[i] = 1.8
					c[i] = stone.darkened(0.5)
			if e < 2.0: # ขอบลบมุม
				h[i] = 1.6 + e * 0.5
				c[i] = stone.lightened(0.12)
			elif e > 4.0 and e < 5.2: # ร่องกรอบ
				h[i] = 1.6
				c[i] = stone.darkened(0.45)
			elif grand and e >= 2.0 and e <= 4.0:
				h[i] = 3.8
				c[i] = metal.darkened(0.12 if (x + y) % 6 < 3 else 0.0)
			var stud := (p.abs() - Vector2(17.5, 17.5)).length() # หมุดสี่มุม
			if stud < 2.3:
				h[i] = 4.6 - stud * 0.5
				c[i] = metal
			elif stud < 3.3:
				c[i] = stone.darkened(0.4)
			if kind == "empty":
				if absf(r - 15.0) < 1.0 or absf(r - 9.0) < 0.8 or (r < 15.0 and r > 9.0 and absf(fposmod(p.angle(), PI / 4.0) - PI / 8.0) < 0.06):
					h[i] = 1.6
					c[i] = stone.darkened(0.42)
				continue
			if r < DISH + 2.6 and r >= DISH: # วงแหวนโลหะรอบจาน
				h[i] = 4.4
				c[i] = metal.lightened(0.12 if r < DISH + 1.3 else 0.0)
			elif r >= DISH + 2.6 and r < DISH + 3.6 and stud >= 2.3:
				c[i] = stone.darkened(0.42)
				h[i] = 1.8
			elif r < DISH:
				h[i] = 1.4 + r / DISH * 0.8
				c[i] = enamel.darkened(0.3 * (1.0 - smoothstep(4.0, DISH, r)) + rng.randf_range(0.0, 0.07))
				glow[i] = 0.35
				if r > DISH - 2.0: # ขอบใน เรืองแสงชัดสุด
					glow[i] = 1.0
					c[i] = enamel.lightened(0.25)
				var q := p / ICON
				if _inside(ICONS[kind], q):
					h[i] = 4.6
					glow[i] = 0.12
					c[i] = Color(0.97, 0.88, 0.68).darkened(clampf((q.y + 1.0) * 0.14, 0.0, 0.3))
					if not _inside(ICONS[kind], q + Vector2(1, 1) / ICON): # สันล่าง-ขวามืด
						c[i] = Color(0.66, 0.5, 0.32)
					elif not _inside(ICONS[kind], q - Vector2(1, 1) / ICON):
						c[i] = Color(1.0, 0.97, 0.86)
				elif _inside(ICONS[kind], q - Vector2(1, 0) / ICON) or _inside(ICONS[kind], q + Vector2(1, 0) / ICON) or _inside(ICONS[kind], q - Vector2(0, 1) / ICON) or _inside(ICONS[kind], q + Vector2(0, 1) / ICON):
					c[i] = enamel.darkened(0.72) # เส้นขอบ ให้อ่านออกจากไกล
					glow[i] = 0.0
	for y in N:
		for x in N:
			var dx := h[y * N + mini(x + 1, N - 1)] - h[y * N + maxi(x - 1, 0)]
			var dy := h[mini(y + 1, N - 1) * N + x] - h[maxi(y - 1, 0) * N + x]
			var n := Vector3(-dx * 0.42, -dy * 0.42, 1.0).normalized()
			col.set_pixel(k * N + x, y, Color(c[y * N + x], 1.0))
			nrm.set_pixel(k * N + x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, glow[y * N + x]))


func _inside(shapes: Array, p: Vector2) -> bool:
	var hit := false
	for s: Array in shapes:
		var id: String = s[0]
		var cut := id.begins_with("-")
		if cut != hit:
			continue # ตัดได้เฉพาะตรงที่มีเนื้อ เติมได้เฉพาะตรงที่ว่าง
		var on := false
		match id.trim_prefix("-"):
			"c": on = p.distance_to(Vector2(s[1], s[2])) < s[3]
			"r": on = p.x > s[1] and p.y > s[2] and p.x < s[3] and p.y < s[4]
			"l": on = p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(s[1], s[2]), Vector2(s[3], s[4]))) < s[5]
			"p":
				var pts := PackedVector2Array()
				for i in range(1, s.size(), 2):
					pts.append(Vector2(s[i], s[i + 1]))
				on = Geometry2D.is_point_in_polygon(p, pts)
		if on:
			hit = not cut
	return hit
