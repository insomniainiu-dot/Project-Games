extends SceneTree
## วาดศัตรูชุดทะเลทราย 6 ตัว ให้อยู่ในโลกเดียวกับ 5 อาชีพ (หน้ากากหายใจ เกราะเหล็กสึก ผ้าคลุมเปื้อนทราย)
## ปั้นเป็นรูปทรง 3D (SDF) เรนเดอร์ละเอียด 2 เท่า แล้วเฉลี่ยลงพิกเซลขนาดเดียวกับตัวละคร (นุ่มเท่ากัน)
##   ได้ไฟล์: monsters/desert/<id>.png  ชีต 4 คอลัมน์ x 2 แถว (แถวบน = ยืนหายใจ หันหน้า, แถวล่าง = เดิน หันซ้าย)
##           monsters/desert/<id>.pxo  เปิดแก้ใน Pixelorama ได้
## Run (ต้องมีหน้าต่าง ไม่ใช่ --headless เพราะใช้การ์ดจอวาด):
##   godot --path . --script res://scripts/tools/gen_monsters.gd [-- force] [-- only=dune_raider] [-- preview=<png>]
## ปกติจะข้ามตัวที่มี .pxo แล้ว เพื่อไม่ทับงานที่แก้ด้วยมือ (ใส่ force เพื่อวาดใหม่)
##
## หน่วยในโมเดล: 1.0 = 10 พิกเซล, y = สูง (เท้าอยู่ที่ 0), z = ด้านหน้าของตัว

const ClassGen := preload("res://scripts/tools/gen_class_sprites.gd")
const DIR := "res://monsters/desert/"
const COLS := 4
const ROWS := 2
const SS := 2 # เรนเดอร์ละเอียดกี่เท่าก่อนย่อ

## size = ขนาดเฟรม, yaw = มุมหันตอนยืน (องศา), pad = พิกเซลใต้เท้า (รูปทรงอยู่ใน SHAPES)
const MONSTERS := {
	"dune_raider": {"size": Vector2i(64, 58), "yaw": 22.0, "pad": 5},
	"raider_warlord": {"size": Vector2i(90, 72), "yaw": 20.0, "pad": 6},
	"ash_trooper": {"size": Vector2i(60, 70), "yaw": 22.0, "pad": 5},
	"veiled_oracle": {"size": Vector2i(76, 78), "yaw": 14.0, "pad": 5},
	"dust_stalker": {"size": Vector2i(80, 54), "yaw": 46.0, "pad": 9},
	"rockhide_grazer": {"size": Vector2i(96, 78), "yaw": 46.0, "pad": 10},
}


func _initialize() -> void:
	var force := false
	var only := ""
	var preview := ""
	for a in OS.get_cmdline_user_args():
		if a == "force": force = true
		if a.begins_with("only="): only = a.substr(5)
		if a.begins_with("preview="): preview = a.substr(8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var shots: Array[Image] = []
	for id: String in MONSTERS:
		if only != "" and id != only:
			continue
		if FileAccess.file_exists(DIR + id + ".pxo") and not force:
			print("skip (exists): ", id)
			continue
		var img: Image = await _render(id)
		_save(id, img)
		shots.append(img)
		print("wrote ", id)
	if preview != "":
		_save_preview(shots, preview)
	quit()


func _render(id: String) -> Image:
	var size: Vector2i = MONSTERS[id].size
	var vp := SubViewport.new()
	vp.size = Vector2i(size.x * COLS, size.y * ROWS) * SS
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = vp.size
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = HEAD + SHAPES[id] + TAIL
	m.set_shader_parameter("cell", Vector2(size * SS))
	m.set_shader_parameter("yaw", deg_to_rad(float(MONSTERS[id].yaw)))
	m.set_shader_parameter("pad", float(MONSTERS[id].pad) * SS)
	m.set_shader_parameter("unit", 10.0 * SS)
	rect.material = m
	vp.add_child(rect)
	root.add_child(vp)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return _shrink(img)


## เฉลี่ยพื้นที่แบบเดียวกับตัวละคร: สีนุ่ม ขอบยังคม
func _shrink(src: Image) -> Image:
	@warning_ignore("integer_division")
	var out := Image.create_empty(src.get_width() / SS, src.get_height() / SS, false, Image.FORMAT_RGBA8)
	for y in out.get_height():
		for x in out.get_width():
			var sum := Vector3.ZERO
			var n := 0
			for j in SS:
				for i in SS:
					var c := src.get_pixel(x * SS + i, y * SS + j)
					if c.a > 0.5:
						sum += Vector3(c.r, c.g, c.b)
						n += 1
			if n * 2 >= SS * SS:
				sum /= n
				out.set_pixel(x, y, Color(sum.x, sum.y, sum.z, 1.0))
	return out


func _save(id: String, img: Image) -> void:
	var size: Vector2i = MONSTERS[id].size
	img.save_png(DIR + id + ".png")
	var frames: Array[Image] = []
	for i in COLS * ROWS:
		@warning_ignore("integer_division")
		frames.append(img.get_region(Rect2i(Vector2i(i % COLS, i / COLS) * size, size)))
	var tags: Array[Dictionary] = [{"name": "idle_front", "from": 1, "to": COLS}, {"name": "walk_left", "from": COLS + 1, "to": COLS * 2}]
	ClassGen.save_pxo(DIR + id + ".pxo", id, size, frames, tags)


## แผ่นรวมทุกตัว ขยาย 4 เท่า (เฟรมแรกของแต่ละแถว)
func _save_preview(shots: Array[Image], path: String) -> void:
	var out := Image.create_empty(2040, 720, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.72, 0.55, 0.36))
	for i in shots.size():
		var img := shots[i]
		@warning_ignore("integer_division")
		var s := Vector2i(img.get_width() / COLS, img.get_height() / ROWS)
		for r in ROWS:
			var f := img.get_region(Rect2i(Vector2i(r, r) * s, s))
			f.resize(s.x * 4, s.y * 4, Image.INTERPOLATE_NEAREST)
			@warning_ignore("integer_division")
			var at := Vector2i((i % 3) * 680 + r * 340 - f.get_width() / 2 + 170, 355 * (1 + i / 3) - f.get_height())
			out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), at)
	out.save_png(path)

