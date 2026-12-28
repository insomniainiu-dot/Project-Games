class_name StageProps
extends StageKit
## ของในฉากแบบ 3D ทรงง่ายของทุกดินแดน (ชื่อฟังก์ชัน = ชื่อใน StageLook.things / glow / big) ทุกชิ้นวางบนพื้นที่ (x, z) ขนาด s
## ของชิ้นใหญ่ด้านหลังขึ้นต้นด้วย big_ และรับ x กลางของที่ว่าง

const RUST := Color(0.95, 0.46, 0.27)
const IRON := Color(0.5, 0.48, 0.54)
const BONE := Color(1.06, 0.98, 0.84)
const SOFT := Color(0.4, 0.33, 0.42)

var look: Dictionary


func gem() -> Color:
	return look.gem


## สีผลึกที่ผิว (หม่นกว่าไฟ)
func _face(k := 0.72) -> Color:
	var g := gem()
	return Color(g.r * k, g.g * k, g.b * k)


## ถนนไปด่านอื่นผ่านตรงนี้: ไม่วางของขวาง
func _on_road(x: float, z: float, s: float) -> bool:
	return land.lane_far(middle.x + x, middle.y + z) < 1.1 + 0.45 * s


func _on(x: float, z: float, sink := 0.12) -> Vector3:
	return Vector3(x, height(x, z) - sink, z)


static func _same(n: int, v: float) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill(v)
	return a


## แผ่นมีความหนา
func _slab(tex: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, thick := 0.07) -> void:
	var n := (b - a).cross(c - a).normalized() * thick
	quad(tex, a + n, b + n, c + n, d + n, tint)
	quad(tex, b - n, a - n, d - n, c - n, tint)
	for e: Array in [[a, b], [b, c], [c, d], [d, a]]:
		quad(tex, e[0] - n, e[1] - n, e[1] + n, e[0] + n, tint * 0.8)


func _hoop(tex: String, o: Vector3, u: Vector3, v: Vector3, r: float, thick: float, tint: Color, glow := 0.0, from := 0.0, to := TAU) -> void:
	var pts: Array = []
	for i in 33:
		var t := lerpf(from, to, i / 32.0)
		pts.append(o + u * cos(t) * r + v * sin(t) * r)
	tube(tex, pts, _same(33, thick), 6, tint, glow)


# ================================================================ หิน ผลึก น้ำแข็ง
func boulder(x: float, z: float, s: float, tex := "", tint := Color.BLACK) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.2 * s)
	tex = look.wall if tex == "" else tex
	tint = (look.wall_tint as Color) if tint == Color.BLACK else tint
	var pts: Array = []
	var rad: Array = []
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.15, 0.15)) * s
	for q: Array in [[0.0, 0.62], [0.3, 0.74], [0.62, 0.62], [0.86, 0.36], [0.95, 0.02]]:
		pts.append(o + Vector3(0, float(q[0]) * s * 1.05, 0) + lean * float(q[0]))
		rad.append(float(q[1]) * s * rng.randf_range(0.88, 1.1))
	tube(tex, pts, rad, 6, tint * rng.randf_range(0.9, 1.1))


func snowrock(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	boulder(x, z, s, "rock", look.wall_tint)
	var o := _on(x, z, 0.2 * s)
	tube("snow", [o + Vector3(0, 0.62 * s, 0), o + Vector3(0, 0.9 * s, 0), o + Vector3(0, 1.08 * s, 0)], [0.66 * s, 0.46 * s, 0.02], 7, Color(0.95, 0.97, 1.0))


func spire(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.3)
	var pts: Array = []
	var rad: Array = []
	var lean := rng.randf_range(-0.25, 0.25) * s
	for i in 7:
		var k := i / 6.0
		pts.append(o + Vector3(lean * k * k, k * 2.6 * s, 0))
		rad.append(maxf(0.03, (0.66 - 0.5 * k) * s * rng.randf_range(0.8, 1.16)) if i < 6 else 0.05)
	tube(look.wall, pts, rad, 7, look.wall_tint)
	if rng.randf() < 0.6:
		boulder(x + 0.7 * s, z + 0.3, 0.45 * s)


## กลุ่มผลึกเรืองแสง (แหล่งแสงหลักแทนโคม)
func crystal(x: float, z: float, s: float, lit := true) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.15)
	var c := _face(0.66)
	for i in 6:
		var a := i * 1.05 + x
		var l := 1.0 if i == 0 else rng.randf_range(0.42, 0.78)
		var q := 0.0 if i == 0 else 0.34 * s
		var b := o + Vector3(cos(a) * q, 0, sin(a) * q * 0.7)
		var d := Vector3(cos(a) * (0.08 if i == 0 else 0.42), 1, sin(a) * 0.3 + 0.05).normalized() * (s * l * 1.5)
		var r := s * 0.2 * (0.6 + l * 0.4)
		tube("white", [b, b + d * 0.66, b + d], [r * 0.85, r, 0.01], 5, c * rng.randf_range(0.8, 1.25), 0.55 if i % 3 == 0 else 0.2)
	if lit:
		lamp(o + Vector3(0, s * 0.8, 0.6), gem(), 1.1, 2.2 + 1.6 * s)


