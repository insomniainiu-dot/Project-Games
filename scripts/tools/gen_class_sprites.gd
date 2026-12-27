extends SceneTree
## วาดท่าทางของ 5 อาชีพจากภาพ 8 ทิศ (art/pixellab_src/<job>_8dir.png) เป็นเฟรม 55x55
##   ได้ไฟล์: characters/classes/<job>.pxo        เปิดแก้ใน Pixelorama ได้ (มีแท็กชื่อท่า)
##           characters/classes/<job>_sheet.png  สไปรต์ชีตที่เกมใช้
## Run:  godot --headless --path . --script res://scripts/tools/gen_class_sprites.gd [-- force] [-- only=psion]
## ปกติจะข้ามไฟล์ .pxo ที่มีอยู่แล้ว เพื่อไม่ทับงานที่แก้ด้วยมือ (ใส่ force เพื่อวาดใหม่)
##
## ชีต: แถว = down / left / right / up   คอลัมน์ = idle 0-3, walk 4-9, strike 10-13

const S := 128            # ขนาดช่องของภาพต้นฉบับ
const OUT := 55           # ขนาดเฟรมที่ได้
const BASE := 121.0       # แถวล่างสุดของเท้าในภาพต้นฉบับ
const COLS := 14
const ANIMS := [["idle", 4], ["walk", 6], ["strike", 4]]
const ROWS := ["down", "left", "right", "up"]
const CELL := {"down": Vector2i(0, 0), "right": Vector2i(2, 0), "up": Vector2i(1, 1), "left": Vector2i(0, 2)}
const TEMPLATE := "res://characters/scout_pixel/scout.pxo" # ยืมโครงไฟล์ .pxo

## band = ครึ่งความกว้างของขาตอนหันข้าง (อาวุธที่ห้อยเลยแถบนี้ไปนับเป็นลำตัว ไม่แกว่งตามขา)
## hip = จุดหมุนขา, split = แถวที่เริ่มเห็นขา (ใต้ชายเสื้อ), waist = เอว, cloth = ชายผ้าพลิ้วแค่ไหน
const JOBS := {
	"infiltrator": {"hip": 78.0, "split": 80.0, "waist": 70.0, "cloth": 0.0, "stride": 13.0, "legs": true, "band": 14.0},
	"marksman": {"hip": 74.0, "split": 108.0, "waist": 66.0, "cloth": 1.0, "stride": 13.0, "legs": true, "band": 15.0},
	"engineer": {"hip": 78.0, "split": 80.0, "waist": 70.0, "cloth": 0.0, "stride": 11.0, "legs": true},
	"psion": {"hip": 72.0, "split": 999.0, "waist": 66.0, "cloth": 1.5, "stride": 0.0, "legs": false},
	"vanguard": {"hip": 80.0, "split": 82.0, "waist": 72.0, "cloth": 0.0, "stride": 11.0, "legs": true},
}

var _src: PackedColorArray
var _band := 99.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var force := args.has("force")
	var only := ""
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5)
	for job: String in JOBS:
		if only != "" and job != only:
			continue
		var pxo := "res://characters/classes/%s.pxo" % job
		if FileAccess.file_exists(pxo) and not force:
			print("skip (exists): ", pxo)
			continue
		_make(job, pxo)
	quit()


func _make(job: String, pxo: String) -> void:
	var img := Image.load_from_file("res://art/pixellab_src/%s_8dir.png" % job)
	img.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create_empty(COLS * OUT, ROWS.size() * OUT, false, Image.FORMAT_RGBA8)
	var frames: Array[Image] = []
	var tags: Array[Dictionary] = []
	for r in ROWS.size():
		_load_cell(img, CELL[ROWS[r]])
		var col := 0
		for a: Array in ANIMS:
			tags.append({"name": "%s_%s" % [a[0], ROWS[r]], "from": frames.size() + 1, "to": frames.size() + int(a[1])})
			for k in int(a[1]):
				var f := _shrink(_draw_frame(JOBS[job], ROWS[r], a[0], k))
				sheet.blit_rect(f, Rect2i(0, 0, OUT, OUT), Vector2i(col * OUT, r * OUT))
				frames.append(f)
				col += 1
	sheet.save_png("res://characters/classes/%s_sheet.png" % job)
	save_pxo(pxo, job, Vector2i(OUT, OUT), frames, tags)
	print("wrote ", job, ": ", frames.size(), " frames")


