extends SceneTree
## Generates 32x32 placeholder pixel-art textures (+ the player sprite sheet)
## into res://art/placeholder/. Replace any PNG with Pixelorama art later —
## existing files are skipped unless you pass `-- force`.
##
## Run:  godot --headless --path . --script res://scripts/tools/gen_placeholders.gd [-- force]

const OUT := "res://art/placeholder/"
const T := 32                 # tile size

# Player sheet layout (must match scripts/player/sheet_sprite.gd defaults)
const FW := 32                # frame width  (px)
const FH := 56                # frame height (px) -> 1.75 m at 32 px/m
const DIRS := 5               # rows: S, SE, E, NE, N  (west side = flip_h)
const FRAMES := 5             # cols: idle, walk1..walk4

var force := false
var rng := RandomNumberGenerator.new()


func _init() -> void:
	force = "force" in OS.get_cmdline_user_args()
	rng.seed = 1979
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("metal_plate.png", _metal_plate())
	_save("floor_grate.png", _floor_grate())
	_save("pipe.png", _pipe())
	var sp := _screen_panel()
	_save("screen_panel.png", sp[0])
	_save("screen_panel_emit.png", sp[1])
	_save("hazard_stripe.png", _hazard())
	_save("player_sheet.png", _player_sheet())
	quit()


func _save(file: String, img: Image) -> void:
	var path := OUT + file
	if FileAccess.file_exists(path) and not force:
		print("skip (exists): ", path)
		return
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path, " (err=", err, ")")


# ---------------------------------------------------------------- helpers

func _new(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func _jit(c: Color, amt: float) -> Color:
	var v := rng.randf_range(-amt, amt)
	return Color(clampf(c.r + v, 0, 1), clampf(c.g + v, 0, 1), clampf(c.b + v, 0, 1), c.a)


func _rect(im: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1, im.get_height() - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, im.get_width() - 1) + 1):
			im.set_pixel(x, y, c)


func _px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


# ---------------------------------------------------------------- tiles

func _metal_plate() -> Image:
	var im := _new(T, T)
	var base := Color("3b4249")
	for y in T:
		for x in T:
			var c := _jit(base, 0.03)
			c = c.lightened(sin(x * 1.7) * 0.015)
			im.set_pixel(x, y, c)
	# bevelled tile edges (light top/left, dark bottom/right) -> reads as plates when tiled
	for i in T:
		im.set_pixel(i, 0, Color("5a636b"))
		im.set_pixel(0, i, Color("525a62"))
		im.set_pixel(i, T - 1, Color("1b1f23"))
		im.set_pixel(T - 1, i, Color("22272b"))
	# mid seam -> two plates per tile
	for x in range(1, T - 1):
		im.set_pixel(x, 15, Color("202529"))
		im.set_pixel(x, 16, Color("4d555c"))
	# rivets
	for p: Vector2i in [Vector2i(3, 3), Vector2i(28, 3), Vector2i(3, 12), Vector2i(28, 12),
			Vector2i(3, 19), Vector2i(28, 19), Vector2i(3, 28), Vector2i(28, 28)]:
		im.set_pixelv(p, Color("737c84"))
		im.set_pixelv(p + Vector2i(1, 1), Color("1b1f22"))
	# grime streaks running down from the seam
	for k in 4:
		var sx := rng.randi_range(5, 26)
		var sy := rng.randi_range(17, 20)
		for y in range(sy, mini(sy + rng.randi_range(4, 10), T - 1)):
			im.set_pixel(sx, y, im.get_pixel(sx, y).darkened(0.3))
	return im


func _floor_grate() -> Image:
	var im := _new(T, T)
	for y in T:
		for x in T:
			var bx := x % 8
			var by := y % 8
			var c: Color
			if bx <= 1 or by <= 1:
				# bars: bevel (top-left light, second row darker)
				c = Color("4b5359") if (bx == 0 or by == 0) else Color("30363b")
				c = _jit(c, 0.025)
			else:
				# holes: near-black with faint machinery below
				c = Color("07090a") if rng.randf() > 0.12 else Color("151a1c")
			im.set_pixel(x, y, c)
	# worn bright spots on the bar crossings (footsteps)
	for k in 6:
		var x := rng.randi_range(0, 3) * 8
		var y := rng.randi_range(0, 3) * 8
		im.set_pixel(x, y, Color("68727a"))
	return im


func _pipe() -> Image:
	# U runs along the pipe, V wraps around it -> shade across rows.
	var im := _new(T, T)
	var dark := Color("1f2427")
	var mid := Color("4f565c")
	var hi := Color("8a949b")
	for y in T:
		var v := float(y) / float(T - 1)
		var s := sin(v * PI)                     # 0 at edges, 1 at centre
		var c := dark.lerp(mid, s)
		if y >= 9 and y <= 11:
			c = c.lerp(hi, 0.6)                  # specular strip
		for x in T:
			im.set_pixel(x, y, _jit(c, 0.02))
	# clamp band with bolts
	for x in range(12, 17):
		for y in T:
			var s2 := sin(float(y) / float(T - 1) * PI)
			im.set_pixel(x, y, Color("3a3424").lerp(Color("8a7740"), s2))
	for y: int in [6, 25]:
		im.set_pixel(14, y, Color("c9b26a"))
		im.set_pixel(14, y + 1, Color("1a1810"))
	# rust drip
	for x in range(20, 23):
		for y in range(16, 30):
			if rng.randf() < 0.5:
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(Color("5a3a22"), 0.5))
	return im


