class_name SpaceWorld
extends Node3D
## ฉากรอบกระดานแผนที่ 2 "ห้วงอวกาศ": ท้องฟ้าเนบิวลา ลำแสงถนน ดวงดาวโคโลนี (เท็กซ์เจอร์พิกเซล)
## สถานีจุดเริ่มที่กระสวยเพิ่งออกมา ป้อมบอสใหญ่ และดงอุกกาบาต — ลุค HD-2D แบบเดียวกับแผนที่ 1
##   var world := SpaceWorld.new(); add_child(world); world.build(board)
##   SpaceWorld.make_merchant_ship(color)   # โมเดลยานพ่อค้าเร่ร่อน (ใช้ใน space_game.gd)

const ROAD_COLOR := Color(0.35, 0.75, 1.0)


func build(board: SpaceBoard) -> void:
	_build_environment()
	for road in board.roads:
		_build_road(board, road)
	for id in board.colonies:
		_build_colony(board.world_pos(id), board.colonies[id])
	_build_dock(board.world_pos(board.start_tile))
	_build_citadel(board.world_pos(board.citadel_tile))
	_build_asteroids(board)
	_build_star()


# ================================================================ ท้องฟ้า / แสง
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sky_mat.shader = sh
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.48, 0.7)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.ssil_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.003
	env.volumetric_fog_albedo = Color(0.8, 0.75, 1.0)
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_ambient_inject = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.4
	sun.light_angular_distance = 1.0
	sun.light_volumetric_fog_energy = 0.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0
	sun.rotation_degrees = Vector3(-50, -35, 0)
	add_child(sun)

	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_fx := Shader.new()
	sh_fx.code = SceneLighting.POST_FX_SHADER
	var fx_mat := ShaderMaterial.new()
	fx_mat.shader = sh_fx
	rect.material = fx_mat
	layer.add_child(rect)


## ดาวฤกษ์ไกล ๆ มุมขวาบน (แหล่งแสงของฉาก)
func _build_star() -> void:
	var core := _sphere(9.0, Vector3(90, -40, -150), MeshFactory.glow_mat(Color(1.0, 0.85, 0.55), 6.0))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)


# ================================================================ ถนน = ลำแสงเชื่อมช่อง
func _build_road(board: SpaceBoard, road: Array) -> void:
	var mat := MeshFactory.glow_mat(ROAD_COLOR, 1.2)
	for i in range(1, road.size()):
		var a := board.world_pos(road[i - 1]) - Vector3(0, 0.12, 0)
		var b := board.world_pos(road[i]) - Vector3(0, 0.12, 0)
		var dir := b - a
		var beam := MeshFactory.box(Vector3(dir.length(), 0.05, 0.2), (a + b) / 2.0, mat)
		beam.rotation.y = -atan2(dir.z, dir.x)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)