# ================================================================ โค้ดเรนเดอร์
const HEAD := """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 cell;
uniform float yaw;
uniform float pad;  // พิกเซลใต้ระดับเท้า
uniform float unit; // กี่พิกเซลต่อ 1 หน่วยโมเดล

float hash(vec3 p) { p = fract(p * vec3(12.34, 45.61, 78.23)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec2 rot(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
float ball(vec3 p, vec3 c, vec3 r) { p -= c; float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 0.001); }
float limb(vec3 p, vec3 a, vec3 b, float ra, float rb) { vec3 pa = p - a; vec3 ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - mix(ra, rb, h); }
float block(vec3 p, vec3 c, vec3 s, float r) { vec3 q = abs(p - c) - s + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ring(vec3 p, vec3 c, float R, float r) { p -= c; return length(vec2(length(p.xz) - R, p.y)) - r; }
float hoop(vec3 p, vec3 c, float R, float r) { p -= c; return length(vec2(length(p.xy) - R, p.z)) - r; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
void put(inout vec2 r, float d, float m) { if (d < r.x) r = vec2(d, m); }
// เสื้อคลุม: กรวยจาก y0 (รัศมี r0) ถึง y1 (รัศมี r1) ชายขาดรุ่งริ่ง
float robe(vec3 p, float y0, float y1, float r0, float r1, float folds, float rag, float t) {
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
	return map(p, t, walk) * vec2(0.8, 1.0);
}
// ยิงแสงของพิกเซล px ได้ (ระยะ, วัสดุ) ระยะ > 50 = ไม่โดน
vec3 ray_o(vec2 px, mat3 view) { return view * vec3((px.x - cell.x * 0.5) / unit, (cell.y - pad - px.y) / unit, 14.0); }
vec2 trace(vec3 o, vec3 d, float t, float walk) {
	float s = 0.0;
	for (int i = 0; i < 90; i++) {
		vec2 r = scene(o + d * s, t, walk);
		if (r.x < 0.012) return vec2(s, r.y);
		s += r.x;
		if (s > 28.0) break;
	}
	return vec2(99.0, -1.0);
}
void fragment() {
	vec2 fc = floor(FRAGCOORD.xy);
	vec2 id = floor(fc / cell);
	vec2 px = fc - id * cell + 0.5;
	float t = id.x * 1.5707963;
	float walk = id.y;
	float a = walk > 0.5 ? 1.45 : yaw;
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

# ================================================================ รูปทรงแต่ละตัว
## โครงคน สัดส่วนเดียวกับ 5 อาชีพ (หัวเล็ก ไหล่กว้าง รองเท้าหนา)  w = ความล่ำ, rh/lh = มือขวา/ซ้าย
const MAN := """
vec2 man(vec3 p, vec3 u, float t, float walk, float w, vec3 rh, vec3 lh) {
	vec2 r = vec2(99.0, 0.0);
	float st = walk * sin(t) * 0.75;
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		float z = st * s; float up = walk * max(0.0, cos(t) * s) * 0.4;
		vec3 hip = vec3(0.4 * s * w, 1.75, 0.0);
		vec3 knee = vec3(0.54 * s * w, 1.02 + up * 0.5, 0.16 + z * 0.55);
		vec3 foot = vec3(0.6 * s * w, 0.3 + up, -0.02 + z);
		put(r, limb(p, hip, knee, 0.38 * w, 0.29 * w), 1.0);
		put(r, limb(p, knee, foot, 0.28 * w, 0.3 * w), 8.0);
		put(r, ball(p, knee + vec3(0.02 * s, 0.02, 0.16 * w), vec3(0.25, 0.27, 0.2) * w), 4.0);
		put(r, block(p, foot + vec3(0.03 * s, -0.1, 0.16), vec3(0.32 * w, 0.2, 0.5), 0.13), 3.0);
	}
	put(r, smin(ball(u, vec3(0.0, 1.85, 0.0), vec3(0.64 * w, 0.42, 0.48 * w)), block(u, vec3(0.0, 2.68, 0.0), vec3(0.76 * w, 0.58, 0.46 * w), 0.26), 0.4), 1.0);
	put(r, block(u, vec3(0.0, 1.98, 0.0), vec3(0.68 * w, 0.12, 0.52 * w), 0.1), 3.0);
	put(r, block(u, vec3(0.0, 1.98, 0.53 * w), vec3(0.16, 0.14, 0.06), 0.03), 4.0);
	put(r, limb(u, vec3(0.0, 3.0, 0.0), vec3(0.0, 3.5, 0.05), 0.3, 0.26), 1.0);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		vec3 hand = i == 0 ? lh : rh;
		vec3 sh = vec3(0.92 * s * w, 2.98, 0.0);
		vec3 el = mix(sh, hand, 0.5) + vec3(0.22 * s, -0.05, -0.18);
		put(r, limb(u, sh, el, 0.3 * w, 0.24 * w), 1.0);
		put(r, limb(u, el, hand, 0.27 * w, 0.23 * w), 8.0);
		put(r, ball(u, hand, vec3(0.24) * mix(1.0, w, 0.7)), 3.0);
	}
	return r;
}
"""

const SHAPES := {
	# โจรทะเลทราย: ฮู้ดและเสื้อคลุมสีทราย หน้ากากกรองอากาศสองกระบอก ใบมีดสั้น
	"dune_raider": """
