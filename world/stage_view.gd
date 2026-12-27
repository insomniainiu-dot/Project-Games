class_name StageView
extends Node3D
## ภาพของกระดานหลัก: ช่องหินแกะ + ฉากของด่าน (DesertWorld / ShipWorld) + ผู้คุมเมือง + ลูกศรเลือกทาง
## ใช้:
##   view.build(board); var piece := view.make_piece()
##   view.remove_guard(cell) / view.show_choices(cells) / view.hide_choices()
##   view.reveal_tile(cell, type) / view.hide_tile(cell)
## โทนแสงของด่านเลือกที่ DesertWorld.mood_name / ShipWorld.mood_name ก่อนเรียก build

# ลำดับหน้าช่องใน art/desert/tiles.png และ art/ship/tiles.png (วาดด้วย scripts/tools/gen_board_tiles.gd)
const TILE_ART: Array[String] = ["castle", "town", "shop", "smithy", "battle", "item", "gold", "trap", "event", "derelict", "empty", "boss"]

var _world: DesertKit # DesertWorld หรือ ShipWorld
var _tiles: Dictionary = {}  # Vector2i -> MeshInstance3D
var _guards: Dictionary = {} # Vector2i -> MonsterSprite3D
var _markers: Array[Node3D] = []


func build(board: Board) -> void:
	var in_ship := board.stage == "ship"
	_build_tiles(board, (ShipWorld.FLIGHT_MOODS[ShipWorld.mood_name] if in_ship else DesertKit.MOODS[DesertWorld.mood_name]).sand_light)
	if in_ship:
		var ship := ShipWorld.new()
		add_child(ship)
		ship.build(board)
		_world = ship
	else:
		var desert := DesertWorld.new()
		add_child(desert)
		desert.build(board)
		_world = desert
	for cell: Vector2i in board.towns:
		var g := MonsterSprite3D.make(GameData.MONSTERS[GameData.TOWNS[board.towns[cell]].guard])
		g.position = Board.tile_pos(cell) + Vector3(0, 0, -0.15)
		add_child(g)
		_guards[cell] = g
		_set_face(cell, "boss")


func make_piece() -> Witch:
	var piece := Witch.new()
	add_child(piece)
	_world.follow(piece)
	return piece


func remove_guard(cell: Vector2i) -> void:
	if _guards.has(cell):
		_guards[cell].queue_free()
		_guards.erase(cell)
		_set_face(cell, "town")