# ================================================================ ดวงดาว / โคโลนี
func _build_colony(p: Vector3, info: Dictionary) -> void:
	var color: Color = info.color
	var out: Vector2 = info.out
	var dir := Vector3(out.x, 0, out.y)
	var radius := 2.4
	var center := Vector3(p.x, -1.6, p.z) + dir * 4.2
	var planet := _sphere(radius, center, _planet_mat(info.kind))
	add_child(planet)
	var spin := planet.create_tween().set_loops()
	spin.tween_property(planet, "rotation:y", TAU, 60.0).from(0.0)
	match info.kind:
		"rock": # แถบอุกกาบาตรอบดาว
			var ring := _torus(radius * 1.35, radius * 1.6, center, StationTextures.mat("hull", Color(0.6, 0.5, 0.45)))
			ring.scale = Vector3(1, 0.06, 1)
			ring.rotation_degrees = Vector3(12, 0, -8)
			add_child(ring)
		"ice":
			var halo := _torus(radius * 1.3, radius * 1.38, center, MeshFactory.glow_mat(color, 1.2))
			halo.rotation_degrees = Vector3(-20, 0, 15)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(halo)

	# โดมโคโลนีบนผิวดาว ฝั่งที่หันเข้าหาช่อง
	var dome_pos := center - dir * radius * 0.55 + Vector3(0, radius * 0.75, 0)
	var dome := _sphere(0.7, dome_pos, _glass_mat(color))
	dome.scale = Vector3(1, 0.65, 1)
	add_child(dome)
	add_child(MeshFactory.cylinder(0.85, 0.15, dome_pos - Vector3(0, 0.05, 0), StationTextures.mat("hull", Color(0.8, 0.82, 0.9))))
	var beacon := _sphere(0.12, dome_pos + Vector3(0, 0.75, 0), MeshFactory.glow_mat(Color(1.0, 0.3, 0.25), 3.0))
	add_child(beacon)

	var light := OmniLight3D.new()
	light.light_color = color.lightened(0.3)
	light.light_energy = 1.8
	light.omni_range = 7.0
	light.position = p + Vector3(0, 2.5, 0) + dir * 1.5
	add_child(light)

	var label := Label3D.new()
	label.text = "%s\nBoss: %s   Tax %dG" % [info.name, info.boss, info.tax]
	label.font_size = 56
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color.lightened(0.5)
	label.outline_size = 14
	label.position = center + Vector3(0, radius + 1.4, 0)
	add_child(label)


func _planet_mat(kind: String) -> StandardMaterial3D:
	var texs := _planet_textures(kind)
	var m := StandardMaterial3D.new()
	m.albedo_texture = texs[0]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	m.metallic_specular = 0.2
	if texs[1] != null:
		m.emission_enabled = true
		m.emission_texture = texs[1]
		m.emission = Color.WHITE
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = 2.5
	return m


## เท็กซ์เจอร์พิกเซลของดาว 64x32 (equirectangular ต่อกันไร้รอยตามแนวนอน) คืน [สี, เรืองแสง หรือ null]
static func _planet_textures(kind: String) -> Array:
	const W := 64
	const H := 32
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var glow: Image = null
	if kind == "lava":
		glow = Image.create(W, H, false, Image.FORMAT_RGBA8)
		glow.fill(Color.BLACK)
	var seed_off := kind.hash() % 97
	for y in H:
		for x in W:
			var n := _fbm(x, y, W, seed_off)
			var lat := absf(y - H / 2.0) / (H / 2.0)
			var c: Color
			match kind:
				"farm":
					c = Color(0.12, 0.3, 0.65) if n < 0.5 else (Color(0.3, 0.62, 0.25) if n < 0.68 else Color(0.55, 0.5, 0.3))
					if lat > 0.82:
						c = Color(0.92, 0.95, 1.0)
				"ice":
					c = Color(0.82, 0.9, 1.0) if n < 0.6 else Color(0.55, 0.72, 0.92)
					if absf(n - 0.6) < 0.02:
						c = Color(0.3, 0.45, 0.7)
				"rock":
					c = Color(0.5, 0.4, 0.34).lerp(Color(0.7, 0.58, 0.46), n)
					if n < 0.35:
						c = Color(0.3, 0.24, 0.22)
				"jungle":
					c = Color(0.1, 0.35, 0.18) if n < 0.55 else Color(0.25, 0.6, 0.25)
					if n > 0.74:
						c = Color(0.9, 0.95, 0.92) # เมฆ
				"lava":
					c = Color(0.2, 0.08, 0.07) if n < 0.6 else Color(0.35, 0.14, 0.1)
					if absf(n - 0.6) < 0.035 or n > 0.8:
						c = Color(1.0, 0.55, 0.15)
						glow.set_pixel(x, y, c)
				_:
					c = Color(0.5, 0.5, 0.5)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var result: Array = [ImageTexture.create_from_image(img), null]
	if glow != null:
		glow.generate_mipmaps()
		result[1] = ImageTexture.create_from_image(glow)
	return result