const vec3 PAL[10] = { vec3(0.78, 0.55, 0.4), vec3(0.25, 0.25, 0.28), vec3(0.82, 0.63, 0.4), vec3(0.4, 0.25, 0.16), vec3(0.42, 0.43, 0.46), vec3(0.85, 0.83, 0.78), vec3(1.0, 0.6, 0.2), vec3(0.1, 0.1, 0.12), vec3(0.52, 0.44, 0.3), vec3(0.72, 0.3, 0.14) };
""" + MAN + """
vec2 map(vec3 p, float t, float walk) {
	vec3 u = p - vec3(0.0, sin(t) * 0.05 + walk * abs(cos(t)) * 0.1, 0.0);
	float sw = walk * sin(t) * 0.35;
	vec3 rh = vec3(-1.38, 1.85, 0.55 - sw); vec3 lh = vec3(1.3, 1.8, 0.4 + sw);
	vec2 r = man(p, u, t, walk, 1.0, rh, lh);
	// เสื้อคลุมยาวเปิดหน้า
	float coat = robe(u, 0.55, 3.3, 1.2, 0.8, 6.0, 0.55, t);
	coat = max(coat, -robe(u, -1.0, 5.0, 1.06, 0.62, 6.0, 0.0, t));
	coat = max(coat, 0.42 - abs(u.x) - step(u.z, 0.0) * 9.0);
	put(r, coat, 2.0);
	// ผ้าคลุมไหล่ + ฮู้ด
	put(r, max(ball(u, vec3(0.0, 2.95, -0.02), vec3(1.22, 0.62, 0.86)), 2.72 - u.y + 0.1 * sin(u.x * 6.0)), 2.0);
	vec3 h = u - vec3(0.0, 3.98, 0.1);
	put(r, ball(h, vec3(0.0), vec3(0.5, 0.56, 0.52)), 7.0);
	float hood = smin(ball(h, vec3(0.0, 0.06, -0.1), vec3(0.68, 0.7, 0.68)), limb(h, vec3(0.0, 0.35, -0.35), vec3(0.0, 0.42, -0.85), 0.4, 0.12), 0.3);
	hood = smin(hood, ball(h, vec3(0.0, -0.62, -0.1), vec3(0.82, 0.34, 0.66)), 0.3);
	hood = max(hood, -limb(h, vec3(0.0, -0.06, 0.2), vec3(0.0, -0.12, 1.2), 0.54, 0.72));
	put(r, hood * 0.85, 2.0);
	// แว่นแถบเดียว + หน้ากากกรองอากาศ
	put(r, block(h, vec3(0.0, 0.14, 0.44), vec3(0.42, 0.15, 0.12), 0.06), 7.0);
	for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; put(r, ball(h, vec3(0.2 * s, 0.14, 0.56), vec3(0.11, 0.09, 0.08)), 6.0); }
	put(r, smin(ball(h, vec3(0.0, -0.24, 0.44), vec3(0.3, 0.26, 0.26)), block(h, vec3(0.0, -0.3, 0.62), vec3(0.12, 0.12, 0.12), 0.05), 0.1), 4.0);
	for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; put(r, limb(h, vec3(0.26 * s, -0.32, 0.5), vec3(0.42 * s, -0.4, 0.68), 0.17, 0.18), 4.0); put(r, ball(h, vec3(0.45 * s, -0.42, 0.8), vec3(0.12, 0.12, 0.08)), 7.0); }
	// สายสะพาย + ถุง + ถังน้ำ
	put(r, limb(u, vec3(-0.55, 3.0, 0.52), vec3(0.6, 2.0, 0.56), 0.1, 0.1), 9.0);
	put(r, block(u, vec3(0.72, 1.72, 0.42), vec3(0.28, 0.3, 0.2), 0.08), 3.0);
	put(r, limb(u, vec3(-0.36, 1.9, -0.95), vec3(-0.36, 2.9, -0.9), 0.26, 0.26), 4.0);
	put(r, limb(u, vec3(0.3, 1.9, -0.95), vec3(0.3, 2.9, -0.9), 0.26, 0.26), 4.0);
	// ใบมีดสั้น
	vec3 k = u - rh; k.xy = rot(k.xy, -1.0); k.z -= 0.12;
	put(r, block(k, vec3(0.0, -0.32, 0.0), vec3(0.17, 0.06, 0.12), 0.02), 9.0);
	float y = clamp(-k.y - 0.35, 0.0, 1.3);
	put(r, block(k, vec3(0.03 * y, -1.12, 0.0), vec3(0.19 - 0.12 * smoothstep(0.8, 1.3, y), 0.8, 0.06), 0.02) * 0.8, 5.0);
	return r;
}
""",
	# หัวหน้าโจร: เกราะเศษยานหนา คอเกราะสูง ท่อหายใจ แถบสีส้ม ค้อนลูกสูบ
	"raider_warlord": """
