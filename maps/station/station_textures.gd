class_name StationTextures
## เท็กซ์เจอร์พิกเซลอาร์ตของแผนที่ยานหลัก สร้างด้วยโค้ด (ไม่ต้องมีไฟล์รูป) สำหรับลุค HD-2D
## = โลก 3D ที่ผิวทุกอย่างเป็นพิกเซลคม ๆ + ป้ายช่องเป็นไอคอนพิกเซลเรืองแสง
##   StationTextures.mat("hull", tint)                 # วัสดุพิกเซลแปะทุกด้าน (triplanar)
##   StationTextures.tile_mat("battle", color, energy) # แผ่นหน้าช่องพร้อมไอคอน

const SIZE := 16

# ไอคอน 8x8 บนหน้าช่อง ('#' = พิกเซลสีประจำช่อง)
const ICONS := {
	"battle": ["#......#", ".#....#.", "..#..#..", "...##...", "...##...", "..#..#..", "##....##", "##....##"],
	"gold": ["..####..", ".##..##.", "##.##.##", "##.#..##", "##..#.##", "##.##.##", ".##..##.", "..####.."],
	"item": ["...##...", "...##...", "...##...", "########", "########", "...##...", "...##...", "...##..."],
	"chest": ["........", ".######.", "#......#", "########", "#..##..#", "#......#", "########", "........"],
	"warp": ["..####..", ".#....#.", "#..##..#", "#.#..#.#", "#.#..#.#", "#..##..#", ".#....#.", "..####.."],
	"event": ["..####..", ".##..##.", ".....##.", "....##..", "...##...", "...##...", "........", "...##..."],
	"boost": ["...##...", "..####..", ".##..##.", "##....##", "...##...", "..####..", ".##..##.", "##....##"],
	"hazard": ["...##...", "...##...", "...##...", "...##...", "...##...", "........", "...##...", "...##..."],
	"shop": ["...##...", ".######.", "##.##...", ".#####..", "...##.#.", "######..", "...##...", "........"],
	"start": [".#####..", ".######.", ".#####..", ".#......", ".#......", ".#......", ".#......", "###....."],
	"goal": ["...##...", "...##...", "########", ".######.", "..####..", ".##..##.", "##....##", "........"],
	"weapon": [".......#", "......##", ".....##.", "#..##...", ".###....", "..##....", ".#..#...", "#......."],
	"armor": ["##.##.##", "########", "########", "########", ".######.", ".######.", "..####..", "...##..."],
	# แผนที่ 2
	"colony": ["......##", "..####.#", ".######.", "########", "########", ".######.", "#.####..", "##......"],
	"citadel": ["#..##..#", "#..##..#", "########", "##.##.##", "########", "#.####.#", "#.#..#.#", "########"],
}

static var _cache := {}