## อ่าน 1 ช่องจากภาพ 8 ทิศ แล้วเลื่อนให้เท้าอยู่ที่ BASE และกึ่งกลางเท้าอยู่กลางเฟรม
func _load_cell(img: Image, cell: Vector2i) -> void:
	var o := cell * S
	var used := img.get_region(Rect2i(o, Vector2i(S, S))).get_used_rect()
	var sum := 0.0
	var n := 0
	for y in range(used.end.y - 14, used.end.y):
		for x in range(used.position.x, used.end.x):
			if img.get_pixel(o.x + x, o.y + y).a > 0.5:
				sum += x
				n += 1
	var dx := clampi(roundi(63.5 - sum / maxf(n, 1.0)), -used.position.x + 2, S - 2 - used.end.x)
	var dy := int(BASE) - (used.end.y - 1)
	_src = PackedColorArray()
	_src.resize(S * S)
	for y in S:
		for x in S:
			var u := x - dx
			var v := y - dy
			_src[y * S + x] = img.get_pixel(o.x + u, o.y + v) if u >= 0 and v >= 0 and u < S and v < S else Color(0, 0, 0, 0)


func _at(x: float, y: float) -> Color:
	var i := int(floor(x + 0.5))
	var j := int(floor(y + 0.5))
	if i < 0 or j < 0 or i >= S or j >= S:
		return Color(0, 0, 0, 0)
	return _src[j * S + i]


## วาด 1 เฟรมที่ความละเอียดต้นฉบับ: ขาไกล -> ขาใกล้ -> ลำตัว
func _draw_frame(p: Dictionary, dir: String, anim: String, k: int) -> PackedColorArray:
	var side := dir == "left" or dir == "right"
	_band = p.get("band", 99.0) if side else 99.0
	var face := -1.0 if dir == "left" else 1.0
	var bob := 0.0       # ลำตัวขึ้น(-) / ลง(+)
	var breathe := 0.0   # อกยก
	var lean := 0.0      # หัวเอนไปข้างหน้า (พิกเซล)
	var slide := 0.0     # ทั้งตัวเลื่อน
	var swing := 0.0     # ขาใกล้แกว่งไปหน้า(+) / หลัง(-)
	var lift_a := 0.0    # ยกเท้าใกล้ / ซ้าย
	var lift_b := 0.0    # ยกเท้าไกล / ขวา
	var cloth := 0.0
	var ph := 0.0
	match anim:
		"idle":
			ph = TAU * k / 4.0
			breathe = [0.0, 1.3, 2.4, 1.3][k]
			cloth = sin(ph) * 1.2
		"walk":
			ph = TAU * (k + 0.5) / 6.0
			swing = sin(ph)
			if side:
				lift_a = 8.0 * maxf(0.0, cos(ph))
				lift_b = 8.0 * maxf(0.0, -cos(ph))
				bob = -2.6 * (1.0 - absf(swing))
				lean = 2.0
			else:
				lift_a = 9.0 * maxf(0.0, swing)
				lift_b = 9.0 * maxf(0.0, -swing)
				bob = -2.6 * absf(swing)
				slide = 1.4 * swing
			cloth = sin(ph * 2.0) * 1.6 - (2.4 * face if side else 0.0)
		"strike":
			bob = [3.0, 2.0, 2.5, 1.0][k]
			lean = [-6.0, 11.0, 8.0, 3.0][k]
			slide = [-3.0, 6.0, 5.0, 2.0][k] * (face if side else 0.0)
			swing = [-0.35, 1.15, 1.0, 0.4][k]
			cloth = [2.0, -5.0, -3.0, -1.0][k] * face
			if not side:
				bob = [4.0, -3.0, 3.0, 1.0][k]
				lift_a = [0.0, 5.0, 0.0, 0.0][k]
	var hip: float = p.hip
	var split: float = p.split
	var waist: float = p.waist
	var hem := minf(split, BASE)
	var out := PackedColorArray()
	out.resize(S * S)
	var pivot := hip + bob
	for y in S:
		for x in S:
			var c := Color(0, 0, 0, 0)
			# ---- ขา (อยู่หลังลำตัว)
			if p.legs and y >= split - 8.0 + bob:
				if side:
					c = _leg(x - slide, y, pivot, hip, split, -swing * p.stride * face, lift_b, face)
					if c.a > 0.5:
						c = Color(c.r * 0.68, c.g * 0.68, c.b * 0.74, 1.0)
					var near := _leg(x - slide, y, pivot, hip, split, swing * p.stride * face, lift_a, face)
					if near.a > 0.5:
						c = near
				else:
					var w := smoothstep(58.0, 69.0, x - slide)
					c = _leg(x - slide * 0.4, y, pivot, hip, split, 0.0, lerpf(lift_a, lift_b, w), 0.0)
			# ---- ลำตัว + ชายผ้า
			var up := clampf((hip - y) / (hip - 14.0), 0.0, 1.0)   # 0 ที่เอว -> 1 ที่หัว
			var sy := y - bob + breathe * smoothstep(waist, waist - 24.0, y)
			if not p.legs or p.cloth > 0.0: # เสื้อยาว/ชุดคลุม: ชายผ้าติดพื้นเดิม ไม่ลอยตามตัว
				sy = lerpf(sy, float(y), smoothstep(waist, hem, y))
			var down := clampf((y - waist) / (hem - waist), 0.0, 1.0)
			var ripple: float = (cloth + sin(ph + x * 0.11) * 0.9 * (0.0 if anim == "strike" else 1.0)) * p.cloth * down * down
			var sx := x - slide - lean * up * (face if side else 0.0) - ripple
			if sy < split or absf(sx - 63.5) > _band:
				var b := _at(sx, sy)
				if b.a > 0.5:
					c = b
			out[y * S + x] = c
	return out


