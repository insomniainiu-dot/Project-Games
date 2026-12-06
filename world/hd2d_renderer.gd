class_name HD2DRenderer
extends Node3D
## แสดงฉาก 2D (View2DScene) เป็น 2D-HD: พื้นและช่องเป็น 3D, ของตกแต่ง/ตัวละครเป็นสไปรต์พิกเซลตั้งในฉาก
## พร้อมแสงเงาจริง หมอก แสงฟุ้ง และ tilt-shift
## ใช้ผังและภาพชุดเดียวกับโหมด 2D: ฉาก 2D ยังทำงานอยู่แต่ถูกซ่อน แล้วไฟล์นี้อ่านตำแหน่ง/เฟรมไปวาดใน 3D ทุกเฟรม
##   var hd := HD2DRenderer.new(); add_child(hd); hd.attach(view, "forest")   # หลัง view.build()
## ข้อตกลงกับ View2DScene: meta "flat" = วางราบกับพื้น, meta "lift" = จุดนั้นลอยสูงจากพื้นกี่พิกเซล

## ภาพที่เลือกได้ใน main.tscn / station_map.tscn / space_map.tscn
enum Look { HD_2D, FLAT_2D, DIORAMA_3D }

const PX := 1.0 / 48.0      # 1 พิกเซลภาพ = กี่หน่วยโลก (ช่อง 48 px = 1 หน่วย)
const TILE_H := 0.14        # ความหนาของช่อง
const UPRIGHT := 1.18       # ยืดสไปรต์ตั้งชดเชยมุมก้มของกล้อง
const FOV := 28.0
const PITCH := 43.0         # มุมก้มกล้อง (องศา)
const PITCH_OVERVIEW := 66.0
const BODY := 20.0          # กล้อง 2D โฟกัสเหนือเท้ากี่พิกเซล
const DOF_BAND := 0.16      # ช่วงชัด (สัดส่วนระยะกล้อง)
const DOF_BLUR := 0.12
## บรรยากาศของแต่ละฉาก
const MOODS := {
	"evening": {
		sun = Color(1.0, 0.84, 0.64), sun_energy = 1.1, ambient = Color(0.62, 0.68, 0.9), ambient_energy = 0.62,
		fog = Color(0.75, 0.68, 0.6), fog_density = 0.01, mote = Color(1.0, 0.88, 0.6), vignette = 0.4, light = 0.8,
	},
	"forest": {
		sun = Color(0.95, 0.85, 0.72), sun_energy = 0.95, ambient = Color(0.45, 0.6, 0.78), ambient_energy = 0.68,
		fog = Color(0.5, 0.66, 0.66), fog_density = 0.018, mote = Color(0.55, 1.0, 0.8), vignette = 0.6, light = 1.5,
	},
}

var _view: View2DScene
var _mood: Dictionary
var _camera: Camera3D
var _dof: CameraAttributesPractical
var _env: Environment
var _hero_light: OmniLight3D
var _motes: CPUParticles3D
var _tile_quads: Dictionary = {}     # texture -> Material
var _actors: Dictionary = {}         # Node2D ต้นทาง -> {root, parts: [[Node ต้นทาง, Node3D]]}
var _flats: Array = []               # [[Sprite2D ต้นทาง, Sprite3D]] กรอบไฮไลต์ / วงเจ้าของ
var _lights: Array = []              # [[Sprite2D ต้นทาง, OmniLight3D, energy]]


func attach(view: View2DScene, mood: String) -> void:
	_view = view
	_mood = MOODS[mood]
	view.visible = false
	view.screen_to_world = _screen_to_world
	_build_environment()
	_build_ground()
	for s in view.tiles.get_children():
		_add_tile_node(s)
	view.tiles.child_entered_tree.connect(_add_tile_node)
	_build_props()
	view.objects.child_entered_tree.connect(_add_actor)
	for n in view.fx.get_children():
		_add_fx(n)
	view.fx.child_entered_tree.connect(_add_fx)


## จุดบนฉาก 2D (พิกเซล) -> โลก 3D
static func to_3d(p: Vector2, height := 0.0) -> Vector3:
	return Vector3(p.x * PX, height, p.y * PX)


