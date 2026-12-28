class_name StageTiles
extends Node3D
## ช่องเดินทั้งดาว: แท่นหินกลม ลายจาก art/stage/nodes (ภาพสี + ภาพเรืองแสง) ก้อนหินเชื่อมช่อง และลูกศรเหนือช่องที่ลงได้
##   show_kinds({เลขช่อง: "plain"/"fight"/"event"/"loot"})  ·  aim(ช่องที่ยืน, ช่องที่ผ่าน, ช่องที่หยุดได้)

const RADIUS := 0.8
const TOP := 0.09 # ผิวช่องสูงจากพื้น
const GLOW := {"plain": 0.25, "fight": 1.0, "event": 1.0, "loot": 1.0, "here": 1.8, "way": 1.9, "land": 2.0}
const WIDE := {"loot": 1.9}
const STONE := Color(0.6, 0.54, 0.5)

var _kit := StageKit.new()
var _land: PlanetLand
var _track: PlanetTrack
var _shown := {}
var _grid := {} # ช่องตาราง 1 หน่วย -> กลางช่องเดิน
var _kinds := {}
var _plates := {} # ช่อง -> MeshInstance3D
var _links := {} # Vector2i -> [ลำดับแรก, จำนวน]
var _stones: MultiMesh
var _glows: Array[Node3D] = []
var _arrow_tex: ImageTexture


func build(land: PlanetLand, track: PlanetTrack) -> void:
	_land = land
	_track = track
	_kit.land = land
	add_child(_kit)
	var kit := _kit
	for i in track.cells.size():
		var c := _at(i)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				_grid[Vector2i(c.floor()) + Vector2i(dx, dy)] = c
		var o := spot(i)
		kit.tube("cobble", [o + Vector3(0, -0.4, 0), o + Vector3(0, -0.04, 0), o], [RADIUS * 1.03, RADIUS, RADIUS * 0.96], 20, Color(0.8, 0.75, 0.82))
		kit.disc("cobble", o, RADIUS * 0.96, 20, Color(0.7, 0.66, 0.74))
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = DesertKit._shader(PLATE_SHADER)
		mi.material_override = m
		mi.position = o + Vector3(0, 0.015, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_plates[i] = mi
		_kinds[i] = "plain"
	var dots: Array = []
	for i in track.cells.size():
		for n: int in track.cells[i].links:
			if n > i:
				var from := dots.size()
				_dash(track.path(i, n), dots)
				_links[Vector2i(i, n)] = [from, dots.size() - from]
	_stones = MultiMesh.new()
	_stones.transform_format = MultiMesh.TRANSFORM_3D
	_stones.use_colors = true
	_stones.use_custom_data = true
	var b := BoxMesh.new()
	b.size = Vector3(0.15, 0.09, 0.15)
	_stones.mesh = b
	_stones.instance_count = dots.size()
	for i in dots.size():
		_stones.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.4 * i), dots[i]))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _stones
	var sm := ShaderMaterial.new()
	sm.shader = DesertKit._shader(STONE_SHADER)
	mm.material_override = sm
	add_child(mm)
	kit.finish()
	aim(-1, [], [])


## กลางผิวช่อง (หน่วยของด่าน)
func spot(i: int) -> Vector3:
	var p := _at(i)
	return Vector3(p.x, _land.floor_y(p.x, p.y) + TOP, p.y)


func _at(i: int) -> Vector2:
	return _track.cells[i].pos / PlanetBoard.SCALE


## จุดนี้อยู่บนผิวช่องไหม
func over(p: Vector2) -> bool:
	return _grid.has(Vector2i(p.floor())) and p.distance_squared_to(_grid[Vector2i(p.floor())]) < 0.6