func ore(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	boulder(x, z, s)
	var o := _on(x, z, 0.1)
	for i in 5:
		var a := i * 1.3 + x
		var b := o + Vector3(cos(a) * 0.42 * s, (0.35 + 0.1 * (i % 3)) * s, absf(sin(a)) * 0.45 * s)
		tube("white", [b, b + Vector3(cos(a) * 0.4, 0.5, 0.35).normalized() * 0.5 * s], [0.13 * s, 0.01], 5, _face(0.9), 0.8)
	lamp(o + Vector3(0, 0.7 * s, 0.8 * s), gem(), 1.0, 2.6)


func icespike(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.2)
	for i in 4:
		var a := i * 1.7 + x
		var l := (1.0 if i == 0 else rng.randf_range(0.4, 0.7)) * 2.2 * s
		var b := o + Vector3(cos(a), 0, sin(a) * 0.6) * (0.0 if i == 0 else 0.42 * s)
		var d := Vector3(cos(a) * (0.05 if i == 0 else 0.3), 1, 0.05).normalized() * l
		tube("ice", [b, b + d * 0.5, b + d], [0.3 * s, 0.22 * s, 0.01], 5, Color(0.86, 0.95, 1.05), 0.06)


## ถ่านคุในรอยแตกของหิน
func ember(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.05)
	for i in 6:
		var a := i * TAU / 6.0
		boulder(x + cos(a) * 0.5 * s, z + sin(a) * 0.4 * s, 0.3 * s)
	disc("white", o + Vector3(0, 0.2, 0), 0.42 * s, 9, Color(1.0, 0.34, 0.08), 1.3)
	for i in 3:
		tube("white", [o + Vector3((i - 1) * 0.16 * s, 0.15, 0), o + Vector3((i - 1) * 0.22 * s, (0.6 if i == 1 else 0.42) * s, 0)], [0.13 * s, 0.01], 5, Color(1.0, 0.56, 0.14), 1.5)
	lamp(o + Vector3(0, 0.7, 0.3), Color(1.0, 0.5, 0.18), 1.5, 3.8)


# ================================================================ ของคน
func jar(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.03)
	var c := Color(1.2, 0.72, 0.5) * rng.randf_range(0.8, 1.1)
	tube("crackle", [o, o + Vector3(0, 0.3 * s, 0), o + Vector3(0, 0.75 * s, 0), o + Vector3(0, 1.0 * s, 0), o + Vector3(0, 1.12 * s, 0)], [0.26 * s, 0.46 * s, 0.42 * s, 0.2 * s, 0.27 * s], 10, c)
	disc("white", o + Vector3(0, 1.08 * s, 0), 0.2 * s, 9, Color(0.08, 0.05, 0.05))


func banner(x: float, z: float, s: float) -> void:
	var o := _on(x, z)
	tube("plank", [o, o + Vector3(0, 2.3 * s, 0)], [0.07, 0.05], 6, Color.WHITE)
	var t := o + Vector3(0.05, 2.2 * s, 0)
	_slab("cloth", t + Vector3(0, -1.15 * s, 0.05), t + Vector3(0.75 * s, -1.0 * s, 0.12), t + Vector3(0.8 * s, 0, 0.05), t, Color(1.15, 0.36, 0.26), 0.02)


func brazier(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.04)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		tube("white", [o + Vector3(cos(a) * 0.32, 0, sin(a) * 0.32), o + Vector3(cos(a) * 0.12, 0.62 * s, sin(a) * 0.12)], [0.045, 0.045], 5, Color(0.2, 0.17, 0.18))
	tube("deck", [o + Vector3(0, 0.5 * s, 0), o + Vector3(0, 0.62 * s, 0), o + Vector3(0, 0.84 * s, 0)], [0.12, 0.3 * s, 0.42 * s], 10, Color(0.8, 0.66, 0.6))
	disc("white", o + Vector3(0, 0.8 * s, 0), 0.36 * s, 10, Color(1.0, 0.36, 0.08), 1.4)
	for i in 4:
		var a := i * 1.7
		tube("white", [o + Vector3(cos(a) * 0.15, 0.78 * s, sin(a) * 0.12), o + Vector3(cos(a) * 0.1, (1.1 + 0.14 * (i % 3)) * s, sin(a) * 0.06)], [0.12, 0.01], 5, Color(1.0, 0.62, 0.18), 1.7)
	lamp(o + Vector3(0, 1.3 * s, 0.35), Color(1.0, 0.58, 0.24), 1.9, 4.8)


func heater(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.03)
	box("deck", o + Vector3(0, 0.42 * s, 0), Vector3(0.7, 0.84, 0.6) * s, 0.2, Color(1.1, 0.7, 0.5))
	box("white", o + Vector3(0.06, 0.42 * s, 0.31 * s), Vector3(0.46, 0.42, 0.04) * s, 0.2, Color(1.0, 0.5, 0.16), 1.5)
	tube("deck", [o + Vector3(-0.15, 0.8 * s, -0.1), o + Vector3(-0.15, 1.5 * s, -0.1), o + Vector3(0.05, 1.7 * s, -0.1)], [0.09, 0.09, 0.09], 7, IRON)
	lamp(o + Vector3(0.1, 0.7 * s, 0.7), Color(1.0, 0.6, 0.28), 1.7, 4.4)


func tank(x: float, z: float, s: float, wide := true) -> void:
	var o := _on(x, z, 0.02)
	if wide and rng.randf() < 0.5: # ถังนอน
		var c := o + Vector3(0, 0.62 * s, 0)
		tube("hull", [c + Vector3(-1.05 * s, 0, 0), c + Vector3(-0.85 * s, 0, 0), c + Vector3(0.85 * s, 0, 0), c + Vector3(1.05 * s, 0, 0)], [0.1, 0.52 * s, 0.52 * s, 0.1], 12, Color(0.72, 0.76, 0.84))
		for e: float in [-0.5, 0.5]:
			box("deck", o + Vector3(e * s, 0.12, 0), Vector3(0.2, 0.3, 0.9) * s, 0, IRON)
		return
	tube("hull", [o, o + Vector3(0, 1.5 * s, 0), o + Vector3(0, 1.8 * s, 0), o + Vector3(0, 1.86 * s, 0)], [0.55 * s, 0.55 * s, 0.34 * s, 0.02], 12, Color(0.74, 0.78, 0.86))
	for y: float in [0.3, 1.2]:
		tube("white", [o + Vector3(0, y * s, 0), o + Vector3(0, y * s + 0.1, 0)], [0.575 * s, 0.575 * s], 12, Color(0.6, 0.26, 0.12))


## ถังพลาสมาเรืองแสง
func cell(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.02)
	for y: float in [0.0, 1.15]:
		tube("deck", [o + Vector3(0, y * s, 0), o + Vector3(0, (y + 0.24) * s, 0)], [0.42 * s, 0.4 * s], 8, IRON * 1.2)
		disc("deck", o + Vector3(0, (y + 0.24) * s, 0), 0.4 * s, 8, IRON * 1.2)
	tube("white", [o + Vector3(0, 0.22 * s, 0), o + Vector3(0, 1.16 * s, 0)], [0.28 * s, 0.28 * s], 8, _face(0.9), 0.8)
	for i in 4:
		var a := i * TAU / 4.0 + 0.78
		tube("white", [o + Vector3(cos(a) * 0.35 * s, 0.2 * s, sin(a) * 0.35 * s), o + Vector3(cos(a) * 0.35 * s, 1.2 * s, sin(a) * 0.35 * s)], [0.045, 0.045], 4, Color(0.16, 0.14, 0.18))
	lamp(o + Vector3(0, 0.8 * s, 0.7), gem(), 1.3, 3.4)


func pipe(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.05)
	tube("hull", [o + Vector3(-1.3 * s, -0.1, 0), o + Vector3(-1.25 * s, 0.5, 0), o + Vector3(-1.0 * s, 0.62, 0), o + Vector3(1.0 * s, 0.62, 0), o + Vector3(1.25 * s, 0.5, 0), o + Vector3(1.3 * s, -0.1, 0)], _same(6, 0.17), 8, Color(0.8, 0.6, 0.52))
	for e: float in [-0.5, 0.5]:
		tube("deck", [o + Vector3(e * s - 0.07, 0.62, 0), o + Vector3(e * s + 0.07, 0.62, 0)], [0.24, 0.24], 8, IRON)


func mast(x: float, z: float, s: float) -> void:
	var o := _on(x, z)
	tube("deck", [o, o + Vector3(0, 3.0 * s, 0)], [0.1, 0.05], 6, IRON * 1.3)
	for i in 3:
		var y := (1.6 + i * 0.5) * s
		tube("white", [o + Vector3(-0.5 + i * 0.12, y, 0), o + Vector3(0.5 - i * 0.12, y, 0)], [0.03, 0.03], 4, Color(0.6, 0.62, 0.68))
	box("white", o + Vector3(0, 3.05 * s, 0), Vector3(0.14, 0.14, 0.14), 0, Color(1.0, 0.24, 0.16), 1.6)


# ================================================================ ซากเมืองเก่า
func column(x: float, z: float, s: float, tall := 2.7) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.05)
	var c := (look.wall_tint as Color) * 1.05
	box("slab", o + Vector3(0, 0.14, 0), Vector3(1.1, 0.34, 1.1) * s, 0, c)
	tube("slab", [o + Vector3(0, 0.3, 0), o + Vector3(0, tall * s, 0)], [0.4 * s, 0.35 * s], 10, c)
	if tall > 2.0:
		box("slab", o + Vector3(0, tall * s + 0.12, 0), Vector3(1.0, 0.28, 1.0) * s, 0, c)
	else:
		disc("slab", o + Vector3(0, tall * s, 0), 0.36 * s, 10, c * 0.9)