func _screen_panel() -> Array[Image]:
	var im := _new(T, T)
	var em := _new(T, T)
	em.fill(Color.BLACK)
	# bezel
	_rect(im, 0, 0, T - 1, T - 1, Color("1e2327"))
	for i in T:
		im.set_pixel(i, 0, Color("444c53"))
		im.set_pixel(0, i, Color("3a4248"))
		im.set_pixel(i, T - 1, Color("0e1113"))
		im.set_pixel(T - 1, i, Color("111416"))
	# screen
	var scr_bg := Color("03140b")
	for y in range(3, 23):
		for x in range(3, 29):
			var c := scr_bg.darkened(0.35) if y % 2 == 0 else scr_bg
			im.set_pixel(x, y, c)
			em.set_pixel(x, y, Color("021c0d") if y % 2 else Color("011208"))
	var glyph := Color("5dff8a")
	# text lines
	for ly: int in [5, 8, 11]:
		var length := rng.randi_range(10, 22)
		for x in range(5, 5 + length):
			if rng.randf() < 0.75:
				var g := glyph.darkened(rng.randf_range(0.0, 0.35))
				im.set_pixel(x, ly, g)
				em.set_pixel(x, ly, g)
	# waveform
	for x in range(5, 27):
		var y := 17 + int(round(sin(x * 0.9) * 2.0 + rng.randf_range(-0.6, 0.6)))
		im.set_pixel(x, y, glyph)
		em.set_pixel(x, y, glyph)
	# blinking cursor block
	_rect(im, 24, 11, 25, 12, glyph)
	_rect(em, 24, 11, 25, 12, glyph)
	# buttons under the screen
	var btn := [Color("d0402a"), Color("e0a030"), Color("40c060"), Color("2a3036"), Color("2a3036")]
	for i in btn.size():
		var bx := 5 + i * 5
		_rect(im, bx, 25, bx + 2, 27, btn[i])
		if i < 3:
			_rect(em, bx, 25, bx + 2, 27, (btn[i] as Color).darkened(0.3))
	# vent slots
	for x in range(5, 27, 2):
		im.set_pixel(x, 29, Color("0b0d0f"))
	return [im, em]


func _hazard() -> Image:
	var im := _new(T, T)
	for y in T:
		for x in T:
			var stripe := ((x + y) / 8) % 2 == 0
			var c := Color("c9a227") if stripe else Color("1a1a1a")
			c = _jit(c, 0.05)
			if rng.randf() < 0.08:
				c = c.lerp(Color("4a4a48"), 0.6)   # chipped paint
			im.set_pixel(x, y, c)
	return im


# ---------------------------------------------------------------- player

func _player_sheet() -> Image:
	var img := _new(FW * FRAMES, FH * DIRS)
	for d in DIRS:
		for f in FRAMES:
			var fr := _astronaut(d, f)
			img.blit_rect(fr, Rect2i(0, 0, FW, FH), Vector2i(f * FW, d * FH))
	return img