func _screen_to_world(screen: Vector2) -> Vector2:
	var hit: Variant = Plane(Vector3.UP, TILE_H).intersects_ray(_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
	return Vector2.INF if hit == null else Vector2(hit.x, hit.z) / PX


func _process(_delta: float) -> void:
	if _view == null:
		return
	_update_camera()
	for pair in _flats:
		pair[1].visible = pair[0].visible
		pair[1].modulate = pair[0].modulate
	for l in _lights:
		l[1].light_energy = l[2] * l[0].self_modulate.a # ไฟวูบวาบตามฉาก 2D
	for src: Node2D in _actors:
		_sync_actor(src)


# ================================================================ กล้อง / แสง
func _update_camera() -> void:
	var zoom := maxf(0.02, _view.camera.zoom.x)
	var dist := get_viewport().get_visible_rect().size.y * PX / zoom / (2.0 * tan(deg_to_rad(FOV / 2.0)))
	var far_view := clampf((0.9 - zoom) / 0.3, 0.0, 1.0) # มุมมองทั้งแผนที่: ก้มมากขึ้น ปิดหมอก/เบลอ
	var pitch := deg_to_rad(lerpf(PITCH, PITCH_OVERVIEW, far_view))
	var focus := to_3d(_view.focus() + Vector2(0, BODY), 0.5)
	_camera.position = focus + Vector3(0, sin(pitch), cos(pitch)) * dist
	_camera.rotation = Vector3(-pitch, 0, 0)
	_env.volumetric_fog_enabled = far_view < 0.5
	var band := dist * DOF_BAND
	_dof.dof_blur_far_distance = dist + band
	_dof.dof_blur_far_transition = band * 2.5
	_dof.dof_blur_near_distance = maxf(0.1, dist - band)
	_dof.dof_blur_near_transition = band * 1.5
	_dof.dof_blur_amount = DOF_BLUR * (1.0 - far_view)
	_dof.dof_blur_far_enabled = far_view < 1.0
	_dof.dof_blur_near_enabled = far_view < 1.0
	_hero_light.position = focus + Vector3(0, 0.7, 1.0)
	_motes.position = focus


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.05, 0.08, 0.09)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = _mood.ambient
	_env.ambient_light_energy = _mood.ambient_energy
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_white = 2.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.02
	_env.glow_hdr_threshold = 1.05
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.ssao_enabled = true
	_env.ssao_intensity = 1.6
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = _mood.fog_density
	_env.volumetric_fog_albedo = _mood.fog
	_env.volumetric_fog_anisotropy = 0.5
	_env.volumetric_fog_length = 48.0
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.1
	_env.adjustment_contrast = 1.05
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	var sun := DirectionalLight3D.new() # ส่องจากซ้ายหน้า เงาทอดไปขวาหลัง
	sun.light_color = _mood.sun
	sun.light_energy = _mood.sun_energy
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 45.0
	sun.rotation_degrees = Vector3(-46, -38, 0)
	add_child(sun)

	_hero_light = OmniLight3D.new() # แสงอุ่นอ่อน ๆ ที่จุดโฟกัส ตัวละครไม่จมเงา
	_hero_light.light_color = Color(1.0, 0.86, 0.68)
	_hero_light.light_energy = 0.22
	_hero_light.omni_range = 2.6
	add_child(_hero_light)

	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.far = 500.0
	_dof = CameraAttributesPractical.new()
	_camera.attributes = _dof
	add_child(_camera)
	_camera.current = true

	var layer := CanvasLayer.new() # ขอบภาพมืด + โทนอุ่น/เย็น อยู่ใต้ UI
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SceneLighting.POST_FX_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("vignette", _mood.vignette)
	mat.set_shader_parameter("grain", 0.01)
	rect.material = mat
	layer.add_child(rect)

	_motes = CPUParticles3D.new() # ละอองแสง/หิ่งห้อยรอบจุดที่กล้องมอง
	_motes.amount = 70
	_motes.lifetime = 7.0
	_motes.preprocess = 7.0
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(9, 1.2, 7)
	_motes.spread = 180.0
	_motes.gravity = Vector3(0, 0.03, 0)
	_motes.initial_velocity_min = 0.03
	_motes.initial_velocity_max = 0.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(_mood.mote, 0.0))
	ramp.set_color(1, Color(_mood.mote, 0.0))
	ramp.add_point(0.3, _mood.mote)
	ramp.add_point(0.7, _mood.mote)
	_motes.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0 * PX
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.0, 2.0, 2.0)
	quad.material = m
	_motes.mesh = quad
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


