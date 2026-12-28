class_name TrackView
extends Node3D
## ภาพช่องเดินบนดาว: แผ่นกลมทุกช่อง เส้นจุดเชื่อมช่อง และวงบอกช่องที่หยุดได้ (ผังอยู่ที่ game/space/planet_track.gd)

const DOT_GAP := 0.55
const COLORS := {"": Color(0.93, 0.9, 0.82), "ship": Color(0.45, 0.8, 1.0), "giver": Color(1.0, 0.8, 0.35), "s": Color(0.62, 0.9, 0.6), "c": Color(0.95, 0.62, 0.35), "den": Color(1.0, 0.4, 0.36)}

var _track: PlanetTrack
var _board := {} # ช่องที่ด่านแถววาดเอง (stage_tiles.gd)
var _tiles: StageTiles
var _rings: Array[MeshInstance3D] = []


func build(track: PlanetTrack, place := "", tiles: StageTiles = null) -> void:
	_track = track
	_tiles = tiles
	if place != "":
		_board = PlanetBoard.BOARDS[place].tiles
	var discs: Array = []
	var dots: Array = []
	for i in track.cells.size():
		var c: Dictionary = track.cells[i]
		var kind: String = c.spot.get_slice(".", 0)
		if not _board.has(i):
			discs.append([c.pos, COLORS[kind]])
		for n: int in c.links:
			if n < i or (_board.has(i) and _board.has(n)):
				continue
			var line := track.path(i, n)
			var total := SpaceLanes.length(line)
			for k in range(2, int(total / DOT_GAP) - 1):
				dots.append([SpaceLanes.along(line, k * DOT_GAP), COLORS[""]])
	_plates(discs, 1.5, 0.0)
	_plates(dots, 0.25, 1.0)


## solid = 1: จุดทึบ · 0: แผ่นกลมมีขอบ
func _plates(list: Array, size: float, solid: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _plane(size)
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(list[i][0].x, 0.045, list[i][0].y)))
		mm.set_instance_color(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(size, solid)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _plane(size: float) -> PlaneMesh:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * size
	return q


func _mat(size: float, solid: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(PLATE_SHADER)
	m.set_shader_parameter("cells", roundf(size / ShipKit.PX))
	m.set_shader_parameter("solid", solid)
	return m


## วงทองที่ช่องซึ่งแต้มนี้พาไปหยุดได้ ([] = เอาออก)
## here = ช่องที่ยืน · way = ช่องที่อาจเดินผ่าน (ใช้ในด่านแถว)
func aim_at(cells: Array, here := -1, way: Array = []) -> void:
	if _tiles != null:
		_tiles.aim(here, way, cells)
	for r in _rings:
		r.queue_free()
	_rings.clear()
	for n: int in cells:
		if _board.has(n):
			continue
		var r := MeshInstance3D.new()
		r.mesh = _plane(2.1)
		r.material_override = _mat(2.1, 2.0)
		r.position = Vector3(_track.cells[n].pos.x, 0.055, _track.cells[n].pos.y)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		_rings.append(r)


const PLATE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float cells = 54.0;
uniform float solid = 0.0; // 0 = แผ่นมีขอบ, 1 = จุด, 2 = วงทองกะพริบ
varying vec4 tone;
void vertex() { tone = vec4(pow(COLOR.rgb, vec3(2.2)), 1.0); }
void fragment() {
	vec2 p = (floor(UV * cells) + 0.5) / cells * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) discard;
	float px = 2.0 / cells;
	if (solid > 1.5) {
		float beat = floor((0.5 + 0.5 * sin(TIME * 6.0)) * 4.0) / 4.0;
		if (d < 0.76 - beat * 0.08) discard;
		ALBEDO = d > 0.94 || d < 0.84 - beat * 0.08 ? vec3(0.12, 0.05, 0.01) : vec3(1.0, 0.5, 0.08) * 1.5;
		ALPHA = 0.95;
	} else if (solid > 0.5) {
		ALBEDO = d > 0.62 ? vec3(0.03, 0.02, 0.05) : tone.rgb;
		ALPHA = 0.85;
	} else {
		bool edge = d > 1.0 - px * 2.0;
		bool rim = d > 1.0 - px * 6.0;
		ALBEDO = edge ? vec3(0.07, 0.05, 0.09) : rim ? tone.rgb : mix(vec3(0.02, 0.015, 0.04), tone.rgb, 0.22 + 0.1 * step(p.y, -0.1));
		ALPHA = edge ? 0.85 : rim ? 0.95 : 0.7;
	}
}
"""