## noise ค่า 0-1 แบบหลายชั้น วนต่อกันตามแกน x (ความกว้าง w)
static func _fbm(x: int, y: int, w: int, seed_off: int) -> float:
	var total := 0.0
	var amp := 0.5
	var cell := 16
	for octave in 3:
		total += _value_noise(float(x) / cell, float(y) / cell, w / cell, seed_off + octave * 31) * amp
		amp *= 0.5
		cell /= 2
	return total / 0.875


static func _value_noise(fx: float, fy: float, wrap: int, seed_off: int) -> float:
	var x0 := int(floor(fx))
	var y0 := int(floor(fy))
	var tx := fx - x0
	var ty := fy - y0
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := _hash(posmod(x0, wrap), y0, seed_off)
	var b := _hash(posmod(x0 + 1, wrap), y0, seed_off)
	var c := _hash(posmod(x0, wrap), y0 + 1, seed_off)
	var d := _hash(posmod(x0 + 1, wrap), y0 + 1, seed_off)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _hash(x: int, y: int, s: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453, 1.0)


# ================================================================ สถานีจุดเริ่ม (กระสวยเพิ่งปล่อยตัวออกมา)
func _build_dock(p: Vector3) -> void:
	var c := Vector3(p.x, -0.4, p.z + 4.0)
	add_child(MeshFactory.cylinder(3.2, 0.5, c, StationTextures.mat("hull", Color(0.55, 0.58, 0.68))))
	add_child(_torus(3.1, 3.5, c + Vector3(0, 0.2, 0), MeshFactory.glow_mat(Color(0.4, 0.7, 1.0), 1.6)))
	var count := 28
	var win_mat := MeshFactory.glow_mat(Color(0.7, 0.9, 1.0), 2.2)
	for i in count:
		var a := TAU * i / count
		var win := MeshFactory.box(Vector3(0.2, 0.14, 0.2), c + Vector3(cos(a), 0, sin(a)) * 3.25 + Vector3(0, 0.3, 0), win_mat)
		win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(win)
	# สะพานจากสถานีมาที่ช่องเริ่ม
	add_child(MeshFactory.box(Vector3(1.0, 0.2, 2.2), Vector3(p.x, -0.1, p.z + 1.3), StationTextures.mat("grate", Color(0.8, 0.82, 0.9))))
	# กระสวยลำเดิมจอดเทียบท่าอยู่ข้างสถานี (นอนตะแคง หัวชี้ไปทางอวกาศ)
	var shuttle := Node3D.new()
	shuttle.position = c + Vector3(-4.6, 0.8, 0.5)
	shuttle.rotation_degrees = Vector3(-90, 0, 0)
	add_child(shuttle)
	var white := StationTextures.mat("hull", Color(1.25, 1.25, 1.3), 0.2, 0.45)
	var red := _metal(Color(0.85, 0.2, 0.18))
	shuttle.add_child(MeshFactory.cylinder(0.6, 2.4, Vector3.ZERO, white))
	var nose := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.6
	cone.height = 1.1
	nose.mesh = cone
	nose.material_override = red
	nose.position = Vector3(0, 1.75, 0)
	shuttle.add_child(nose)
	var flame := MeshFactory.cylinder(0.4, 0.2, Vector3(0, -1.3, 0), MeshFactory.glow_mat(Color(0.4, 0.8, 1.0), 3.0))
	shuttle.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.8, 1.0)
	light.light_energy = 1.6
	light.omni_range = 8.0
	light.position = c + Vector3(0, 2.5, -1.0)
	add_child(light)
	_label("ORBITAL DOCK", c + Vector3(0, 2.2, 0), Color(0.6, 0.85, 1.0), 64)