# ================================================================ พื้น
const GROUND_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grass : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt : source_color, filter_nearest;
uniform vec4 tint : source_color;
uniform vec2 dirt_origin;   // พิกเซล
uniform vec2 dirt_size;     // พิกเซล
varying vec2 px;

float hash(vec2 p) { return fract(sin(dot(mod(p, 977.0), vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { px = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 48.0; }
void fragment() {
	vec3 c = texture(grass, px / 32.0).rgb * tint.rgb;
	c *= mix(0.72, 1.18, floor(noise(floor(px / 4.0) / 22.0) * 5.0) / 4.0); // หย่อมหญ้าเข้ม/อ่อน
	vec2 uv = (px - dirt_origin) / dirt_size;
	if (all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)))) {
		vec4 d = textureLod(dirt, uv, 0.0);
		if (d.a > 0.5) { c = d.rgb * (0.88 + 0.2 * hash(floor(px / 2.0))); }
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""


func _build_ground() -> void:
	var grass: Sprite2D = _view.ground.get_child(0)
	var area := Rect2(grass.position, grass.region_rect.size).grow(1500.0)
	# ทางดิน: 1 เม็ดดินของฉาก 2D = 1 พิกเซลในภาพนี้
	var dirt := _view.dirt
	var used := dirt.get_used_rect()
	var img := Image.create(used.size.x, used.size.y, false, Image.FORMAT_RGBA8)
	var atlas := View2DArt.dirt_atlas().get_image()
	for cell in dirt.get_used_cells():
		img.set_pixelv(cell - used.position, atlas.get_pixel(dirt.get_cell_atlas_coords(cell).x * View2DScene.DIRT, 0))
	var sh := Shader.new()
	sh.code = GROUND_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("grass", grass.texture)
	mat.set_shader_parameter("dirt", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("tint", grass.modulate)
	mat.set_shader_parameter("dirt_origin", Vector2(used.position * View2DScene.DIRT))
	mat.set_shader_parameter("dirt_size", Vector2(used.size * View2DScene.DIRT))
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = area.size * PX
	mi.mesh = plane
	mi.material_override = mat
	mi.position = to_3d(area.get_center())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ================================================================ ช่อง
func _add_tile_node(s: Node) -> void:
	if s.has_meta("flat"): # กรอบไฮไลต์ / วงเจ้าของหมู่บ้าน
		var f := _flat_sprite(s)
		f.position = to_3d(s.position - Vector2(0, View2DArt.LIP / 2.0), TILE_H + 0.012)
		add_child(f)
		_flats.append([s, f])
		return
	var width: float = s.texture.get_width() * PX
	var at := to_3d(s.position - Vector2(0, View2DArt.LIP / 2.0))
	add_child(MeshFactory.box(Vector3(width, TILE_H, width), at + Vector3(0, TILE_H / 2.0, 0), _stone()))
	var top := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, width)
	top.mesh = plane
	if not _tile_quads.has(s.texture):
		var m := StandardMaterial3D.new()
		m.albedo_texture = s.texture
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_scale = Vector3(1.0, 1.0 - float(View2DArt.LIP) / s.texture.get_height(), 1.0) # เฉพาะหน้าบน ขอบหน้าเป็นกล่องจริง
		m.roughness = 1.0
		m.emission_enabled = true # สีช่องอ่านออกแม้อยู่ในเงา
		m.emission_texture = s.texture
		m.emission_energy_multiplier = 0.14
		_tile_quads[s.texture] = m
	top.material_override = _tile_quads[s.texture]
	top.position = at + Vector3(0, TILE_H + 0.004, 0)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(top)


func _stone() -> Material:
	if not _tile_quads.has("stone"):
		_tile_quads["stone"] = MeshFactory.mat("stone", Color(0.62, 0.6, 0.58))
	return _tile_quads["stone"]


func _flat_sprite(src: Sprite2D) -> Sprite3D:
	var f := Sprite3D.new()
	f.texture = src.texture
	f.pixel_size = PX
	f.axis = Vector3.AXIS_Y
	f.shaded = false
	f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	f.modulate = src.modulate
	f.scale = Vector3(src.scale.x, 1.0, src.scale.y)
	f.visible = src.visible
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f


# ================================================================ ของตกแต่ง (MultiMesh ต่อ 1 ภาพ)
func _build_props() -> void:
	var groups := {} # texture -> Array[Sprite2D]
	for n in _view.objects.get_children():
		if n.has_meta("prop"):
			groups.get_or_add(n.texture, []).append(n)
		else:
			_add_actor(n)
	for tex: Texture2D in groups:
		var size := tex.get_size() * PX
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3(0, size.y / 2.0, 0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		var emit := View2DArt.emission(tex)
		if emit != null:
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_texture = emit
			m.emission_energy_multiplier = 1.8
		quad.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = groups[tex].size()
		for i in mm.instance_count:
			var s: Sprite2D = groups[tex][i]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s.scale.x, s.scale.y * UPRIGHT, 1.0)), to_3d(s.position)))
			mm.set_instance_color(i, s.modulate)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