const vec3 PAL[10] = { vec3(0.7, 0.5, 0.36), vec3(0.2, 0.19, 0.2), vec3(0.6, 0.27, 0.13), vec3(0.32, 0.21, 0.15), vec3(0.36, 0.35, 0.35), vec3(0.8, 0.76, 0.68), vec3(1.0, 0.5, 0.15), vec3(0.09, 0.08, 0.09), vec3(0.46, 0.38, 0.29), vec3(0.88, 0.36, 0.12) };
""" + MAN + """
vec2 map(vec3 q, float t, float walk) {
	float S = 1.12;
	vec3 p = q / S;
	vec3 u = p - vec3(0.0, sin(t) * 0.05 + walk * abs(cos(t)) * 0.08, 0.0);
	float sw = walk * sin(t) * 0.25;
	vec3 rh = vec3(-1.95, 1.95, 0.75 - sw); vec3 lh = vec3(1.85, 1.6, 0.45 + sw);
	vec2 r = man(p, u, t, walk, 1.36, rh, lh);
	// แผ่นอก + หมุด + แถบสี
	put(r, block(u, vec3(0.0, 2.78, 0.3), vec3(0.92, 0.5, 0.48), 0.2), 4.0);
	put(r, block(u, vec3(0.42, 2.78, 0.76), vec3(0.13, 0.42, 0.06), 0.02), 9.0);
	put(r, block(u, vec3(-0.35, 2.7, 0.77), vec3(0.26, 0.2, 0.06), 0.03), 7.0);
	put(r, block(u, vec3(0.0, 2.24, 0.42), vec3(0.62, 0.16, 0.3), 0.08), 8.0);
	// คอเกราะสูงแบบวงแหวน
	put(r, max(abs(length(u.xz * vec2(1.0, 1.1) - vec2(0.0, 0.0)) - 0.78) - 0.11, abs(u.y - 3.5 + u.z * 0.22) - 0.32) * 0.85, 4.0);
	put(r, ring(u + vec3(0.0, u.z * 0.22, 0.0), vec3(0.0, 3.84, 0.0), 0.8, 0.1), 8.0);
	// ไหล่เศษยาน
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		vec3 c = vec3(1.42 * s, 3.12, 0.0);
		put(r, max(ball(u, c, vec3(0.74, 0.62, 0.74)), 2.9 - u.y), 4.0);
		put(r, max(ball(u, c, vec3(0.8, 0.68, 0.8)), abs(u.x - 1.5 * s) - 0.13), i == 0 ? 9.0 : 8.0);
		put(r, block(u, vec3(1.5 * s, 2.72, 0.0), vec3(0.42, 0.2, 0.56), 0.08), 8.0);
		put(r, block(p, vec3(0.8 * s, 1.42, 0.34), vec3(0.34, 0.42, 0.14), 0.08), 4.0);
	}
	// หมวกเกราะ + ช่องมอง + ท่อหายใจ
	vec3 h = u - vec3(0.0, 4.12, 0.12);
	put(r, smin(ball(h, vec3(0.0, 0.05, 0.0), vec3(0.54, 0.58, 0.58)), block(h, vec3(0.0, -0.22, 0.26), vec3(0.34, 0.26, 0.34), 0.12), 0.15), 8.0);
	put(r, block(h, vec3(0.0, 0.08, 0.5), vec3(0.42, 0.13, 0.1), 0.04), 7.0);
	put(r, block(h, vec3(0.0, 0.08, 0.57), vec3(0.32, 0.055, 0.06), 0.02), 6.0);
	put(r, block(h, vec3(0.0, -0.3, 0.6), vec3(0.2, 0.13, 0.08), 0.04), 4.0);
	for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; put(r, limb(h, vec3(0.24 * s, -0.32, 0.54), vec3(0.72 * s, -0.55, 0.35), 0.12, 0.12) + 0.02 * sin(h.x * 40.0), 7.0); }
	for (int i = 0; i < 2; i++) { // ปล่องไอเสียของเครื่องพยุงเกราะ
		float s = i == 0 ? 1.0 : -1.0;
		put(r, limb(u, vec3(0.62 * s, 2.6, -0.85), vec3(0.78 * s, 4.75, -0.95), 0.2, 0.17), 4.0);
		put(r, limb(u, vec3(0.77 * s, 4.6, -0.94), vec3(0.79 * s, 4.86, -0.96), 0.23, 0.23), 8.0);
		put(r, ball(u, vec3(0.8 * s, 5.02, -0.96), vec3(0.14, 0.1, 0.14)), 6.0);
	}
	// ผ้าเตี่ยวขาด + ผ้าคลุมหลัง
	put(r, block(u, vec3(0.0, 1.3, 0.62), vec3(0.32, 0.62 - 0.1 * sin(u.x * 14.0), 0.06), 0.03) * 0.8, 2.0);
	vec3 k = u; k.z += 0.1 * sin(u.y * 2.2 + t) + 0.1 * sin(u.x * 5.0);
	put(r, block(k, vec3(0.0, 2.0, -0.98), vec3(1.05 + (3.1 - u.y) * 0.1, 1.25 - 0.12 * sin(u.x * 9.0), 0.07), 0.04) * 0.75, 2.0);
	// ค้อนลูกสูบ
	vec3 g = u - rh; g.yz = rot(g.yz, walk * 0.75);
	put(r, limb(g, vec3(0.2, -1.6, 0.05), vec3(-0.35, 1.85, 0.0), 0.12, 0.12), 8.0);
	vec3 hh = g - vec3(-0.36, 1.95, 0.0); hh.xz = rot(hh.xz, 0.5);
	put(r, block(hh, vec3(0.0), vec3(0.78, 0.44, 0.44), 0.12), 4.0);
	put(r, block(hh, vec3(-0.92, 0.0, 0.0), vec3(0.2, 0.54, 0.54), 0.08), 8.0);
	put(r, block(hh, vec3(0.1, 0.0, 0.0), vec3(0.14, 0.48, 0.48), 0.04), 9.0);
	put(r, limb(hh, vec3(0.5, 0.0, 0.0), vec3(1.05, 0.0, 0.0), 0.26, 0.26), 6.0);
	return vec2(r.x * S, r.y);
}
""",
	# ทหารเถ้า: หมวกเรียบไร้หน้า ปลอกคอสูง เกราะเทาซีด หอกปลายพลังงาน
	"ash_trooper": """