## วัสดุพิกเซลแปะทุกด้านของวัตถุ 1 รูปต่อ 1 หน่วยโลก (ชื่อ: hull / grate / solar)
static func mat(tex_name: String, tint := Color.WHITE, metallic := 0.3, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(tex_name)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.metallic = metallic
	m.roughness = rough
	return m


## แผ่นหน้าช่องกระดาน: กรอบสีประจำช่อง + ไอคอนพิกเซลเรืองแสง
static func tile_mat(type: String, color: Color, energy: float) -> StandardMaterial3D:
	var texs := _icon_textures(type, color)
	var m := StandardMaterial3D.new()
	m.albedo_texture = texs[0]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.emission_enabled = true
	m.emission_texture = texs[1] # เรืองแสงเฉพาะไอคอนกับกรอบ พื้นช่องไม่เรือง สีจะได้ไม่ซีด
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY # สีเรือง x ภาพเรือง (ค่าเริ่มต้นคือบวก ทำให้ทั้งแผ่นเรืองขาว)
	m.emission_energy_multiplier = energy
	m.roughness = 0.9
	m.metallic_specular = 0.2 # ไม่ให้แสงสะท้อนจนหน้าช่องซีด
	return m


static func texture(tex_name: String) -> ImageTexture:
	if _cache.has(tex_name):
		return _cache[tex_name]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			match tex_name:
				"hull": img.set_pixel(x, y, _hull_px(x, y))
				"grate": img.set_pixel(x, y, _grate_px(x, y))
				"solar": img.set_pixel(x, y, _solar_px(x, y))
				"stars": img.set_pixel(x, y, _stars_px(x, y))
				"wall": img.set_pixel(x, y, _wall_px(x, y))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[tex_name] = tex
	return tex


# ---------------------------------------------------------------- พิกเซลแต่ละแบบ
## แผ่นโลหะ 8x8 มีร่องต่อ ขอบไฮไลต์ และหมุดย้ำ
static func _hull_px(x: int, y: int) -> Color:
	var lx := x % 8
	var ly := y % 8
	var n := _noise(x, y) * 0.06
	var c := Color(0.62 + n, 0.64 + n, 0.7 + n)
	if lx == 0 or ly == 0:
		return Color(0.3, 0.32, 0.38)
	if lx == 1 or ly == 1:
		c = c.lightened(0.18)
	elif lx == 7 or ly == 7:
		c = c.darkened(0.18)
	if (lx == 2 or lx == 6) and (ly == 2 or ly == 6):
		c = Color(0.88, 0.9, 0.94)
	return c


## พื้นตะแกรงทางเดิน
static func _grate_px(x: int, y: int) -> Color:
	var n := _noise(x, y) * 0.05
	if y % 4 == 0:
		return Color(0.58 + n, 0.6 + n, 0.66 + n)
	if x % 4 == 0:
		return Color(0.45 + n, 0.47 + n, 0.53 + n)
	return Color(0.18 + n, 0.19 + n, 0.24 + n)


## แผงโซลาร์เซลล์
static func _solar_px(x: int, y: int) -> Color:
	if x % 4 == 0 or y % 4 == 0:
		return Color(0.35, 0.45, 0.85)
	if x % 4 == 1 and y % 4 == 1:
		return Color(0.3, 0.4, 0.95)
	return Color(0.07, 0.11, 0.33)


## วิวอวกาศนอกหน้าต่าง: น้ำเงินเข้ม + ดาวพิกเซล
static func _stars_px(x: int, y: int) -> Color:
	var n := _noise(x * 3 + 7, y * 5 + 1) + 0.5
	if n > 0.93:
		return Color(1.0, 1.0, 0.95)
	if n > 0.88:
		return Color(0.55, 0.6, 0.85)
	return Color(0.02, 0.03, 0.09).lerp(Color(0.08, 0.04, 0.14), float(y) / SIZE)


## ผนังภายในสถานี: แผงแนวตั้ง 4 พิกเซล มีร่องและไฟสถานะดวงเล็ก
static func _wall_px(x: int, y: int) -> Color:
	var n := _noise(x, y) * 0.05
	var c := Color(0.42 + n, 0.44 + n, 0.5 + n)
	if x % 8 == 0:
		return Color(0.18, 0.19, 0.23)
	if x % 8 == 1:
		c = c.lightened(0.15)
	if y == 0 or y == 8:
		return Color(0.25, 0.26, 0.31)
	if y == 4 and x % 8 == 5:
		return Color(0.35, 0.9, 1.0)
	return c


## คืน [ภาพสี, ภาพเรืองแสง] ของแผ่นหน้าช่อง
static func _icon_textures(type: String, color: Color) -> Array:
	var key := "icon_" + type
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var glow := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	glow.fill(Color.BLACK)
	for y in SIZE:
		for x in SIZE:
			var n := _noise(x, y) * 0.03
			var c := Color(0.1 + n, 0.11 + n, 0.16 + n)
			if x == 0 or y == 0 or x == SIZE - 1 or y == SIZE - 1:
				c = color.darkened(0.2) # กรอบสีประจำช่อง
				glow.set_pixel(x, y, color * 0.5)
			elif x == 1 or y == 1 or x == SIZE - 2 or y == SIZE - 2:
				c = Color(0.2, 0.22, 0.29)
			img.set_pixel(x, y, c)
	var icon: Array = ICONS.get(type, [])
	if icon.is_empty(): # ช่องว่าง: จุดมุม 4 จุด
		for pt in [Vector2i(4, 4), Vector2i(11, 4), Vector2i(4, 11), Vector2i(11, 11)]:
			img.set_pixelv(pt, color.darkened(0.2))
	else:
		# เงาตกกระทบ 1 พิกเซลก่อน แล้ววาดไอคอนทับ
		for row in 8:
			for col in 8:
				if icon[row][col] == "#":
					img.set_pixel(5 + col, 5 + row, Color(0.02, 0.02, 0.04))
		for row in 8:
			for col in 8:
				if icon[row][col] == "#":
					img.set_pixel(4 + col, 4 + row, color)
					glow.set_pixel(4 + col, 4 + row, color)
	img.generate_mipmaps()
	glow.generate_mipmaps()
	var result := [ImageTexture.create_from_image(img), ImageTexture.create_from_image(glow)]
	_cache[key] = result
	return result


static func _noise(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0) - 0.5
