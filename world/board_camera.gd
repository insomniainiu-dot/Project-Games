class_name BoardCamera
extends Node3D
## กล้องของกระดานทุกด่าน: ตามตัวละครแบบนุ่ม ก้มมากขึ้นตอนเลือกทาง ซูมด้วยล้อเมาส์ กด M ค้าง = ดูทั้งกระดาน
##   var cam := BoardCamera.new(); add_child(cam); cam.setup(1.0)
##   cam.follow(witch)

# ---- ปรับความรู้สึกได้ตรงนี้
const FOV := 15.0             # เลนส์แคบมาก = เส้นแทบไม่ลู่ ภาพแบนแบบ 2.5D (ขนาดตัวละครบนจอเท่าเดิม)
const DISTANCE := 25.4        # ระยะจากตัวละคร (เห็นกว้าง ~10 ช่อง)
const PITCH_LOW := 15.5       # มุมก้มเมื่ออยู่แถวบน: เงยเห็นป้อมและขอบฟ้า
const PITCH_PLAY := 31.0      # มุมก้มปกติ: เห็นช่องข้างหน้าชัด
const PITCH_CHOOSE := 41.0    # มุมก้มตอนเลือกทาง
const CHOOSE_ZOOM := 1.22     # ถอยกล้องตอนเลือกทาง
const LEAD := 1.0             # กล้องนำหน้าไปทางที่เดิน (เมตร)
const HUD_SHIFT := 0.7        # เลื่อนภาพให้ตัวละครพ้นกล่อง HUD ขวาบน
const ZOOM_MIN := 0.75
const ZOOM_MAX := 1.5

var camera: Camera3D
var lamp: OmniLight3D
var limits := Vector2(-8.2, 8.2) # กล้องเลื่อนซ้ายขวาได้แค่นี้ (เมตร)
var map_center := Vector3(0, 0, -0.4)
var map_view := false
var _attrs: CameraAttributesPractical
var _target: Node3D
var _choosing := false
var _zoom := 1.0
var _last := Vector3.ZERO
var _lead := Vector3.ZERO
var _look := Vector3.ZERO
var _pitch := PITCH_PLAY
var _dist := DISTANCE


func setup(lamp_strength: float) -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 6.0
	camera.far = 400.0
	_attrs = CameraAttributesPractical.new() # tilt-shift: คมแถวที่ยืน เบลอหน้า/หลัง
	_attrs.dof_blur_far_enabled = true
	_attrs.dof_blur_near_enabled = true
	camera.attributes = _attrs
	add_child(camera)
	camera.current = true
	# ไฟติดตัวแบบตะเกียงนักเดินทาง: ตัวละครเด่นเสมอ และทอดเงาอ่อนลงบนช่อง
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.5)
	lamp.light_energy = 0.95 * lamp_strength
	lamp.omni_range = 3.4
	lamp.light_volumetric_fog_energy = 0.0
	lamp.shadow_enabled = true
	lamp.omni_shadow_mode = OmniLight3D.SHADOW_CUBE # แบบ dual paraboloid มีรอยต่อกลางจอ
	lamp.shadow_blur = 1.5
	add_child(lamp)


## ให้กล้องตาม node นี้ (กระโดดไปทันที แล้วตามแบบนุ่ม ๆ ใน _process)
func follow(target: Node3D) -> void:
	_target = target
	_last = target.position
	_lead = Vector3.ZERO
	_aim(1.0, true)


func set_choosing(on: bool) -> void:
	_choosing = on


func _process(delta: float) -> void:
	if _target == null:
		return
	var v := (_target.position - _last) / maxf(delta, 0.001)
	if v.length() > 12.0: # ถูกส่งกลับปราสาท ไม่ใช่การเดิน
		v = Vector3.ZERO
	_last = _target.position
	v.y = 0.0
	_lead = _lead.lerp(v.limit_length(1.0) * LEAD, 1.0 - exp(-delta * 1.8))
	_aim(1.0 - exp(-delta * 3.2))


func _aim(k: float, snap := false) -> void:
	var p := _target.position
	var row := p.z / Board.STEP + Board.GRID_CENTER.y
	var t := smoothstep(-1.6, 3.2, row)
	var pitch := lerpf(PITCH_LOW, PITCH_PLAY, t)
	var dist := DISTANCE * _zoom
	var look := Vector3(clampf(p.x + _lead.x, limits.x, limits.y) + HUD_SHIFT, lerpf(1.7, 0.5, t), p.z + _lead.z * 0.7)
	if _choosing:
		pitch = PITCH_CHOOSE
		dist *= CHOOSE_ZOOM
		look.y = 0.3
	map_view = Input.is_key_pressed(KEY_M)
	var air := get_world_3d().environment # มองทั้งกระดานจากไกลมาก: ปิดหมอกไม่ให้ภาพซีด
	if air != null and air.volumetric_fog_enabled == map_view:
		air.volumetric_fog_enabled = not map_view
	if map_view:
		pitch = 52.0
		dist = 65.0
		look = map_center
	if snap:
		k = 1.0
	_look = _look.lerp(look, k)
	_pitch = lerpf(_pitch, pitch, k)
	_dist = lerpf(_dist, dist, k)
	var a := deg_to_rad(_pitch)
	camera.position = _look + Vector3(0, sin(a), cos(a)) * _dist
	camera.rotation = Vector3(-a, 0, 0)
	var soft := clampf((_pitch - PITCH_LOW) / (PITCH_CHOOSE - PITCH_LOW), 0.0, 1.0)
	_attrs.dof_blur_amount = 0.0 if map_view else lerpf(0.12, 0.06, soft)
	_attrs.dof_blur_far_distance = _dist + 2.4
	_attrs.dof_blur_far_transition = 9.0
	_attrs.dof_blur_near_distance = _dist - 2.6
	_attrs.dof_blur_near_transition = 3.0
	lamp.position = p + Vector3(-0.35, 1.5, 1.1)


func _unhandled_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b and b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom * (0.92 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087), ZOOM_MIN, ZOOM_MAX)