## 1 ขา: เลื่อนเฉือนจากสะโพก + งอเข่า + ยกเท้า
func _leg(x: float, y: float, pivot: float, hip: float, split: float, off: float, lift: float, face: float) -> Color:
	var t := (y - pivot) / (BASE - lift - pivot)
	if t < 0.0 or t > 1.03:
		return Color(0, 0, 0, 0)
	var sy := maxf(hip + t * (BASE - hip), split)
	var knee := sin(PI * clampf(t, 0.0, 1.0)) * lift * 0.5 * face
	var sx := x - off * t - knee
	return _at(sx, sy) if absf(sx - 63.5) <= _band else Color(0, 0, 0, 0)


## ย่อ 128 -> 55 แบบเฉลี่ยพื้นที่ (สีนุ่ม ขอบยังคม)
func _shrink(px: PackedColorArray) -> Image:
	var img := Image.create_empty(OUT, OUT, false, Image.FORMAT_RGBA8)
	var s := S / float(OUT)
	for y in OUT:
		for x in OUT:
			var sum := Vector3.ZERO
			var al := 0.0
			var w := 0.0
			for j in range(int(y * s), mini(S, ceili((y + 1) * s))):
				var hy := minf((y + 1) * s, j + 1.0) - maxf(y * s, j)
				for i in range(int(x * s), mini(S, ceili((x + 1) * s))):
					var q := hy * (minf((x + 1) * s, i + 1.0) - maxf(x * s, i))
					var c := px[j * S + i]
					w += q
					if c.a > 0.5:
						sum += Vector3(c.r, c.g, c.b) * q
						al += q
			if al / w >= 0.45:
				sum /= al
				img.set_pixel(x, y, Color(sum.x, sum.y, sum.z, 1.0))
	return img


## เขียนไฟล์ Pixelorama (.pxo = zip ที่มี data.json + ภาพดิบ RGBA ต่อเฟรม)
static func save_pxo(path: String, job: String, size: Vector2i, frames: Array[Image], tags: Array[Dictionary]) -> void:
	var zr := ZIPReader.new()
	zr.open(TEMPLATE)
	var data: Dictionary = JSON.parse_string(zr.read_file("data.json").get_string_from_utf8())
	var mime := zr.read_file("mimetype")
	zr.close()
	var frame: Dictionary = data.frames[0]
	frame.cels[0].image_size = "Vector2i(%d, %d)" % [size.x, size.y]
	var list := []
	for i in frames.size():
		list.append(frame.duplicate(true))
	data.frames = list
	data.fps = 8.0
	data.size_x = size.x
	data.size_y = size.y
	data.symmetry_points = [size.x - 1, size.y - 1]
	data.tile_mode_x_basis_x = size.x
	data.tile_mode_y_basis_y = size.y
	data.layers[0].name = job
	var colors := {"idle": "ff6fa8dc", "walk": "ff93c47d", "strike": "ffe06666"}
	var out_tags := []
	for t in tags:
		out_tags.append({"name": t.name, "color": colors.get((t.name as String).get_slice("_", 0), "ffc9a66b"), "from": t.from, "to": t.to, "user_data": ""})
	data.tags = out_tags
	data.export_profile.file_name = "\"%s_sheet\"" % job
	data.export_profile.directory_path = "\"\""
	var z := ZIPPacker.new()
	z.open(path)
	_put(z, "data.json", JSON.stringify(data).to_utf8_buffer())
	_put(z, "mimetype", mime)
	_put(z, "preview.png", frames[0].save_png_to_buffer())
	for i in frames.size():
		_put(z, "image_data/frames/%d/layer_1" % (i + 1), frames[i].get_data())
		_put(z, "image_data/frames/%d/indices_layer_1" % (i + 1), PackedByteArray([0]))
	z.close()


static func _put(z: ZIPPacker, entry: String, bytes: PackedByteArray) -> void:
	z.start_file(entry)
	z.write_file(bytes)
	z.close_file()