func column_low(x: float, z: float, s: float) -> void:
	column(x, z, s, rng.randf_range(0.7, 1.4))
	if rng.randf() < 0.5: # ท่อนที่ล้ม
		var o := _on(x + 1.1 * s, z + 0.3, -0.28 * s)
		tube("slab", [o, o + Vector3(1.3, 0, 0.35) * s], [0.35 * s, 0.35 * s], 10, look.wall_tint)


## เสาอักษรเรืองแสง
func obelisk(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.05)
	var c := (look.wall_tint as Color)
	box("slab", o + Vector3(0, 0.15, 0), Vector3(1.15, 0.36, 1.15) * s, 0, c)
	var b := 0.38 * s
	var t := 0.26 * s
	var h := 2.6 * s
	var p := o + Vector3(0, 0.3, 0)
	for f in 4:
		var u := Vector3.RIGHT.rotated(Vector3.UP, f * PI / 2.0)
		var v := Vector3.BACK.rotated(Vector3.UP, f * PI / 2.0)
		quad("slab", p + (v - u) * b, p + (v + u) * b, p + (v + u) * t + Vector3(0, h, 0), p + (v - u) * t + Vector3(0, h, 0), c * 1.05)
		tri("slab", p + (v - u) * t + Vector3(0, h, 0), p + (v + u) * t + Vector3(0, h, 0), p + Vector3(0, h + 0.4 * s, 0), v, v, v, c)
	for i in 4:
		box("white", p + Vector3(0, (0.55 + i * 0.46) * s, lerpf(b, t, (0.55 + i * 0.46) * s / h) + 0.01), Vector3(0.26 if i % 2 else 0.14, 0.2, 0.03) * s, 0, _face(0.95), 1.3)
	lamp(o + Vector3(0, 1.5 * s, 0.9), gem(), 1.1, 3.6)


func monolith(x: float, z: float, s: float, tall := 2.4, lit := false) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.15)
	var turn := rng.randf_range(-0.16, 0.16)
	var c := (look.wall_tint as Color) * 0.78
	box("rock", o + Vector3(0, tall * 0.5 * s, 0), Vector3(0.95 * s, tall * s, 0.5 * s), turn, c)
	box("rock", o + Vector3(0.06, tall * s, 0), Vector3(0.7 * s, 0.3 * s, 0.42 * s), turn, c)
	var b := Basis(Vector3.UP, turn)
	for i in 3 if not lit else 5:
		box("white", o + b * Vector3(0.12 * (i % 2 * 2 - 1) * s, (0.32 + 0.16 * i) * tall * s, 0.255 * s), Vector3(0.36 if i % 2 else 0.2, 0.1, 0.03) * s, turn, _face(0.9), 1.0 if lit else 0.35)
	if lit:
		lamp(o + Vector3(0, tall * 0.55 * s, 1.0), gem(), 1.2, 4.2)


# ================================================================ กระดูก
func bone(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, -0.1 * s)
	var d := Vector3(1, 0.06, rng.randf_range(-0.6, 0.6)).normalized() * 0.6 * s
	tube("bone", [o - d, o - d * 0.8, o, o + d * 0.8, o + d], [0.1 * s, 0.14 * s, 0.08 * s, 0.14 * s, 0.1 * s], 7, BONE)


func rib(x: float, z: float, s: float, flip := 0.0, tex_tint := BONE) -> void:
	if _on_road(x, z, s):
		return
	flip = (1.0 if rng.randf() < 0.5 else -1.0) if flip == 0.0 else flip
	var o := _on(x, z, 0.3)
	var pts: Array = []
	var rad: Array = []
	for i in 10:
		var t := i / 9.0 * 1.9
		pts.append(o + Vector3(flip * 0.75 * (1.0 - cos(t)) * s, sin(t) * 2.1 * s, 0))
		rad.append(0.19 * s * (1.0 - i * 0.08))
	tube("bone", pts, rad, 7, tex_tint)