# ================================================================ ตัวละคร / มอนสเตอร์ / รถเข็น / ลูกศร
func _add_actor(src: Node) -> void:
	var root := Node3D.new()
	add_child(root)
	_actors[src] = {root = root, parts = [], count = -1}
	src.tree_exiting.connect(func():
		_actors.erase(src)
		root.queue_free())
	_sync_actor(src)


func _sync_actor(src: Node2D) -> void:
	var a: Dictionary = _actors[src]
	if a.count != src.get_child_count():
		_rebuild_actor(src, a)
	var lift: float = src.get_meta("lift", 0.0)
	a.root.position = to_3d(src.position + Vector2(0, lift), TILE_H + lift * PX)
	a.root.visible = src.visible
	a.root.scale = Vector3(src.scale.x, src.scale.y, 1.0)
	for part in a.parts:
		var s: Node = part[0]
		var d: Node3D = part[1]
		if s is Sprite2D and not s.has_meta("flat"):
			d.frame = s.frame
			d.modulate = s.modulate
			if s != src:
				d.position.y = -s.position.y * PX


func _rebuild_actor(src: Node2D, a: Dictionary) -> void:
	for part in a.parts:
		part[1].queue_free()
	a.parts = []
	a.count = src.get_child_count()
	for s: Node in [src] + src.get_children():
		var d: Node3D
		if s is Label:
			d = _label(s)
			d.position = Vector3(0, -(s.position.y + 6.0) * PX * UPRIGHT, 0)
		elif s is Sprite2D and s.has_meta("flat"):
			d = _flat_sprite(s)
			d.position = Vector3(0, 0.014 + 0.003 * a.parts.size() - float(src.get_meta("lift", 0.0)) * PX, 0)
		elif s is Sprite2D:
			d = _standing_sprite(s, src.has_meta("lift"))
		else:
			continue
		a.root.add_child(d)
		a.parts.append([s, d])


func _standing_sprite(src: Sprite2D, marker: bool) -> Sprite3D:
	var d := Sprite3D.new()
	d.texture = src.texture
	d.hframes = src.hframes
	d.vframes = src.vframes
	d.pixel_size = PX
	d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	d.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	d.shaded = not marker
	d.no_depth_test = marker # ลูกศรต้องเห็นเสมอ
	d.render_priority = 2 if marker else 0
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if marker else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	d.centered = src.centered
	var h := src.texture.get_height() / float(src.vframes)
	d.offset = Vector2(src.offset.x, -src.offset.y if src.centered else -(src.offset.y + h))
	d.scale = Vector3(src.scale.x, src.scale.y * UPRIGHT, 1.0)
	return d


# ================================================================ แสง / ป้ายชื่อ
func _add_fx(src: Node) -> void:
	if src is Label:
		var l := _label(src)
		l.position = to_3d(src.position + Vector2(100, 6), TILE_H)
		add_child(l)
	elif src.has_meta("glow"):
		var lift: float = src.get_meta("lift")
		var o := OmniLight3D.new()
		o.light_color = Color(src.modulate, 1.0)
		o.omni_range = src.scale.x * 64.0 * PX * 1.25
		o.omni_attenuation = 1.3
		o.distance_fade_enabled = true
		o.distance_fade_begin = 40.0
		o.position = to_3d(src.position + Vector2(0, lift + 10.0), lift * PX * UPRIGHT)
		add_child(o)
		_lights.append([src, o, src.modulate.a * 2.4 * _mood.light])
	else:
		_add_actor(src)


func _label(src: Label) -> Label3D:
	var l := Label3D.new()
	l.text = src.text
	l.font_size = 36
	l.outline_size = 12
	l.pixel_size = PX * 0.25
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = src.get_theme_color("font_color")
	l.render_priority = 2
	l.outline_render_priority = 1
	return l