const vec3 PAL[10] = { vec3(0.7, 0.5, 0.36), vec3(0.17, 0.17, 0.2), vec3(0.38, 0.13, 0.1), vec3(0.2, 0.17, 0.17), vec3(0.42, 0.42, 0.44), vec3(0.84, 0.79, 0.68), vec3(1.0, 0.45, 0.14), vec3(0.1, 0.1, 0.13), vec3(0.58, 0.54, 0.47), vec3(0.7, 0.5, 0.26) };
""" + MAN + """
vec2 map(vec3 p, float t, float walk) {
	vec3 u = p - vec3(0.0, sin(t) * 0.05 + walk * abs(cos(t)) * 0.1, 0.0);
	float sw = walk * sin(t) * 0.3;
	vec3 rh = vec3(-1.45, 2.25, 0.65); vec3 lh = vec3(1.32, 1.8, 0.35 + sw);
	vec2 r = man(p, u, t, walk, 1.05, rh, lh);
	// เกราะอกสองแผ่น + เกราะท้องเป็นปล้อง
	put(r, block(u, vec3(0.38, 2.82, 0.2), vec3(0.36, 0.4, 0.4), 0.14), 8.0);
	put(r, block(u, vec3(-0.38, 2.82, 0.2), vec3(0.36, 0.4, 0.4), 0.14), 8.0);
	put(r, block(u, vec3(0.0, 2.32, 0.24), vec3(0.42, 0.11, 0.3), 0.05), 4.0);
	put(r, ball(u, vec3(0.0, 2.86, 0.62), vec3(0.12)), 6.0);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		vec3 c = vec3(1.08 * s, 3.08, 0.0);
		vec3 k = u - c; k.xy = rot(k.xy, 0.35 * s); put(r, block(k, vec3(0.04 * s, 0.06, 0.0), vec3(0.42, 0.24, 0.5), 0.14), 8.0);
		put(r, max(ball(u, c + vec3(0.1 * s, -0.24, 0.0), vec3(0.48, 0.46, 0.54)), 2.62 - u.y), 4.0);
		put(r, block(p, vec3(0.62 * s, 1.5, 0.24), vec3(0.26, 0.34, 0.16), 0.08), 8.0);
	}
	// ปลอกคอ + หมวกโดมสีซีด กระจกดำทั้งหน้า เครื่องหายใจที่คาง
	put(r, max(abs(length(u.xz) - 0.52) - 0.1, abs(u.y - 3.42) - 0.2), 4.0);
	vec3 h = u - vec3(0.0, 4.08, 0.05);
	put(r, ball(h, vec3(0.0, 0.08, -0.05), vec3(0.6, 0.6, 0.62)), 5.0);
	put(r, max(ball(h, vec3(0.0, 0.04, 0.1), vec3(0.51, 0.45, 0.56)), 0.16 - h.z), 7.0);
	put(r, max(ball(h, vec3(0.0, 0.04, 0.12), vec3(0.51, 0.45, 0.56)), max(abs(h.y - 0.06) - 0.045, max(abs(h.x) - 0.3, 0.2 - h.z))), 6.0);
	put(r, block(h, vec3(0.0, -0.42, 0.42), vec3(0.3, 0.16, 0.22), 0.08), 4.0);
	for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; put(r, limb(h, vec3(0.56 * s, -0.05, 0.0), vec3(0.66 * s, -0.05, 0.0), 0.2, 0.17), 4.0); put(r, limb(h, vec3(0.28 * s, -0.46, 0.4), vec3(0.42 * s, -0.75, 0.3), 0.1, 0.1), 7.0); }
	put(r, limb(h, vec3(0.5, 0.2, -0.2), vec3(0.62, 1.05, -0.3), 0.045, 0.03), 4.0);
	// ผ้าเตี่ยวแดงเข้มขาดวิ่น หน้า/หลัง
	put(r, block(u, vec3(0.0, 1.22, 0.5 + walk * 0.15 * sin(t)), vec3(0.26, 0.72 - 0.1 * sin(u.x * 18.0), 0.05), 0.02) * 0.8, 2.0);
	put(r, block(u, vec3(0.0, 1.25, -0.52), vec3(0.5, 0.75 - 0.12 * sin(u.x * 11.0), 0.05), 0.02) * 0.8, 2.0);
	// หอกยาว
	vec3 g = u - rh; g.yz = rot(g.yz, walk * 0.5);
	put(r, limb(g, vec3(0.0, -2.0, 0.0), vec3(0.0, 2.0, 0.0), 0.075, 0.075), 3.0);
	put(r, block(g, vec3(0.0, 1.95, 0.0), vec3(0.13, 0.2, 0.13), 0.04), 9.0);
	float y = clamp((g.y - 2.1) / 1.3, 0.0, 1.0);
	put(r, block(g, vec3(0.0, 2.75, 0.0), vec3(0.24 * sin(3.14 * (0.22 + 0.72 * y)) + 0.02, 0.68, 0.06), 0.02) * 0.7, 5.0);
	put(r, block(g, vec3(0.0, 2.6, 0.06), vec3(0.05, 0.42, 0.04), 0.02), 6.0);
	put(r, limb(g, vec3(0.0, -2.0, 0.0), vec3(0.0, -2.3, 0.0), 0.1, 0.02), 4.0);
	return r;
}
""",
	# ผู้พยากรณ์หน้ากากทอง: คู่ตรงข้ามของ Psion ชุดดำแดง ปกตั้งสูง วงรัศมีหลังศีรษะ แขนเสื้อกว้างเหมือนปีก
	"veiled_oracle": """