# ================================================================ พืช เห็ด รัง
func shroom(x: float, z: float, h: float, r := 0.0) -> void:
	if _on_road(x, z, h):
		return
	r = h * rng.randf_range(0.42, 0.55) if r == 0.0 else r
	var o := _on(x, z, 0.1)
	var t := o + Vector3(h * 0.1, h, 0)
	var cap := Color(0.66, 0.1, 0.2).lerp(_face(0.7), 0.5)
	tube("white", [o, o + Vector3(-0.04, h * 0.5, 0), t], [r * 0.24, r * 0.15, r * 0.13], 8, SOFT)
	tube("white", [t + Vector3(0, -0.1 * r, 0), t, t + Vector3(0, r * 0.22, 0), t + Vector3(0, r * 0.46, 0), t + Vector3(0, r * 0.6, 0)], [r * 0.82, r, r * 0.86, r * 0.5, 0.02], 14, cap, 0.5)
	tube("white", [t + Vector3(0, -0.11 * r, 0), t + Vector3(0, -0.02 * r, 0)], [0.05, r * 0.8], 14, gem().lerp(Color.WHITE, 0.35), 0.8)
	lamp(t + Vector3(0, -0.35, 0.35), gem().lerp(Color(1.0, 0.8, 0.6), 0.3), 1.0, 2.0 + r * 1.4)


## ดอกตูมเรืองแสงบนก้าน
func bulb(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.05)
	for i in 3:
		var a := i * 2.1 + x
		var h := (1.15 - i * 0.28) * s
		var t := o + Vector3(cos(a) * 0.38 * s, h, sin(a) * 0.24 * s)
		tube("white", [o + Vector3(cos(a) * 0.1, 0, 0), o.lerp(t, 0.6) + Vector3(0, 0.12, 0), t], [0.05, 0.04, 0.035], 5, Color(0.16, 0.34, 0.2))
		tube("white", [t + Vector3(0, -0.12, 0) * s, t + Vector3(0, 0.02, 0) * s, t + Vector3(0, 0.2, 0) * s, t + Vector3(0, 0.36, 0) * s], [0.05, 0.17 * s, 0.13 * s, 0.01], 7, gem().lerp(Color.WHITE, 0.25), 0.85)
	lobe(o + Vector3(0, 0.12, 0), 0.4 * s, 0.2 * s, 14, (look.leaf[0] as Color) if not look.leaf.is_empty() else Color(0.2, 0.36, 0.26), 0.5)
	lamp(o + Vector3(0, 0.95 * s, 0.5), gem(), 1.0, 3.0)


func palm(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.2)
	var lean := rng.randf_range(-0.9, 0.9) * s
	var pts: Array = []
	for i in 7:
		var k := i / 6.0
		pts.append(o + Vector3(lean * k * k, 4.4 * s * k, 0))
	tube("plank", pts, [0.34 * s, 0.26 * s, 0.23 * s, 0.21 * s, 0.19 * s, 0.18 * s, 0.2 * s], 8, Color(1.0, 0.78, 0.6))
	var top: Vector3 = pts[-1]
	for i in 9:
		var a := i * TAU / 9.0 + x
		var d := Vector3(cos(a), 0, sin(a))
		for k in 7:
			var u := (k + 0.5) / 7.0
			var p := top + d * u * 2.3 * s + Vector3(0, (0.55 * sin(u * 2.4) - u * u * 1.15) * s, 0)
			_leaves.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf() * TAU).scaled(Vector3.ONE * (0.85 - 0.3 * u) * s), p), (look.leaf[k % 2] as Color) * rng.randf_range(1.0, 1.5), (d + Vector3.UP * 1.3).normalized()])
	for i in 4:
		boulder_at(top + Vector3(cos(i * 1.6) * 0.22, -0.18, sin(i * 1.6) * 0.22) * s, 0.13 * s, Color(0.42, 0.24, 0.12))


func boulder_at(o: Vector3, r: float, tint: Color, glow := 0.0) -> void:
	tube("white", [o - Vector3(0, r, 0), o - Vector3(0, r * 0.5, 0), o + Vector3(0, r * 0.5, 0), o + Vector3(0, r, 0)], [0.02, r * 0.9, r * 0.9, 0.02], 8, tint, glow)


func coral(x: float, z: float, s: float) -> void:
	var o := _on(x, z, 0.1)
	var c := Color(1.1, 0.62, 0.66).lerp(Color(1.1, 0.8, 0.5), rng.randf() * 0.7)
	for i in 5:
		var a := -0.9 + i * 0.45 + rng.randf_range(-0.12, 0.12)
		var d := Vector3(sin(a), cos(a), rng.randf_range(-0.2, 0.3))
		var l := rng.randf_range(0.8, 1.3) * s
		var fork := o + d * l
		tube("coral", [o, o + d * l * 0.5, fork], [0.2 * s, 0.16 * s, 0.13 * s], 6, c)
		for e: float in [-0.5, 0.45]:
			var q := Vector3(sin(a + e), cos(a + e), d.z)
			tube("coral", [fork, fork + q * 0.5 * s], [0.13 * s, 0.07 * s], 6, c * 1.12)


func nest(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.0)
	for i in 16:
		var a := i * TAU / 16.0
		var b := a + rng.randf_range(0.6, 1.1)
		var y := 0.12 + 0.12 * (i % 3)
		tube("plank", [o + Vector3(cos(a) * 0.8, y, sin(a) * 0.62) * s, o + Vector3(cos(b) * 0.86, y + 0.12, sin(b) * 0.66) * s], [0.09 * s, 0.05 * s], 5, Color(0.7, 0.6, 0.72))
	for q: Array in [[-0.26, 0.05], [0.26, 0.0], [0.0, 0.28]]:
		var e := o + Vector3(q[0], 0.34, q[1]) * s
		tube("white", [e - Vector3(0, 0.24, 0) * s, e - Vector3(0, 0.1, 0) * s, e + Vector3(0, 0.1, 0) * s, e + Vector3(0, 0.34, 0) * s], [0.05, 0.2 * s, 0.19 * s, 0.01], 9, Color(0.5, 0.95, 0.9), 0.55)
	lamp(o + Vector3(0, 0.9 * s, 0.4), Color(0.45, 0.95, 0.95), 1.1, 3.2)


func vent(x: float, z: float, s: float) -> void:
	if _on_road(x, z, s):
		return
	var o := _on(x, z, 0.1)
	var c := (look.wall_tint as Color) * 1.35
	tube("rock", [o, o + Vector3(0, 0.45 * s, 0), o + Vector3(0, 1.1 * s, 0), o + Vector3(0, 1.3 * s, 0), o + Vector3(0, 1.1 * s, 0)], [0.95 * s, 0.62 * s, 0.36 * s, 0.32 * s, 0.2 * s], 9, c)
	disc("white", o + Vector3(0, 1.18 * s, 0), 0.27 * s, 9, _face(0.95), 1.2)
	lamp(o + Vector3(0, 1.6 * s, 0.5), gem(), 1.0, 3.4)
	steam(o + Vector3(0, 1.35 * s, 0), s)


