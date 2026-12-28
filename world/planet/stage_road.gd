class_name StageRoad
extends StageScatter
## ของข้างถนนระหว่างด่าน: ครึ่งแรกใช้ของด่านต้นทาง ครึ่งหลังใช้ของด่านปลายทาง

const PER := 0.5 # แหล่งแสงต่อ 10 หน่วย ต่อฝั่ง


## line = เส้นถนนช่วงนี้ (หน่วยของด่าน พิกัดรวม) · id = ด่านที่ยืมของมา
func build(id: String, line: PackedVector2Array, ground: PlanetLand) -> void:
	land = ground
	look = StageLook.PLACES[id]
	setup(id, SpaceLanes.along(line, SpaceLanes.length(line) * 0.5) * PlanetBoard.SCALE)
	rng.seed = hash([id, line[0]])
	scale = Vector3.ONE
	position = Vector3(middle.x, 0, middle.y)
	var total := SpaceLanes.length(line)
	var pick := func() -> Vector2:
		var s := rng.randf() * total
		var p := SpaceLanes.along(line, s)
		var d := (SpaceLanes.along(line, minf(s + 0.5, total)) - SpaceLanes.along(line, maxf(s - 0.5, 0.0))).normalized().orthogonal()
		return p + d * (rng.randf_range(1.8, 6.5) * (1.0 if rng.randf() < 0.5 else -1.0)) - middle
	var many := total / 10.0
	var glow: Array = look.glow if not look.glow.is_empty() else [["crystal", 1, 0.6, 1.0]]
	spread([[glow[0][0], ceili(many * PER * 2.0), glow[0][2], glow[0][3]]], pick)
	var things: Array = look.things if not look.things.is_empty() else [["boulder", 9, 0.5, 1.1]]
	var natural := things.filter(func(q: Array) -> bool: return not q[0] in ["crate", "jar", "barrel", "tank", "pipe", "mast", "banner"])
	if natural.is_empty():
		natural = [["boulder", 8, 0.5, 1.1]]
	scatter(natural.map(func(q: Array) -> Array: return [q[0], ceili(int(q[1]) * many * 0.12), q[2], q[3]]), pick)
	if not look.leaf.is_empty():
		scatter([["bush", ceili(many * 1.2), 0.6, 1.0]], pick, 0.4)
	var box := Rect2(line[0] - middle, Vector2.ZERO)
	for p in line:
		box = box.expand(p - middle)
	turf(box.grow(6.0), int(float(look.grass[0]) * many * 0.12))
	finish()