func _dash(world: PackedVector2Array, out: Array) -> void:
	var line := PackedVector2Array()
	for p in world:
		line.append(p / PlanetBoard.SCALE)
	var total := SpaceLanes.length(line)
	var n := int((total - 1.8) / 0.34) + 1
	for i in n:
		var p := SpaceLanes.along(line, total * 0.5 + (i - (n - 1) * 0.5) * 0.34)
		if _land.on_stairs(p.x, p.y): # บันไดบอกทางเอง
			continue
		out.append(Vector3(p.x, _land.floor_y(p.x, p.y) + 0.03, p.y))


func show_kinds(kinds: Dictionary) -> void:
	for i: int in _plates:
		var k: String = kinds.get(i, "plain")
		if _kinds[i] != k:
			_kinds[i] = k
			_paint(i, k)


func _paint(i: int, kind: String) -> void:
	if _shown.get(i) == kind:
		return
	_shown[i] = kind
	var mi: MeshInstance3D = _plates[i]
	(mi.mesh as PlaneMesh).size = Vector2.ONE * float(WIDE.get(kind, 1.5))
	var m := mi.material_override as ShaderMaterial
	m.set_shader_parameter("tex", load("res://art/stage/nodes/%s.png" % kind))
	m.set_shader_parameter("glow_tex", load("res://art/stage/nodes/%s_glow.png" % kind))
	m.set_shader_parameter("glow", GLOW[kind])


## here = ช่องที่ยืน (-1 = ไม่ได้ทอย) · way = ช่องที่จะผ่าน · land = ช่องที่ลงได้
func aim(here: int, way: Array, land: Array) -> void:
	for g in _glows:
		g.queue_free()
	_glows.clear()
	var lit := {}
	for i: int in _plates:
		var k: String = _kinds[i]
		if here >= 0 and i in land:
			k = "land"
		elif i == here:
			k = "here"
		elif here >= 0 and i in way:
			k = "way"
		if k in ["land", "here", "way"]:
			lit[i] = true
		_paint(i, k)
		if k == "land":
			var o := spot(i)
			_glows.append(_kit.lamp(o + Vector3(0, 0.6, 0.2), Color(1.0, 0.68, 0.26), 1.7, 2.6))
			_glows.append(_arrow(o + Vector3(0, 1.0, 0)))
	for k: Vector2i in _links:
		var on: bool = lit.has(k.x) and lit.has(k.y)
		for i in range(_links[k][0], _links[k][0] + _links[k][1]):
			_stones.set_instance_color(i, Color(1.0, 0.74, 0.3) if on else STONE)
			_stones.set_instance_custom_data(i, Color(1.0 if on else 0.0, 0, 0))

func _arrow(at: Vector3) -> Node3D:
	if _arrow_tex == null:
		var img := Image.create(17, 11, false, Image.FORMAT_RGBA8)
		for y in 11:
			for x in 17:
				var w := 8 - y # ครึ่งกว้างของแถวนี้
				if absi(x - 8) <= w:
					img.set_pixel(x, y, Color("1a1016") if absi(x - 8) >= w - 1 or y < 2 else Color("ffd470"))
		_arrow_tex = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.texture = _arrow_tex
	s.pixel_size = 1.0 / 26.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.no_depth_test = true
	s.position = at
	add_child(s)
	return s


func _process(_delta: float) -> void:
	for g in _glows:
		if g is Sprite3D:
			g.offset.y = roundf(sin(Time.get_ticks_msec() * 0.005) * 2.0)


const PLATE_SHADER := """
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;
uniform sampler2D tex : source_color, filter_nearest;
uniform sampler2D glow_tex : filter_nearest;
uniform float glow = 1.0;
void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * (texture(glow_tex, UV).r * glow + max(glow - 1.1, 0.0) * 0.35);
	ROUGHNESS = 1.0;
}
"""

const STONE_SHADER := """
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;
varying flat float on;
void vertex() { on = INSTANCE_CUSTOM.x; }
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * on * 0.9;
	ROUGHNESS = 1.0;
}
"""