func steam(p: Vector3, s := 1.0) -> void:
	var g := GPUParticles3D.new()
	g.amount = 9
	g.lifetime = 2.8
	g.preprocess = 2.8
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.5 * s
	pm.initial_velocity_max = 0.9 * s
	pm.scale_min = 0.8
	pm.scale_max = 2.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.12 * s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.78, 0.9, 0.92, 0.3)
	q.material = m
	g.draw_pass_1 = q
	g.position = p
	g.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)


# ================================================================ ของชิ้นใหญ่ด้านหลัง
func big_camp(x: float) -> void: # เต็นท์ผู้กู้ซาก
	for t: Array in [[x + 7.2, -11.8, 1.5, Color(1.15, 0.42, 0.3)], [x - 7.6, -11.6, 1.2, Color(1.1, 0.9, 0.68)]]:
		var s: float = t[2]
		var o := _on(t[0], t[1], 0.1)
		var c: Color = t[3]
		var top := o + Vector3(0, 2.7 * s, 0)
		for i in 8:
			var a := (i + 0.5) * TAU / 8.0
			var b := (i + 1.5) * TAU / 8.0
			var p := o + Vector3(cos(a), 0, sin(a) * 0.8) * 1.9 * s
			var q := o + Vector3(cos(b), 0, sin(b) * 0.8) * 1.9 * s
			var up := Vector3(0, 1.15 * s, 0)
			var tone := c if i % 2 else Color(1.1, 0.98, 0.82)
			if i != 1: # ช่องประตู
				quad("cloth", q, p, p + up, q + up, tone * 0.9)
			var lip := Vector3(0, -0.12, 0)
			quad("cloth", q + up + lip + (q - o) * 0.12, p + up + lip + (p - o) * 0.12, top.lerp(p + up, 0.06), top.lerp(q + up, 0.06), tone)
		disc("white", o + Vector3(0, 0.14, 0), 1.7 * s, 12, Color(0.12, 0.06, 0.05))
		tube("plank", [o, top + Vector3(0, 0.5, 0)], [0.09, 0.05], 6, Color.WHITE)
		lamp(o + Vector3(0, 1.0, 1.4 * s), Color(1.0, 0.6, 0.28), 1.6, 4.0)


func big_shards(x: float) -> void: # ผลึกแก้วยักษ์จากฟ้าผ่า
	for q: Array in [[0.0, -13.6, 2.7], [-2.7, -12.8, 1.7], [2.6, -13.0, 2.0], [-5.6, -13.6, 1.6], [5.6, -13.4, 1.5]]:
		crystal(x + float(q[0]), q[1], q[2])


func big_gate(x: float) -> void: # ประตูเมืองหัก
	var c := (look.wall_tint as Color) * 1.06
	var o := _on(x, -12.6, 0.1)
	for i in 3:
		box("slab", o + Vector3(0, 0.06 + i * 0.16, 0.9 - i * 0.35), Vector3(7.4 - i * 0.5, 0.26, 1.6), 0, c)
	o += Vector3(0, 0.4, 0)
	for e: float in [-1.0, 1.0]:
		box("slab", o + Vector3(e * 1.9, 1.05, 0), Vector3(1.05, 2.1, 1.1), 0, c)
		box("slab", o + Vector3(e * 1.9, 2.2, 0), Vector3(1.4, 0.24, 1.35), 0, c * 1.05)
		for i in 5:
			box("white", o + Vector3(e * 1.9, 0.45 + i * 0.36, 0.56), Vector3(0.5 if i % 2 else 0.28, 0.2, 0.05), 0, _face(0.95), 1.0)
	for i in 9: # วงโค้ง ขวาบนหายไป
		if i in [6, 7]:
			continue
		var a := PI - (i + 0.5) * PI / 9.0
		var p := o + Vector3(cos(a) * 1.9, 2.3 + sin(a) * 1.6, 0)
		var b := Basis(Vector3.BACK, a - PI / 2.0)
		var h := Vector3(0.4, 0.33, 0.45)
		for f: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.FORWARD], [Vector3.UP, Vector3.RIGHT], [Vector3.DOWN, Vector3.LEFT], [Vector3.BACK, Vector3.LEFT]]:
			var n: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v := n.cross(u)
			quad("slab", p + b * ((n + u + v) * h), p + b * ((n - u + v) * h), p + b * ((n - u - v) * h), p + b * ((n + u - v) * h), c)
	column(x - 4.6, -12.2, 1.05, 2.9)
	column(x + 4.5, -12.4, 1.05, 1.7)
	lamp(o + Vector3(0, 2.2, 1.8), gem(), 1.6, 5.5)


func big_cave(x: float) -> void: # ปากถ้ำของจ่าฝูง
	var c := look.wall_tint as Color
	var o := _on(x, -12.7, 0.2)
	for i in 11:
		var a := PI * i / 10.0
		var p := o + Vector3(cos(a) * 2.7, sin(a) * 2.9, -0.3)
		tube(look.wall, [p + Vector3(0, -0.6, 0.5), p + Vector3(0, 0.1, 0.45), p + Vector3(0, 0.8, 0.0)], [0.8, 1.05 + 0.2 * (i % 3), 0.3], 6, c * (0.9 + 0.08 * (i % 3)))
	disc_up("white", o + Vector3(0, 1.0, -0.1), 2.7, 20, Color(0.035, 0.018, 0.022))
	for e: float in [-1.0, 1.0]:
		rib(x + e * 2.1, -11.2, 1.25, -e)
	spire(x - 5.2, -12.8, 1.7)
	spire(x + 5.4, -12.6, 1.5)
	bone(x + 1.2, -10.8, 1.2)
	lamp(o + Vector3(0, 1.4, 1.4), gem(), 1.8, 5.0)


## แผ่นกลมตั้งหันหากล้อง
func disc_up(tex: String, o: Vector3, r: float, sides: int, tint: Color, glow := 0.0) -> void:
	for k in sides:
		var a := k * TAU / sides
		var b := (k + 1) * TAU / sides
		tri(tex, o, o + Vector3(cos(a), sin(a), 0) * r, o + Vector3(cos(b), sin(b), 0) * r, Vector3.BACK, Vector3.BACK, Vector3.BACK, tint, glow)


