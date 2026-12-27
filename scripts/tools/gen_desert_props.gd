extends SceneTree
## ตัดภาพฉากจาก PixelLab (art/pixellab_src) เป็นชิ้น ๆ ให้ฉากทะเลทรายใช้ -> art/desert/*.png
## Run:  godot --headless --path . --script res://scripts/tools/gen_desert_props.gd

## ชื่อ: [ภาพ, จุดเริ่มค้นหา (กรอบซ้ายบนของชิ้น), ย่อเหลือกี่เท่า]
const PROPS := {
	"tent": ["camp", Vector2i(3, 0), 0.9], "crates": ["camp", Vector2i(151, 2), 0.52],
	"jars": ["camp", Vector2i(99, 97), 0.42], "condenser": ["camp", Vector2i(6, 122), 0.62],
	"brazier": ["camp", Vector2i(176, 163), 0.5], "lantern": ["camp", Vector2i(109, 170), 0.75],
	"tree": ["nature", Vector2i(179, 43), 1.0], "spire": ["nature", Vector2i(24, 46), 1.0],
	"boulder": ["nature", Vector2i(98, 61), 0.8], "shrub": ["nature", Vector2i(21, 154), 0.55],
	"grass": ["nature", Vector2i(98, 154), 0.45], "bone": ["nature", Vector2i(175, 163), 0.6],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/desert")
	var sheets := {}
	for n in ["camp", "nature", "citadel"]:
		var img := Image.load_from_file("res://art/pixellab_src/%s.png" % n)
		img.convert(Image.FORMAT_RGBA8)
		sheets[n] = img
	for n: String in PROPS:
		var p: Array = PROPS[n]
		_cut(sheets[p[0]], p[1], p[2]).save_png("res://art/desert/%s.png" % n)
	_fill_wall(sheets.citadel)
	print("wrote ", PROPS.size() + 1, " images")
	quit()


## เก็บเฉพาะพิกเซลที่ต่อกันเป็นชิ้นเดียว (กรอบของแต่ละชิ้นทับกันได้) แล้วย่อแบบเฉลี่ยพื้นที่
func _cut(img: Image, corner: Vector2i, k: float) -> Image:
	var seen := {}
	var best: Array[Vector2i] = []
	for y in range(corner.y, corner.y + 60):
		for x in range(corner.x, corner.x + 40):
			var start := Vector2i(x, y)
			if seen.has(start) or img.get_pixelv(start).a < 0.5:
				continue
			var found: Array[Vector2i] = [start]
			seen[start] = true
			var i := 0
			while i < found.size():
				var c := found[i]
				i += 1
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := c + Vector2i(dx, dy)
						if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or seen.has(q) or img.get_pixelv(q).a < 0.5:
							continue
						seen[q] = true
						found.append(q)
			var lo := found[0]
			for c in found:
				lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			if lo == corner and found.size() > best.size():
				best = found
	assert(not best.is_empty(), "ไม่พบชิ้นที่ %s" % corner)
	var hi := corner
	for c in best:
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var piece := Image.create_empty(hi.x - corner.x + 1, hi.y - corner.y + 1, false, Image.FORMAT_RGBA8)
	for c in best:
		piece.set_pixelv(c - corner, img.get_pixelv(c))
	return _shrink(piece, k)


func _shrink(src: Image, k: float) -> Image:
	if k >= 1.0:
		return src
	var w := roundi(src.get_width() * k)
	var h := roundi(src.get_height() * k)
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var s := 1.0 / k
	for y in h:
		for x in w:
			var sum := Vector3.ZERO
			var al := 0.0
			var all := 0.0
			for j in range(int(y * s), mini(src.get_height(), ceili((y + 1) * s))):
				for i in range(int(x * s), mini(src.get_width(), ceili((x + 1) * s))):
					var q := (minf((y + 1) * s, j + 1.0) - maxf(y * s, j)) * (minf((x + 1) * s, i + 1.0) - maxf(x * s, i))
					var c := src.get_pixel(i, j)
					all += q
					if c.a > 0.5:
						sum += Vector3(c.r, c.g, c.b) * q
						al += q
			if all > 0.0 and al / all >= 0.42:
				sum /= al
				out.set_pixel(x, y, Color(sum.x, sum.y, sum.z))
	return out


## ภาพป้อมมีหน้าหินโปร่งใส (43%) -> เติมเนื้อหินทรายที่มีคราบและจุดสีแบบพิกเซล
func _fill_wall(img: Image) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.045
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a >= 0.5:
				continue
			var v := 0.5 + noise.get_noise_2d(x, y * 0.6) * 0.55 + noise.get_noise_2d(x * 4.0, y * 4.0) * 0.22
			v = floorf(clampf(v + rng.randf_range(-0.07, 0.07), 0.0, 0.999) * 5.0) / 4.0
			img.set_pixel(x, y, Color(0.33, 0.24, 0.17).lerp(Color(0.6, 0.46, 0.31), v))
	img.save_png("res://art/desert/citadel.png")