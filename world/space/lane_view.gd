class_name LaneView
extends Node3D
## ภาพเส้นทางของโหมดทอยเต๋า: ทุ่นนำทางทุกช่อง เส้นจุดเชื่อมทุ่น และวงบอกช่องที่หยุดได้ (ผังอยู่ที่ game/space/space_lanes.gd)

const DOT_GAP := 0.42
const LOW := -0.7 # อยู่ใต้ท้องยาน

var _buoys: Array[MeshInstance3D] = [] # เลขช่อง -> ทุ่น (null = สถานที่)
var _rings: Array[MeshInstance3D] = []
var _t := 0.0


func _init() -> void:
	var dots := PackedVector2Array()
	var all := SpaceLanes.nodes()
	for i in all.size():
		if all[i].place != "":
			_buoys.append(null)
		else:
			var b := SpaceKit.card("buoy", 8)
			b.rotation.x = -deg_to_rad(StarMap.PITCH)
			b.position = StarMap.flat(all[i].pos, LOW)
			add_child(b)
			_buoys.append(b)
		for n: int in all[i].links:
			if n < i:
				continue
			var line := SpaceLanes.path(i, n)
			var count := roundi(all[i].pos.distance_to(all[n].pos) / DOT_GAP)
			for k in range(1, count):
				dots.append(SpaceLanes.along(line, SpaceLanes.length(line) * k / count))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * ShipKit.PX * 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.72, 0.66, 0.5)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = dots.size()
	for i in dots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, StarMap.flat(dots[i], LOW - 0.1)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for i in _buoys.size():
		if _buoys[i] != null:
			SpaceKit.set_frame(_buoys[i], posmod(int(_t * 3.0) + i, 8))
	for r in _rings:
		r.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 6.0))


## วงทองที่ช่องซึ่งแต้มนี้พาไปหยุดได้ ([] = เอาออก)
func aim_at(nodes: Array) -> void:
	for r in _rings:
		r.queue_free()
	_rings.clear()
	for n: int in nodes:
		var r := StarMap.ring(0.95, Color(1.0, 0.8, 0.4, 0.95), 14.0)
		r.position = StarMap.flat(SpaceLanes.nodes()[n].pos, LOW + 0.05)
		add_child(r)
		_rings.append(r)