func big_fall(x: float) -> void: # น้ำตกจากผาหลัง
	var o := Vector3(x, height(x, -12.6), -12.9)
	var top := maxf(height(x, -17.6), o.y + 3.4)
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2.6, top - o.y + 1.2)
	q.orientation = PlaneMesh.FACE_Z
	mi.mesh = q
	mi.position = Vector3(x, (top + o.y) * 0.5, -13.0)
	mi.rotation.x = -0.22
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(FALL_SHADER)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	water(Rect2(x - 3.0, -12.9, 6.0, 2.4), o.y + 0.1, Color(0.04, 0.16, 0.2), Color(0.2, 0.55, 0.56), 0.35, 1.4)
	for i in 7:
		boulder(x - 3.4 + i * 1.1, -10.6 + 0.5 * absf(i - 3.0) * -0.5, 0.45 + 0.12 * (i % 3))
	for e: float in [-1.0, 1.0]:
		boulder(x + e * 2.2, -13.0, 1.7)
		boulder(x + e * 3.6, -13.4, 2.1)
	palm(x - 5.4, -12.0, 1.35)
	palm(x + 5.6, -12.4, 1.45)
	lamp(o + Vector3(0, 1.2, 1.4), Color(0.4, 0.9, 0.95), 1.4, 4.6)
	steam(o + Vector3(0, 0.3, 0.6), 1.6)


func big_domes(x: float) -> void: # โดมที่พัก
	for d: Array in [[x + 6.6, -12.4, 2.3], [x - 7.0, -12.2, 1.8]]:
		var r: float = d[2]
		var o := _on(d[0], d[1], 0.2)
		var pts: Array = []
		var rad: Array = []
		for i in 7:
			var a := i / 6.0 * PI * 0.5
			pts.append(o + Vector3(0, sin(a) * r * 0.95, 0))
			rad.append(maxf(0.02, cos(a) * r))
		tube("hull", pts, rad, 14, Color(0.78, 0.88, 1.0))
		tube("snow", pts.slice(3).map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.07, 0)), rad.slice(3).map(func(v: float) -> float: return v + 0.05), 14, Color(0.96, 0.98, 1.0))
		box("deck", o + Vector3(0, 0.62, r * 0.98), Vector3(1.15, 1.5, 0.5), 0, IRON * 1.2)
		box("white", o + Vector3(0, 0.62, r * 0.98 + 0.26), Vector3(0.7, 1.15, 0.04), 0, Color(1.0, 0.62, 0.26), 1.1)
		for e: float in [-0.75, 0.75]:
			var p := o + Vector3(sin(e) * r * 0.93, 0.95, cos(e) * r * 0.93)
			box("white", p, Vector3(0.62, 0.42, 0.12), e, Color(1.0, 0.72, 0.36), 1.3)
		lamp(o + Vector3(0, 1.0, r + 0.9), Color(1.0, 0.66, 0.34), 2.0, 5.0)
	mast(x - 3.9, -13.0, 1.5)


func big_icicles(x: float) -> void: # ผลึกน้ำแข็งยักษ์
	for q: Array in [[0.0, -13.8, 1.85], [-3.4, -13.2, 1.4], [3.3, -13.4, 1.55], [-6.4, -13.6, 1.2], [6.4, -13.6, 1.3]]:
		icespike(x + float(q[0]), q[1], q[2])
	for q: Array in [[-1.8, -12.2, 1.6], [1.9, -12.0, 1.4], [4.9, -12.6, 1.3]]:
		crystal(x + float(q[0]), q[1], q[2])


func big_derrick(x: float) -> void: # แท่นเจาะ
	var o := _on(x, -13.2, 0.1)
	var w := 1.5
	var h := 3.9
	var c := Color(0.86, 0.52, 0.34)
	for i in 3:
		box("deck", o + Vector3(0, 0.2 + i * 0.05, 0), Vector3(5.2 - i * 0.6, 0.4, 3.4 - i * 0.5), 0, IRON * 1.2)
	var leg := func(a: float, b: float, k: float) -> Vector3: return o + Vector3(a * lerpf(w, 0.45, k), 0.4 + h * k, b * lerpf(w * 0.8, 0.4, k))
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			tube("hull", [leg.call(a, b, 0.0), leg.call(a, b, 1.0)], [0.16, 0.12], 6, c)
	for i in 5:
		var k := i / 5.0
		for e: float in [-1.0, 1.0]:
			tube("hull", [leg.call(-1.0, e, k), leg.call(1.0, e, k + 0.2)], [0.07, 0.07], 5, c * 0.9)
			tube("hull", [leg.call(1.0, e, k), leg.call(-1.0, e, k + 0.2)], [0.07, 0.07], 5, c * 0.9)
			tube("hull", [leg.call(e, -1.0, k), leg.call(e, 1.0, k + 0.2)], [0.07, 0.07], 5, c * 0.9)
	box("deck", o + Vector3(0, h + 0.5, 0), Vector3(1.5, 0.3, 1.3), 0, IRON)
	tube("deck", [o + Vector3(0, h + 0.4, 0), o + Vector3(0, 1.4, 0), o + Vector3(0, 0.2, 0)], [0.14, 0.2, 0.05], 8, IRON * 1.5)
	tube("deck", [o + Vector3(0, 1.7, 0), o + Vector3(0, 2.5, 0)], [0.5, 0.38], 9, Color(0.9, 0.36, 0.2))
	box("hull", o + Vector3(-4.6, 1.1, 0.4), Vector3(2.4, 2.4, 2.0), 0.06, Color(0.7, 0.72, 0.8))
	box("white", o + Vector3(-4.5, 1.4, 1.43), Vector3(1.2, 0.6, 0.05), 0.06, Color(1.0, 0.72, 0.36), 1.2)
	tube("hull", [o + Vector3(1.5, 0.9, 0.6), o + Vector3(3.4, 0.9, 0.6), o + Vector3(3.8, 0.6, 0.7), o + Vector3(3.8, -0.4, 0.8)], _same(4, 0.26), 8, c)
	ore(x + 5.6, -12.4, 1.5)
	ore(x + 3.0, -11.6, 1.0)
	lamp(o + Vector3(-4.2, 1.6, 2.4), Color(1.0, 0.7, 0.36), 1.6, 4.4)
	lamp(o + Vector3(0, 1.4, 2.0), gem(), 1.6, 4.6)