const vec3 PAL[10] = { vec3(0.75, 0.6, 0.5), vec3(0.2, 0.17, 0.2), vec3(0.5, 0.15, 0.1), vec3(0.22, 0.13, 0.12), vec3(0.4, 0.38, 0.4), vec3(0.8, 0.74, 0.64), vec3(1.0, 0.56, 0.18), vec3(0.11, 0.09, 0.12), vec3(0.3, 0.1, 0.09), vec3(0.86, 0.62, 0.27) };
vec2 map(vec3 p, float t, float walk) {
	vec2 r = vec2(99.0, 0.0);
	vec3 u = p - vec3(0.0, 0.12 + sin(t) * 0.1, 0.0);
	// ชุดคลุมพื้น + เสื้อนอกเปิดหน้า
	put(r, robe(u, -0.05, 4.0, 1.5, 0.72, 10.0, 0.35, t), 7.0);
	float over = robe(u, 0.1, 4.1, 1.72, 0.92, 7.0, 0.5, -t);
	over = max(over, (0.36 + (3.9 - u.y) * 0.13 - abs(u.x)) * 0.8 - step(u.z, 0.0) * 9.0);
	put(r, over, 2.0);
	put(r, block(u, vec3(0.0, 1.75, 0.92 + (3.5 - u.y) * 0.2), vec3(0.2, 1.6, 0.06), 0.02) * 0.8, 9.0);
	// ไหล่กว้าง แขนเสื้อทรงปีก
	put(r, ball(u, vec3(0.0, 3.75, 0.0), vec3(1.35, 0.52, 0.72)), 2.0);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		vec3 sh = vec3(1.05 * s, 3.7, 0.0); vec3 ha = vec3(1.75 * s, 2.75, 0.85);
		put(r, limb(u, sh, ha, 0.42, 0.42), 2.0);
		vec3 k = u - ha; // ชายแขนเสื้อห้อยยาว
		float drop = clamp(-k.y / 1.7, 0.0, 1.0);
		put(r, block(k, vec3(-0.05 * s, -0.75, -0.2), vec3(0.32 * (1.0 - drop * 0.5), 1.0, 0.42 * (1.0 - drop * 0.6)), 0.08) * 0.75, 2.0);
		put(r, ball(u, ha + vec3(-0.08 * s, 0.05, 0.42), vec3(0.2, 0.17, 0.24)), 5.0);
		// ปกแหลมสูง
		vec3 c = u - vec3(0.62 * s, 4.65, -0.22); c.xy = rot(c.xy, 0.36 * s);
		float hgt = clamp((c.y + 0.9) / 2.0, 0.0, 1.0);
		put(r, block(c, vec3(0.0, 0.1, 0.0), vec3(0.42 * (1.0 - hgt * 0.75) + 0.03, 1.0, 0.09), 0.03) * 0.75, 2.0);
		put(r, block(c, vec3(-0.03 * s, 0.05, 0.08), vec3(0.32 * (1.0 - hgt * 0.8), 0.88, 0.06), 0.02) * 0.75, 7.0);
	}
	// ศีรษะคลุมผ้า หน้ากากทองไร้หน้า
	vec3 h = u - vec3(0.0, 4.72, 0.12);
	put(r, ball(h, vec3(0.0, 0.06, -0.06), vec3(0.54, 0.62, 0.56)), 7.0);
	float mask = max(ball(h, vec3(0.0, -0.02, 0.12), vec3(0.46, 0.62, 0.5)), 0.1 - h.z);
	put(r, mask, 9.0);
	put(r, max(mask - 0.03, max(abs(h.y - 0.08) - 0.045, abs(abs(h.x) - 0.18) - 0.1)), 6.0);
	put(r, max(mask - 0.03, max(abs(h.x) - 0.03, h.y + 0.05)), 7.0);
	// วงรัศมี + ซี่
	vec3 c = h - vec3(0.0, 0.25, -0.45);
	put(r, hoop(c, vec3(0.0), 1.18, 0.075), 9.0);
	put(r, hoop(c, vec3(0.0), 0.92, 0.035), 9.0);
	float a = atan(c.x, c.y); float seg = 0.5236; float b = (fract(a / seg + 0.5) - 0.5) * seg; float L = length(c.xy);
	vec3 q = vec3(sin(b) * L, cos(b) * L, c.z);
	put(r, limb(q, vec3(0.0, 1.2, 0.0), vec3(0.0, 1.55, 0.0), 0.075, 0.015), 9.0);
	// ลูกพลังลอยระหว่างมือ
	put(r, ball(u, vec3(0.0, 2.95 + sin(t + 1.0) * 0.1, 1.75), vec3(0.36 + 0.03 * sin(t * 2.0))), 6.0);
	put(r, ring(vec3(u.x, u.y - 2.95 - sin(t + 1.0) * 0.1 + u.x * 0.35, u.z - 1.75), vec3(0.0), 0.62, 0.05), 9.0);
	return r;
}
""",
	# นักล่าใต้ทราย: ไม่มีตา เกราะปล้อง ปากกลมฟันรอบวง ย่องด้วยขาหกข้าง
	"dust_stalker": """