## ช่องที่ซ่อนไว้เฉลยผล: หน้าช่องเปลี่ยน และป้ายสัญลักษณ์เด้งขึ้นเหนือหัว
func reveal_tile(cell: Vector2i, type: String) -> void:
	_set_face(cell, type)
	var badge := Sprite3D.new()
	badge.texture = load("res://art/desert/tiles.png")
	badge.region_enabled = true
	badge.region_rect = Rect2(TILE_ART.find(type) * 48 + 3, 3, 42, 42)
	badge.pixel_size = 0.0184
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	badge.no_depth_test = true
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.position = Board.tile_pos(cell) + Vector3(0, 1.5, 0)
	badge.scale = Vector3.ONE * 0.2
	add_child(badge)
	var tw := badge.create_tween()
	tw.tween_property(badge, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(badge, "position:y", badge.position.y + 0.45, 0.18)
	tw.tween_interval(0.75)
	tw.tween_property(badge, "modulate:a", 0.0, 0.2)
	tw.tween_callback(badge.queue_free)


func hide_tile(cell: Vector2i) -> void:
	_set_face(cell, "mystery")


## หน้าช่อง ("mystery" ใช้แผ่นเรียบเดียวกับ "empty" จึงดูไม่ออกว่าช่องไหนปลอดภัย)
func _set_face(cell: Vector2i, type: String) -> void:
	_tiles[cell].set_instance_shader_parameter("kind", float(TILE_ART.find("empty" if type == "mystery" else type)))


## ช่องที่เลือกได้เรืองแสงเต้นเป็นจังหวะ มีลูกศรลอยอยู่ข้างบน และกล้องถอยให้เห็นทาง
func show_choices(cells: Array[Vector2i]) -> void:
	for c in cells:
		_markers.append(_make_marker(c))
		_tiles[c].set_instance_shader_parameter("pulse", 1.0)
	_world.set_choosing(true)


func hide_choices() -> void:
	for m in _markers:
		m.queue_free()
	_markers.clear()
	for c in _tiles:
		_tiles[c].set_instance_shader_parameter("pulse", 0.0)
	_world.set_choosing(false)


## ช่อง = แผ่นหินแกะสลัก มีสัญลักษณ์และสีเคลือบบอกชนิดช่อง (ใช้วัสดุก้อนเดียวร่วมกันทุกช่อง)
func _build_tiles(board: Board, sand: Color) -> void:
	var in_ship := board.stage == "ship"
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = TILE_SHADER
	var art := "res://art/ship/" if in_ship else "res://art/desert/"
	m.set_shader_parameter("tiles", load(art + "tiles.png"))
	m.set_shader_parameter("tiles_n", load(art + "tiles_n.png"))
	m.set_shader_parameter("wall", load("res://art/ship/hull.png" if in_ship else "res://art/desert/citadel.png"))
	if in_ship: # ขอบช่องเป็นแผ่นโลหะ ผิวมันขึ้น ทรายเหลือแค่คราบบาง ๆ
		m.set_shader_parameter("side", Vector4(64, 130, 64, 16))
		m.set_shader_parameter("dust", 0.35)
	m.set_shader_parameter("sand", sand)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(Board.TILE_SIZE, Board.TILE_TOP + 0.3, Board.TILE_SIZE) # ฝังลงทราย 0.3
	for cell: Vector2i in board.tile_types:
		var tile := MeshInstance3D.new()
		tile.mesh = mesh
		tile.material_override = m
		tile.position = Board.tile_pos(cell) - Vector3(0, mesh.size.y * 0.5, 0)
		add_child(tile)
		_tiles[cell] = tile
		_set_face(cell, board.type_of(cell))


## ลูกศรทองลอยอยู่เหนือช่องที่เลือกได้
func _make_marker(cell: Vector2i) -> Node3D:
	var marker := Node3D.new()
	marker.position = Board.tile_pos(cell) + Vector3(0, 0.55, 0)
	add_child(marker)
	var cone := Sprite3D.new()
	cone.texture = _arrow_texture()
	cone.pixel_size = ClassSprite3D.PIXEL # เท่าพิกเซลของตัวละคร
	cone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cone.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cone.modulate = Color(1.35, 1.25, 1.1) # เกิน 1 = ฟุ้งผ่าน Glow
	cone.no_depth_test = true
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(cone)
	var t := cone.create_tween().set_loops() # ลอยเด้ง
	t.tween_property(cone, "position:y", 0.15, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(cone, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	return marker


## ลูกศรพิกเซลสีทอง (. ว่าง, # ขอบ, o ทอง, + สว่าง)
static func _arrow_texture() -> ImageTexture:
	var rows := [
		"....#####....",
		"....#++o#....",
		"....#+oo#....",
		"....#+oo#....",
		".####+oo####.",
		".#+++ooooo#..",
		"..#+ooooo#...",
		"...#+ooo#....",
		"....#+o#.....",
		".....##......",
	]
	var colors := {"#": Color(0.2, 0.1, 0.05), "o": Color(0.95, 0.66, 0.22), "+": Color(1.0, 0.92, 0.6)}
	var img := Image.create_empty(13, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 13:
			if colors.has(rows[y][x]):
				img.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(img)


const TILE_SHADER := """
shader_type spatial;
uniform sampler2D tiles : source_color, filter_nearest;
uniform sampler2D tiles_n : filter_nearest;
uniform sampler2D wall : source_color, filter_nearest;
uniform vec3 sand : source_color;
uniform vec4 side = vec4(16.0, 106.0, 54.0, 16.0); // ลายขอบช่องในภาพ wall
uniform float dust = 0.8;
instance uniform float kind = 10.0;
instance uniform float pulse = 0.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
varying flat vec2 tile_id;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
""" + DesertKit.BRUSH + """
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tile_id = floor(MODEL_MATRIX[3].xz * 3.0); }
void fragment() {
	vec3 a = abs(ln);
	vec2 g = floor(wp.xz * 48.0) / 48.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (a.y > 0.6) {
		ivec2 p = ivec2(clamp(floor((lp.xz + 0.5) * 48.0), vec2(0.0), vec2(47.0))) + ivec2(int(kind + 0.5) * 48, 0);
		vec3 c = texelFetch(tiles, p, 0).rgb;
		cel = vec2(p);
		LIGHT_VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4((floor(lp.x * 48.0) + 0.5) / 48.0, lp.y, (floor(lp.z * 48.0) + 0.5) / 48.0, 1.0)).xyz;
		vec3 n = texelFetch(tiles_n, p, 0).rgb;
		float glow = n.b;
		float tone = 0.86 + 0.26 * hash(tile_id + 3.0); // แต่ละแผ่นเก่าไม่เท่ากัน
		c *= mix(tone, 1.0, step(0.05, glow));
		// ทรายปลิวมาเกาะตามขอบ
		float edge = max(abs(lp.x), abs(lp.z)) * 2.0;
		float drift = smoothstep(0.5, 0.72, vnoise(g * 3.1) * 0.62 + edge * 0.36) * step(glow, 0.05);
		c = mix(c, sand * (0.88 + 0.12 * hash(g)), drift * dust);
		vec2 s = (n.rg * 2.0 - 1.0) * (1.0 - drift * 0.7) * 0.3;
		NORMAL = normalize((VIEW_MATRIX * vec4(s.x, 1.0, s.y, 0.0)).xyz);
		ALBEDO = c;
		float beat = 0.5 + 0.5 * sin(TIME * 5.0);
		EMISSION = c * glow * (0.55 + pulse * (0.8 + 2.2 * beat)) + vec3(1.0, 0.75, 0.3) * pulse * step(0.86, edge) * (0.5 + 1.2 * beat);
	} else {
		vec2 m = vec2((a.x > a.z ? lp.z : lp.x) + 0.5, 0.25 - lp.y);
		vec2 q = floor(m * 48.0);
		cel = q;
		vec3 c = texelFetch(wall, ivec2(side.xy + mod(q, side.zw)), 0).rgb;
		ALBEDO = mix(c * 1.15, sand * dust, smoothstep(0.12, 0.0, wp.y + (vnoise(g * 6.0) - 0.5) * 0.1));
	}
}
"""