func big_skeleton(x: float) -> void: # โครงกระดูกยักษ์นอนตามแนวฉาก
	for i in 6:
		var s := 2.0 - absf(i - 2.2) * 0.22
		var px := x - 2.6 + i * 1.75
		rib(px, -12.0, s, 1.0)
		rib(px + 0.3, -14.2, s, 1.0, BONE * 0.8)
	var pts: Array = []
	var rad: Array = []
	for i in 14:
		var k := i / 13.0
		pts.append(Vector3(x - 5.0 + k * 14.0, height(x, -13.6) + 2.6 + 1.5 * sin(k * 2.6 + 0.4) - 2.4 * k * k, -13.4))
		rad.append(0.42 - 0.24 * k + 0.1 * (i % 2))
	tube("bone", pts, rad, 8, BONE)
	var h := _on(x - 7.2, -12.4, 0.2) # หัวกะโหลก
	tube("bone", [h + Vector3(-2.6, 0.9, 0.3), h + Vector3(-1.6, 1.2, 0.2), h + Vector3(0.0, 1.8, 0), h + Vector3(1.5, 1.8, 0), h + Vector3(2.0, 1.7, 0)], [0.35, 0.75, 1.35, 1.15, 0.3], 11, BONE)
	tube("bone", [h + Vector3(-2.5, 0.1, 0.5), h + Vector3(-0.6, 0.25, 0.6), h + Vector3(1.0, 0.7, 0.4)], [0.22, 0.34, 0.4], 8, BONE * 0.94)
	boulder_at(h + Vector3(0.3, 2.0, 1.12), 0.42, Color(0.05, 0.03, 0.07))
	boulder_at(h + Vector3(0.3, 2.0, 1.4), 0.16, _face(1.0), 1.6)
	for i in 5:
		tube("bone", [h + Vector3(-2.3 + i * 0.5, 0.75, 0.9), h + Vector3(-2.3 + i * 0.5, 0.25, 0.95)], [0.12, 0.01], 5, BONE * 1.1)
	lamp(h + Vector3(0.3, 1.6, 2.4), gem(), 1.5, 4.6)


func big_geyser(x: float) -> void: # ปล่องไอยักษ์
	vent(x, -13.2, 2.6)
	vent(x - 4.4, -12.6, 1.7)
	vent(x + 4.6, -12.8, 1.9)
	for q: Array in [[-2.4, -11.6, 0.9], [2.5, -11.4, 0.8], [7.2, -12.6, 1.4], [-7.0, -13.0, 1.5]]:
		boulder(x + float(q[0]), q[1], q[2])


func big_turbine(x: float) -> void: # กังหันเก็บก๊าซ
	for t: Array in [[x + 6.0, -12.4, 1.65], [x - 6.2, -12.6, 1.4]]:
		var r: float = t[2]
		var o := _on(t[0], t[1], 0.1)
		var c := o + Vector3(0, r + 0.9, 0)
		for e: float in [-0.7, 0.7]:
			_slab("hull", o + Vector3(e * r - 0.25, 0, 0), o + Vector3(e * r + 0.25, 0, 0), c + Vector3(e * r * 0.75 + 0.2, -r * 0.5, 0), c + Vector3(e * r * 0.75 - 0.2, -r * 0.5, 0), Color(0.62, 0.58, 0.66), 0.16)
		_hoop("hull", c, Vector3.RIGHT, Vector3.UP, r, 0.3, Color(0.86, 0.72, 0.66))
		_hoop("hull", c + Vector3(0, 0, -0.5), Vector3.RIGHT, Vector3.UP, r * 0.96, 0.2, RUST * 0.8)
		_hoop("white", c + Vector3(0, 0, 0.26), Vector3.RIGHT, Vector3.UP, r * 0.98, 0.06, _face(1.0), 1.1)
		disc_up("white", c + Vector3(0, 0, -0.6), r * 0.94, 20, Color(0.06, 0.05, 0.1))
		for i in 7:
			var a := i * TAU / 7.0
			var d := Vector3(cos(a), sin(a), 0)
			var e := Vector3(-sin(a), cos(a), 0)
			quad("hull", c + d * 0.4 - e * 0.14, c + d * r * 0.9 - e * 0.4, c + d * r * 0.9 + e * 0.34 + Vector3(0, 0, -0.35), c + d * 0.4 + e * 0.14 + Vector3(0, 0, -0.12), Color(0.52, 0.5, 0.6))
		tube("hull", [c + Vector3(0, 0, -0.4), c + Vector3(0, 0, 0.2), c + Vector3(0, 0, 0.6)], [0.5, 0.46, 0.03], 10, RUST)
		lamp(c + Vector3(0, -0.4, 1.6), gem(), 1.6, 5.0)
	cell(x + 1.7, -11.6, 1.5)
	cell(x - 2.2, -11.8, 1.3)


func big_lanterns(x: float) -> void: # เห็ดโคมยักษ์
	for q: Array in [[0.0, -13.4, 3.0, 2.1], [-3.8, -12.8, 2.2, 1.35], [3.7, -12.9, 2.5, 1.5], [-7.0, -13.4, 2.8, 1.6], [7.0, -13.2, 2.0, 1.2], [1.9, -11.8, 1.3, 0.8]]:
		shroom(x + float(q[0]), q[1], q[2], q[3])


func big_rods(x: float) -> void: # เสาล่อฟ้า
	for q: Array in [[0.0, -13.2, 0.78], [-4.4, -12.8, 0.62], [4.6, -13.0, 0.68]]:
		var s: float = q[2]
		var o := _on(x + float(q[0]), q[1], 0.2)
		tube("rock", [o, o + Vector3(0, 0.8 * s, 0)], [1.1 * s, 0.6 * s], 8, look.wall_tint)
		tube("deck", [o + Vector3(0, 0.3, 0), o + Vector3(0, 5.2 * s, 0)], [0.26 * s, 0.13 * s], 7, IRON * 1.3)
		for i in 4:
			_hoop("hull", o + Vector3(0, (1.6 + i * 0.75) * s, 0), Vector3.RIGHT, Vector3.BACK, (0.62 - i * 0.1) * s, 0.08 * s, Color(0.96, 0.62, 0.4))
		boulder_at(o + Vector3(0, 5.35 * s, 0), 0.32 * s, Color(0.72, 0.74, 1.0), 1.7)
		var p := o + Vector3(0, 5.2 * s, 0.1) # ประกายไฟ
		for i in 6:
			var n := p + Vector3(rng.randf_range(-0.7, 0.7), -0.62 * s, rng.randf_range(-0.1, 0.3))
			tube("white", [p, n], [0.045, 0.045], 4, Color(0.7, 0.78, 1.0), 1.7)
			p = n
		lamp(o + Vector3(0, 3.6 * s, 1.0), Color(0.62, 0.62, 1.0), 1.6, 6.0)
	nest(x - 2.5, -11.8, 1.5)
	nest(x + 2.6, -11.6, 1.2)