const vec3 PAL[10] = { vec3(0.6, 0.44, 0.29), vec3(0.3, 0.22, 0.18), vec3(0.55, 0.36, 0.22), vec3(0.24, 0.18, 0.16), vec3(0.4), vec3(0.9, 0.84, 0.7), vec3(1.0, 0.5, 0.16), vec3(0.24, 0.07, 0.05), vec3(0.76, 0.58, 0.38), vec3(0.6, 0.17, 0.12) };
vec2 map(vec3 p, float t, float walk) {
	vec2 r = vec2(99.0, 0.0);
	vec3 u = p - vec3(0.0, sin(t) * 0.05, 0.0);
	// ลำตัวปล้องซ้อน เรียวไปหาง หน้าเชิดขึ้น
	float by = 1.35;
	put(r, limb(u, vec3(0.0, by, 1.2), vec3(0.0, by - 0.1, -1.8), 0.62, 0.42), 1.0);
	for (int i = 0; i < 9; i++) {
		float k = float(i) / 8.0;
		float z = mix(1.75, -3.3, k);
		vec3 c = vec3(sin(t + k * 4.0) * 0.16 * k, by + 0.2 + 0.5 * exp(-pow((k - 0.02) * 6.0, 2.0)) - 0.35 * k + 0.55 * k * k * k * k * 2.0, z);
		vec3 q = u - c; q.yz = rot(q.yz, 0.42 - 0.7 * k);
		float R = mix(0.86, 0.2, k * k * 0.5 + k * 0.5);
		put(r, max(ball(q, vec3(0.0), vec3(R, R * 0.86, 0.48)), -q.y - R * 0.35) * 0.9, 8.0);
		put(r, limb(q, vec3(0.0, R * 0.8, 0.0), vec3(0.0, R * 0.8 + 0.34 * (1.0 - k * 0.6), -0.4), 0.12, 0.02), 2.0);
		if (i < 6) { float dx = abs(q.x) - R * 0.86; put(r, length(vec3(dx, q.y + 0.02, q.z - 0.12)) - 0.09, 6.0); }
	}
	vec3 e = u - vec3(sin(t + 4.0) * 0.16, 1.95, -3.5);
	put(r, limb(e, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.75, 0.25), 0.16, 0.02), 5.0);
	// ขาแหลมหกข้าง
	for (int i = 0; i < 6; i++) {
		float s = i < 3 ? 1.0 : -1.0; int j = i < 3 ? i : i - 3;
		float g = t + ((j == 1) == (i < 3) ? 0.0 : 3.14159);
		float st = walk * sin(g) * 0.35; float up = walk * max(0.0, cos(g)) * 0.35;
		float z = 1.25 - float(j) * 1.2; float spread = (1.0 - float(j)) * 0.5;
		vec3 a = vec3(0.45 * s, by, z);
		vec3 k = vec3(1.35 * s, by + 0.62 + up * 0.6, z + spread * 0.5 + st * 0.5);
		vec3 f = vec3(1.75 * s, 0.08 + up, z + spread + st);
		put(r, limb(p, a, k, 0.25, 0.19), 1.0);
		put(r, ball(p, mix(a, k, 0.62) + vec3(0.0, 0.1, 0.0), vec3(0.34, 0.2, 0.26)), 8.0);
		put(r, limb(p, k, f, 0.22, 0.05), 3.0);
		put(r, limb(p, mix(k, f, 0.55), f, 0.13, 0.03), 5.0);
	}
	// หัว: โล่เกราะไร้ตา ปากกลมฟันรอบวง
	vec3 h = u - vec3(0.0, by + 0.72, 2.25); h.yz = rot(h.yz, -0.12);
	put(r, max(ball(h, vec3(0.0, 0.05, -0.1), vec3(0.8, 0.76, 0.82)), h.z - 0.42), 8.0);
	put(r, max(ball(h, vec3(0.0, 0.05, -0.1), vec3(0.7, 0.66, 0.9)), h.z - 0.5), 0.0);
	// ปากสามแฉกอ้าออก ฟันเรียงตามขอบ
	put(r, max(length(h.xy) - 0.46, abs(h.z - 0.42) - 0.1), 7.0);
	float a2 = atan(h.x, h.y); float L = length(h.xy); float sg = 2.0944;
	float b = (fract(a2 / sg + 0.5) - 0.5) * sg;
	vec3 m = vec3(sin(b) * L, cos(b) * L, h.z);
	vec3 f = m - vec3(0.0, 0.62, 0.82); f.yz = rot(f.yz, 0.75);
	put(r, ball(f, vec3(0.0, 0.0, -0.05), vec3(0.5, 0.62, 0.17)) * 0.7, 8.0);
	put(r, ball(f, vec3(0.0, -0.04, 0.07), vec3(0.38, 0.52, 0.12)) * 0.7, 9.0);
	float sx = f.x > 0.0 ? 1.0 : -1.0;
	for (int i = 0; i < 3; i++) { float y = float(i) * 0.3 - 0.25; float x = 0.4 - 0.1 * float(i); put(r, limb(f, vec3(x * sx, y, 0.06), vec3((x - 0.12) * sx, y + 0.05, 0.36), 0.085, 0.02) * 0.7, 5.0); }
	put(r, limb(f, vec3(0.0, 0.55, 0.02), vec3(0.0, 0.66, 0.42), 0.12, 0.02) * 0.7, 5.0);
	for (int i = 0; i < 3; i++) { float x = (float(i) - 1.0); put(r, limb(h, vec3(0.42 * x, 0.6 - abs(x) * 0.1, 0.0), vec3(0.72 * x, 1.05 - abs(x) * 0.2, -0.75), 0.17, 0.02), 2.0); }
	return r;
}
""",
	# สัตว์ยักษ์กระดองหิน: หัวเป็นโล่ไถทราย ขาเสา ช่องหายใจเรืองแสง
	"rockhide_grazer": """