## d: 0=S(front) 1=SE 2=E(side) 3=NE 4=N(back). f: 0=idle, 1..4=walk.
func _astronaut(d: int, f: int) -> Image:
	var im := _new(FW, FH)
	var suit := Color("c9c5b8")
	var suit_dk := Color("8d897e")
	var boot := Color("4a4844")
	var accent := Color("c86a2a")
	var pack := Color("62625d")
	var visor := Color("1f4352")
	var visor_hi := Color("8fd6e8")

	var walk := f > 0
	var ph := f - 1                                   # 0..3
	var oy := -1 if walk and (ph == 1 or ph == 3) else 0   # bob up on passing frames
	var cx := 16
	var half_w := [6, 6, 4, 6, 6][d] as int          # torso half-width
	var is_side := d == 2
	var is_back := d == 4

	# --- legs (feet on y = FH-1)
	var lift_l := 0
	var lift_r := 0
	var off_l := 0
	var off_r := 0
	if walk:
		if ph == 0:
			lift_l = 2; off_l = 3; off_r = -3
		elif ph == 2:
			lift_r = 2; off_l = -3; off_r = 3
	if not is_side:
		# front/back/diagonal: stride shows as a lifted foot (+ small x offset on diagonals)
		var dx := 1 if (d == 1 or d == 3) else 0
		var lx := cx - 5 + (off_l * dx) / 3
		var rx := cx + 1 + (off_r * dx) / 3
		_rect(im, lx, 38 + oy, lx + 3, FH - 1 - lift_l, suit_dk)
		_rect(im, rx, 38 + oy, rx + 3, FH - 1 - lift_r, suit)
		_rect(im, lx, FH - 3 - lift_l, lx + 3, FH - 1 - lift_l, boot)
		_rect(im, rx, FH - 3 - lift_r, rx + 3, FH - 1 - lift_r, boot)
	else:
		var bx := cx - 2 + off_r
		var fx := cx - 2 + off_l
		_rect(im, bx, 38 + oy, bx + 3, FH - 1 - lift_r, suit_dk)
		_rect(im, bx, FH - 3 - lift_r, bx + 4, FH - 1 - lift_r, boot.darkened(0.2))
		_rect(im, fx, 38 + oy, fx + 3, FH - 1 - lift_l, suit)
		_rect(im, fx, FH - 3 - lift_l, fx + 4, FH - 1 - lift_l, boot)

	# --- backpack (behind torso)
	if is_side:
		_rect(im, cx - half_w - 4, 20 + oy, cx - half_w, 33 + oy, pack)
	elif d == 3:
		_rect(im, cx - half_w - 2, 20 + oy, cx - half_w + 1, 33 + oy, pack)
	elif d == 1:
		_rect(im, cx - half_w - 1, 21 + oy, cx - half_w, 31 + oy, pack.darkened(0.2))

	# --- torso
	_rect(im, cx - half_w, 20 + oy, cx + half_w - 1, 38 + oy, suit)
	_rect(im, cx + half_w - 2, 20 + oy, cx + half_w - 1, 38 + oy, suit_dk)   # shade side
	_rect(im, cx - half_w, 34 + oy, cx + half_w - 1, 35 + oy, Color("3a3a38"))  # belt
	_rect(im, cx - half_w, 21 + oy, cx + half_w - 1, 21 + oy, accent)          # shoulder stripe
	if d == 0 or d == 1:
		# chest control unit
		var px0 := cx - 3 + (1 if d == 1 else 0)
		_rect(im, px0, 25 + oy, px0 + 5, 29 + oy, Color("5a5a56"))
		_px(im, px0 + 1, 26 + oy, Color("5dff8a"))
		_px(im, px0 + 3, 26 + oy, Color("e04030"))
	if is_back:
		_rect(im, cx - 5, 20 + oy, cx + 4, 33 + oy, pack)
		_rect(im, cx - 4, 22 + oy, cx + 3, 22 + oy, pack.darkened(0.35))
		_rect(im, cx - 4, 24 + oy, cx + 3, 24 + oy, pack.darkened(0.35))
		_px(im, cx + 2, 30 + oy, Color("e0a030"))

	# --- arms (swing opposite to legs)
	var swing := 0
	if walk:
		swing = 1 if ph == 0 else (-1 if ph == 2 else 0)
	if is_side:
		var ax := cx - 1 - swing * 2
		_rect(im, ax, 21 + oy, ax + 2, 32 + oy, suit_dk.lightened(0.1))
		_rect(im, ax, 31 + oy, ax + 2, 33 + oy, boot)  # glove
	else:
		var la := cx - half_w - 3
		var ra := cx + half_w
		_rect(im, la, 21 + oy + swing, la + 2, 32 + oy + swing, suit)
		_rect(im, ra, 21 + oy - swing, ra + 2, 32 + oy - swing, suit_dk)
		_rect(im, la, 32 + oy + swing, la + 2, 34 + oy + swing, boot)
		_rect(im, ra, 32 + oy - swing, ra + 2, 34 + oy - swing, boot)

	# --- helmet
	var hcx := cx + (1 if is_side else 0)
	var hcy := 12 + oy
	var r := 7
	for y in range(hcy - r - 1, hcy + r + 2):
		for x in range(hcx - r - 1, hcx + r + 2):
			var dx2 := x - hcx
			var dy2 := y - hcy
			if dx2 * dx2 + dy2 * dy2 <= r * r + 3:
				var c := suit if dx2 < 3 else suit_dk
				if dy2 < -4 and dx2 < 0:
					c = suit.lightened(0.15)
				_px(im, x, y, c)
	# neck ring
	_rect(im, cx - 4, 19 + oy, cx + 3, 19 + oy, Color("6a6a66"))
	# visor
	var vx := [hcx - 4, hcx - 2, hcx + 2, hcx + 4, 99][d] as int
	var vw := [8, 8, 5, 3, 0][d] as int
	if vw > 0:
		for y in range(hcy - 3, hcy + 4):
			for x in range(vx, vx + vw):
				if im.get_pixel(x, y).a > 0.0 and (x - hcx) * (x - hcx) + (y - hcy) * (y - hcy) <= (r - 1) * (r - 1):
					im.set_pixel(x, y, visor)
		_px(im, vx + 1, hcy - 2, visor_hi)
		_px(im, vx + 2, hcy - 2, visor_hi)
		_px(im, vx + 1, hcy - 1, visor_hi.darkened(0.3))
	# helmet lamp
	if d != 4:
		_px(im, hcx - r + (2 if d >= 2 else 1), hcy - 3, Color("ffe08a"))

	return _outline(im, Color("101214"))


func _outline(src: Image, col: Color) -> Image:
	var out := src.duplicate() as Image
	var w := src.get_width()
	var h := src.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + o.x
				var ny := y + o.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.0:
					out.set_pixel(x, y, col)
					break
	return out