func big_stones(x: float) -> void: # วงแท่งหินกระซิบ
	for q: Array in [[0.0, -13.6, 1.5], [-2.8, -13.2, 1.25], [2.8, -13.2, 1.3], [-5.2, -12.4, 1.0], [5.2, -12.4, 1.05]]:
		monolith(x + float(q[0]), q[1], q[2], 2.7, true)
	disc("slab", _on(x, -11.6, -0.05), 1.7, 16, look.road_tint)
	_hoop("white", _on(x, -11.6, -0.08), Vector3.RIGHT, Vector3.BACK, 1.45, 0.05, _face(1.0), 1.1)


## ซากยาน Marigold
func big_wreck(_x: float) -> void:
	var cream := Color(0.8, 0.68, 0.58)
	var rust := RUST
	var dark := Color(0.36, 0.32, 0.36)
	var a := Vector3(-7.2, 2.0, -15.2)
	var b := Vector3(1.6, 3.2, -10.0)
	var ax := (b - a).normalized()
	var c: Array = []
	var r: Array = []
	for i in 16:
		var k := i / 15.0
		c.append(a.lerp(b, k))
		r.append(1.3 + 1.0 * sin(pow(k, 0.8) * 1.9))
	tube("hull", c, r, 28, cream)
	var s1 := ax.cross(Vector3.UP).normalized()
	var s2 := s1.cross(ax)
	var hoop := func(o: Vector3, ra: float, thick: float, tint: Color) -> void:
		var pts: Array = []
		for i in 33:
			var t := i * TAU / 32.0
			pts.append(o + s1 * cos(t) * ra + s2 * sin(t) * ra)
		tube("hull", pts, _same(33, thick), 6, tint)
	for i: int in [5, 9]:
		hoop.call(c[i], float(r[i]) + 0.03, 0.13, dark)
	tube("hull", [c[11], c[12]], [float(r[11]) + 0.05, float(r[12]) + 0.05], 28, rust)
	var rm: float = r[15]
	hoop.call(b + ax * 0.1, rm + 0.06, 0.3, rust * 0.85)
	for i in 3:
		hoop.call(b - ax * (0.3 + i * 0.4), rm * (0.92 - i * 0.04), 0.12, dark)
	var back := b - ax * 1.5 # ในเครื่องยนต์ยังร้อน
	for i in 28:
		var t0 := i * TAU / 28.0
		var t1 := (i + 1) * TAU / 28.0
		tri("white", back, back + (s1 * cos(t0) + s2 * sin(t0)) * rm, back + (s1 * cos(t1) + s2 * sin(t1)) * rm, ax, ax, ax, Color(1.0, 0.4, 0.12), 1.3)
	var hub := b - ax * 0.45
	for i in 11:
		if i == 3:
			continue
		var t := i * TAU / 11.0
		var d := s1 * cos(t) + s2 * sin(t)
		var e := s1 * -sin(t) + s2 * cos(t)
		quad("hull", hub + d * 0.4 - e * 0.12, hub + d * rm * 0.93 - e * 0.36, hub + d * rm * 0.93 + e * 0.36 - ax * 0.4, hub + d * 0.4 + e * 0.12 - ax * 0.15, dark)
	tube("hull", [hub - ax * 0.4, hub, hub + ax * 0.35, hub + ax * 0.6], [0.5, 0.52, 0.36, 0.02], 10, rust)
	lamp(b + ax * 0.9, Color(1.0, 0.5, 0.2), 1.1, 3.6)
	var side := (s1 * (1.0 if s1.z > 0.0 else -1.0) * 0.92 + s2 * 0.4).normalized()
	for i in 5: # หน้าต่าง
		var o: Vector3 = (c[6 + i / 2] as Vector3) + ax * ((i % 2) * 0.33) + side * (float(r[7]) + 0.08)
		var up := (s2 - side * s2.dot(side)).normalized()
		quad("white", o - ax * 0.12 - up * 0.14, o + ax * 0.12 - up * 0.14, o + ax * 0.12 + up * 0.14, o - ax * 0.12 + up * 0.14, Color(0.3, 0.9, 1.0), 0.2 if i == 2 else 0.9)
	var fin: Vector3 = (c[7] as Vector3) + s2 * (float(r[7]) - 0.1)
	_slab("hull", fin, fin + ax * 2.4, fin + ax * 0.7 + Vector3(-0.5, 1.9, 0), fin - ax * 0.2 + Vector3(-0.6, 1.7, 0), rust)
	var wing := Vector3(-5.6, 1.05, -9.9)
	_slab("hull", wing, wing + Vector3(2.9, 0.1, 0.6), wing + Vector3(2.4, 1.3, -0.7), wing + Vector3(0.4, 1.6, -1.0), cream)
	for q: Array in [[4.6, -11.4, 1.9, 0.6], [5.6, -11.9, 2.5, 0.5], [7.0, -12.2, 2.1, 0.4]]: # โครงซี่ที่หลุดออกมา
		var o := Vector3(q[0], height(q[0], q[1]) - 0.3, q[1])
		var pts: Array = []
		var rad: Array = []
		for i in 12:
			var t := i / 11.0 * 1.9
			pts.append(o + Vector3(float(q[3]) * (1.0 - cos(t)) * float(q[2]), sin(t) * float(q[2]), 0))
			rad.append(0.15 * (1.0 - i * 0.06))
		tube("hull", pts, rad, 6, dark * 1.6)


const FALL_SHADER := """
shader_type spatial;
render_mode specular_disabled, cull_disabled;
""" + PlanetKit.EVEN_NOISE + """
void fragment() {
	vec2 q = floor(UV * vec2(62.0, 120.0)) / vec2(62.0, 120.0);
	float t = floor(TIME * 10.0) / 10.0;
	float n = vnoise(vec2(q.x * 16.0, q.y * 7.0 - t * 3.4)) * 0.6 + vnoise(vec2(q.x * 40.0, q.y * 12.0 - t * 5.0)) * 0.4;
	if (abs(q.x - 0.5) > 0.42 + (vnoise(vec2(q.y * 9.0, q.x * 2.0 + t)) - 0.5) * 0.16) discard;
	vec3 c = mix(vec3(0.05, 0.2, 0.25), vec3(0.5, 0.78, 0.78), floor(n * 5.0) / 4.0);
	ALBEDO = c;
	EMISSION = c * 0.22;
}
"""