const vec3 PAL[10] = { vec3(0.42, 0.33, 0.27), vec3(0.3, 0.23, 0.2), vec3(0.6, 0.35, 0.2), vec3(0.24, 0.18, 0.16), vec3(0.4), vec3(0.84, 0.76, 0.6), vec3(1.0, 0.52, 0.16), vec3(0.11, 0.08, 0.08), vec3(0.66, 0.48, 0.32), vec3(0.62, 0.52, 0.28) };
float rock(vec3 p, vec3 c, vec3 s, float a, float b) {
	p -= c; p.xz = rot(p.xz, a); p.xy = rot(p.xy, b);
	vec3 q = abs(p);
	float d = max(max(q.x - s.x, q.y - s.y), q.z - s.z);
	d = max(d, dot(q, vec3(0.577)) - (s.x + s.y + s.z) * 0.4);
	d = max(d, (q.x + q.y) * 0.707 - (s.x + s.y) * 0.56);
	return d * 0.85 + (noise(p * 2.2 + c) - 0.5) * 0.16;
}
vec2 map(vec3 p, float t, float walk) {
	vec2 r = vec2(99.0, 0.0);
	float br = sin(t) * 0.06;
	vec3 u = p - vec3(0.0, br, 0.0);
	put(r, smin(ball(u, vec3(0.0, 2.6, 0.7), vec3(1.4, 1.2, 1.5)), ball(u, vec3(0.0, 2.5, -1.3), vec3(1.3, 1.1, 1.5)), 0.9), 0.0);
	// ขาเสา ผิวเป็นปล้อง
	for (int i = 0; i < 4; i++) {
		float s = (i == 0 || i == 2) ? 1.0 : -1.0; float z = i < 2 ? 1.2 : -1.75;
		float g = t + (i == 0 || i == 3 ? 0.0 : 3.14159);
		float st = walk * sin(g) * 0.45; float up = walk * max(0.0, cos(g)) * 0.25;
		put(r, limb(p, vec3(0.95 * s, 2.1, z), vec3(1.1 * s, 0.45 + up, z + st), 0.62, 0.5) + 0.035 * sin(p.y * 11.0), 1.0);
		put(r, limb(p, vec3(1.1 * s, 0.2 + up, z + st), vec3(1.1 * s, 0.42 + up, z + st), 0.66, 0.54), 0.0);
		for (int j = 0; j < 3; j++) put(r, ball(p, vec3(1.1 * s + (float(j) - 1.0) * 0.4, 0.17 + up, z + 0.56 + st), vec3(0.19, 0.19, 0.16)), 5.0);
		put(r, rock(p, vec3(1.5 * s, 1.55 + up * 0.5, z + st * 0.4), vec3(0.24, 0.5, 0.48), 0.2 * s, 0.1), 8.0);
	}
	// กระดองหินเป็นแผ่นเหลื่อมกัน มียอดแหลม
	for (int i = 0; i < 4; i++) {
		float k = float(i); float z = 1.5 - k * 1.2; float big = i == 1 || i == 2 ? 1.0 : 0.82;
		put(r, rock(u, vec3(0.0, 3.62 + 0.25 * big - 0.12 * k, z), vec3(1.15 * big, 0.62, 0.8), 0.05 * k, 0.06), 8.0);
		put(r, rock(u, vec3(0.1, 4.3 * big + 0.35 * (1.0 - big) * 4.0 - 0.1 * k, z - 0.2), vec3(0.5, 0.85 * big, 0.45), 0.5 + k, 0.18), 8.0);
		for (int j = 0; j < 2; j++) { float s = j == 0 ? 1.0 : -1.0;
			put(r, rock(u, vec3(1.18 * s * big, 3.05, z), vec3(0.42, 0.72, 0.7), 0.1 * s, 0.42 * s), 8.0);
			put(r, block(u, vec3(1.36 * s * big, 2.2, z - 0.55), vec3(0.12, 0.07, 0.2), 0.03), 6.0); }
	}
	put(r, limb(u, vec3(0.0, 2.4, -2.6), vec3(0.25 * sin(t), 1.1, -3.4), 0.42, 0.14), 0.0);
	put(r, rock(u, vec3(0.25 * sin(t), 1.0, -3.45), vec3(0.32, 0.36, 0.32), 0.4, 0.3), 8.0);
	// หัวต่ำ: โล่กระดูกหินไว้ไถทราย + งาสั้น
	vec3 h = p - vec3(0.0, 2.0 + br + walk * sin(t) * 0.08, 2.7);
	put(r, limb(h, vec3(0.0, 0.4, -0.8), vec3(0.0, 0.0, 0.5), 0.85, 0.62), 0.0);
	put(r, block(h, vec3(0.0, -0.5, 0.75), vec3(0.5, 0.3, 0.5), 0.2), 1.0);
	vec3 f = h - vec3(0.0, 0.42, 0.85); f.yz = rot(f.yz, 0.45);
	put(r, rock(f, vec3(0.0), vec3(1.05 - 0.18 * f.y, 0.95, 0.24), 0.0, 0.0), 8.0);
	for (int i = 0; i < 3; i++) put(r, rock(f, vec3(0.0, 0.5 - 0.5 * float(i), 0.2), vec3(0.62 - 0.1 * float(i), 0.17, 0.2), 0.0, 0.0), 8.0);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		put(r, ball(h, vec3(0.62 * s, -0.12, 0.98), vec3(0.15, 0.1, 0.14)), 6.0);
		put(r, limb(f, vec3(0.75 * s, 0.6, 0.0), vec3(1.2 * s, 1.35, -0.25), 0.26, 0.04), 5.0);
		put(r, smin(limb(h, vec3(0.48 * s, -0.5, 0.95), vec3(0.8 * s, -0.75, 1.5), 0.2, 0.15), limb(h, vec3(0.8 * s, -0.75, 1.5), vec3(0.75 * s, -0.3, 1.95), 0.15, 0.03), 0.1), 5.0);
	}
	// หญ้าแห้งเกาะกระดอง
	for (int i = 0; i < 5; i++) { float a = float(i) * 1.3; vec3 c = vec3(-0.75 + 0.12 * sin(a), 3.95, 0.8 + 0.1 * cos(a)); put(r, limb(u, c, c + vec3(0.28 * sin(a), 0.7, 0.2 * cos(a)), 0.07, 0.02), 9.0); }
	return r;
}
""",
}