# ================================================================ ป้อมบอสใหญ่
func _build_citadel(p: Vector3) -> void:
	var c := Vector3(p.x, -0.5, p.z - 4.5)
	var dark := StationTextures.mat("hull", Color(0.32, 0.25, 0.42), 0.5, 0.4)
	var purple := Color(0.8, 0.3, 1.0)
	var base := MeshFactory.cylinder(3.6, 1.0, c, dark)
	(base.mesh as CylinderMesh).radial_segments = 6
	add_child(base)
	var keep := MeshFactory.cylinder(1.6, 4.5, c + Vector3(0, 2.7, 0), dark)
	(keep.mesh as CylinderMesh).radial_segments = 6
	(keep.mesh as CylinderMesh).top_radius = 1.0
	add_child(keep)
	for k in 6:
		var a := TAU * k / 6.0
		var at := c + Vector3(cos(a), 0, sin(a)) * 3.0
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.45
		cone.height = 3.2 + (k % 2) * 1.2
		cone.radial_segments = 6
		spire.mesh = cone
		spire.material_override = dark
		spire.position = at + Vector3(0, cone.height / 2.0 + 0.5, 0)
		add_child(spire)
		add_child(_sphere(0.14, at + Vector3(0, cone.height * 0.55 + 0.5, 0), MeshFactory.glow_mat(purple, 3.5)))
	var eye := _sphere(0.6, c + Vector3(0, 5.5, 0), MeshFactory.glow_mat(Color(1.0, 0.25, 0.6), 4.0))
	add_child(eye)
	var ring := _torus(2.2, 2.4, c + Vector3(0, 5.5, 0), MeshFactory.glow_mat(purple, 2.0))
	ring.rotation_degrees = Vector3(70, 0, 0)
	add_child(ring)
	var spin := ring.create_tween().set_loops()
	spin.tween_property(ring, "rotation:y", TAU, 8.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = purple
	light.light_energy = 3.0
	light.omni_range = 12.0
	light.position = c + Vector3(0, 4.0, 3.0)
	add_child(light)
	_label("VOID CITADEL\nFinal boss: %s\n(need %d colonies)" % [SpaceBoard.FINAL_BOSS, SpaceBoard.REQUIRED_COLONIES], c + Vector3(0, 7.6, 0), Color(0.9, 0.6, 1.0), 60)


# ================================================================ อุกกาบาต
func _build_asteroids(board: SpaceBoard) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var rock := StationTextures.mat("hull", Color(0.5, 0.45, 0.42), 0.1, 0.9)
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(-42, 42), rng.randf_range(-40, 40))
		var size := rng.randf_range(0.3, 1.3)
		if _near_board(board, p, 2.0 + size * 1.5):
			continue
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = size
		s.height = size * 2.0
		s.radial_segments = 6 # เหลี่ยม ๆ แบบโลว์โพลี
		s.rings = 3
		m.mesh = s
		m.material_override = rock
		m.position = SpaceBoard.to_world(p, rng.randf_range(-3.0, 0.5))
		m.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)
		m.scale = Vector3(1.0, rng.randf_range(0.6, 0.9), rng.randf_range(0.8, 1.1))
		add_child(m)
		var drift := m.create_tween().set_loops()
		drift.tween_property(m, "rotation:y", m.rotation.y + TAU, rng.randf_range(20.0, 50.0)).from(m.rotation.y)
		placed += 1


func _near_board(board: SpaceBoard, p: Vector2, margin: float) -> bool:
	for q in board.positions:
		if q.distance_squared_to(p) < margin * margin:
			return true
	for id in board.colonies:
		var out: Vector2 = board.colonies[id].out
		if (board.positions[id] + out * 3.8).distance_to(p) < 3.5 + margin:
			return true
	if p.distance_to(board.positions[board.start_tile] + Vector2(0, 3.6)) < 5.0 + margin:
		return true
	if p.distance_to(board.positions[board.citadel_tile] - Vector2(0, 4.0)) < 5.0 + margin:
		return true
	return false


# ================================================================ ยานพ่อค้าเร่ร่อน
## ยานขนสินค้าลำเล็ก ลอยเหนือช่อง มีไฟป้ายร้านสีประจำร้าน (โมเดลหันหัวไป +x)
static func make_merchant_ship(color: Color, title: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var hull := StationTextures.mat("hull", Color(0.95, 0.9, 0.8), 0.3, 0.5)
	var trim := _metal(color.darkened(0.25), 0.3, 0.5)
	var main := MeshFactory.box(Vector3(1.3, 0.42, 0.62), Vector3.ZERO, hull)
	body.add_child(main)
	var cargo := MeshFactory.box(Vector3(0.7, 0.32, 0.8), Vector3(-0.25, 0.3, 0), trim)
	body.add_child(cargo)
	var cockpit := _sphere(0.24, Vector3(0.62, 0.08, 0), MeshFactory.glow_mat(Color(0.5, 0.9, 1.0), 2.0))
	cockpit.scale = Vector3(1.0, 0.7, 1.0)
	body.add_child(cockpit)
	for side in [-1, 1]:
		var wing := MeshFactory.box(Vector3(0.55, 0.06, 0.5), Vector3(-0.2, -0.05, side * 0.55), trim)
		body.add_child(wing)
		var engine := MeshFactory.cylinder(0.12, 0.25, Vector3(-0.72, 0.0, side * 0.2), MeshFactory.glow_mat(Color(0.4, 0.8, 1.0), 3.5))
		engine.rotation_degrees = Vector3(0, 0, 90)
		engine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(engine)
	var shop_sign := MeshFactory.box(Vector3(0.6, 0.18, 0.04), Vector3(-0.25, 0.3, 0.42), MeshFactory.glow_mat(color, 2.5))
	shop_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shop_sign)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 3.0
	light.position = Vector3(0, -0.6, 0)
	root.add_child(light)
	var label := Label3D.new()
	label.text = title
	label.font_size = 44
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color.lightened(0.4)
	label.outline_size = 12
	label.position = Vector3(0, 0.85, 0)
	root.add_child(label)
	var bob := body.create_tween().set_loops()
	bob.tween_property(body, "position:y", 0.15, 1.1).set_trans(Tween.TRANS_SINE)
	bob.tween_property(body, "position:y", -0.05, 1.1).set_trans(Tween.TRANS_SINE)
	return root


# ================================================================ ตัวช่วย
func _label(text: String, pos: Vector3, color: Color, font_size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.009
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 14
	label.position = pos
	add_child(label)


static func _glass_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, 0.45)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.2
	m.roughness = 0.1
	return m


static func _metal(color: Color, metallic := 0.35, rough := 0.45) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


static func _torus(inner: float, outer: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	mi.mesh = t
	mi.material_override = material
	mi.position = pos
	return mi


static func _sphere(radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.material_override = material
	mi.position = pos
	return mi


const SKY_SHADER := """
shader_type sky;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = vec3(0.006, 0.005, 0.02);
	// เนบิวลาสองสี ม่วง-ชมพู กับ ฟ้า-เขียว
	float n1 = 0.5 + 0.5 * sin(d.x * 2.6 + sin(d.y * 3.5 + d.z) * 1.8) * sin(d.z * 2.2 + d.y * 1.7);
	float n2 = 0.5 + 0.5 * sin(d.z * 3.1 - sin(d.x * 2.7) * 1.4) * sin(d.y * 2.9 + d.x * 1.3);
	col += vec3(0.12, 0.03, 0.14) * pow(n1, 3.0);
	col += vec3(0.0, 0.06, 0.09) * pow(n2, 4.0);
	vec3 g = d * 220.0;
	float h = hash(floor(g));
	if (h > 0.984) {
		float s = smoothstep(0.3, 0.0, length(fract(g) - 0.5));
		col += vec3(s) * (h - 0.984) / 0.016 * 2.0;
	}
	COLOR = col;
}
"""
