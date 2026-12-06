extends Node3D
## แผนที่ 1 "ป่าทมิฬ (The Darkwood)": ผู้เล่นแย่งกันเดินจากหมู่บ้านไปถึงศาลหิน (Waystone) ใครถึงก่อนชนะ
## 1 เทิร์น: ทอยเต๋า -> ระบบคำนวณทุกช่องที่แต้มนี้ไปถึงได้ -> เลือกช่อง -> เดินตามเส้นทาง -> ผลของช่อง
## ศัตรูยืนขวางทางขึ้นไปหาศาลหิน: เดินผ่านไม่ได้ ต้องหยุดสู้ (ใช้ระบบ Battle เดิม)
##   ชนะ = ได้เงิน/EXP ศัตรูหายไป RESPAWN_ROUNDS รอบ, หนีสำเร็จ = ยืนอยู่ช่องเดิม,
##   แพ้ = เสียเงิน 30% HP เหลือครึ่ง ถูกตีกลับไปต้นทางเดินนั้น
## ร้านค้า 2 แห่ง (ช่องแยกออกมา): ซื้ออาวุธ/อุปกรณ์ด้วยเงินที่ได้จากการสู้
## ปุ่ม: Space/Enter = ทอย / ยืนยัน, ลูกศร/Tab = สลับช่องปลายทาง, เมาส์ชี้/คลิก = เลือกช่อง
##       E = หน้าต่างอุปกรณ์, ล้อเมาส์ = ซูม, M = ดูทั้งแผนที่, R = เริ่มใหม่ (หลังจบเกม)

const PLAYER_COLORS := [Color(1.0, 0.55, 0.55), Color(0.55, 0.75, 1.0), Color(0.6, 1.0, 0.6), Color(1.0, 0.9, 0.5)]
const PLAYER_NAMES := ["Red", "Blue", "Green", "Yellow"]
const PIECE_OFFSETS := [Vector3(-0.2, 0, -0.15), Vector3(0.2, 0, -0.15), Vector3(-0.2, 0, 0.15), Vector3(0.2, 0, 0.15)]
# กล้องแบบ HD-2D diorama: ถอยไกล + เลนส์แคบ (เหมือนเลนส์เทเล ภาพแบนแบบโมเดลจำลอง)
# มองเฉียงลง ~40 องศา เห็นผนังด้านหลังห้องเป็นฉากหลัง ตามผู้เล่นแบบนุ่ม ๆ
# + tilt-shift: ชัดเฉพาะแถบกลางจอรอบตัวละคร ขอบบน/ล่างเบลอแรง
const CAMERA_FOV := 28.0
const CAMERA_OFFSET := Vector3(0, 6.9, 8.3) # ระยะ ~10.8 มุมก้ม ~40 องศา (ขนาดตัวละครบนจอใกล้เคียงเดิม)
const CAMERA_FOLLOW := 3.2   # ความเร็วกล้องตาม (ต่ำ = หน่วงนุ่มกว่า)
const LOOK_AHEAD := 0.9      # กล้องนำหน้าไปทางที่ตัวละครเดินนิดนึง
const TILT_SHIFT_BAND := 0.11 # ช่วงชัด (สัดส่วนระยะกล้อง) แคบ = ขอบเบลอมาก
const TILT_SHIFT_BLUR := 0.16
const OVERVIEW_FOCUS := Vector3(0, 0, 7.0)
const OVERVIEW_OFFSET := Vector3(0, 33, 18)
const PICK_RADIUS := 48.0 # พิกเซล: ระยะที่เมาส์ใกล้ช่องพอจะเลือกได้
const STEP_TIME := 0.26 # เดินลื่นความเร็วคงที่ (ไม่กระโดดทีละช่อง)
const PIECE_SCALE := 1.0 # ตัวละครใหญ่ขึ้นให้เด่นในมุมกล้องใกล้
const START_GOLD := 120
const RESPAWN_ROUNDS := 3 # ศัตรูที่ถูกปราบจะกลับมาขวางใหม่หลังผ่านไปกี่รอบ
const WIN_BONUS := 150    # เงินรางวัลคนแรกที่ไปถึงศาลหิน
const NEXT_MAP := "res://maps/space/space_map.tscn"
const WILD_MONSTERS := ["Forest Bandit", "Restless Bones"]        # ศัตรูสุ่มบนช่องต่อสู้
const FOUND_ITEMS := ["Healing Moss", "Healing Moss", "Elder Moss", "Smoke Pouch"] # ช่องไอเทม
const TILE_HINTS := {
	"hazard": "Bramble trap: skip next turn", "battle": "Battle: random enemy",
	"item": "Item", "chest": "Treasure chest", "event": "Random event",
	"weapon": "Hunter's cache: take a weapon", "armor": "Old trunk: take armor / gear",
}
const STORAGE_WEAPONS := ["Thorn Dagger", "Hunter's Knife", "Wisp Lantern", "Yew Longbow"]           # ห้องเก็บอุปกรณ์: ช่องอาวุธ
const STORAGE_ARMOR := ["Hide Jerkin", "Bark Mail", "Root Talisman", "Swift Boots", "Owl Feather"] # ช่องชุดเกราะ/อุปกรณ์สวมใส่
const CHEST_GEAR := ["Thorn Dagger", "Hunter's Knife", "Hide Jerkin", "Swift Boots", "Owl Feather", "Root Talisman"] # หีบสมบัติ

enum Phase { READY, ROLLING, CHOOSING, MOVING, OVER }

@export_range(2, 4) var player_count := 4

var board: StationBoard
var world: ForestWorld
var camera: Camera3D
var players: Array[Dictionary] = [] # {name, color, tile, skip, piece, stats: PlayerStats}
var enemies: Dictionary = {}        # ช่อง -> {monster, retreat, sprite, respawn (0 = ยืนขวางอยู่)}
var dialogs: Dialogs
var equip_window: EquipWindow
var shop: StationShop
var current := 0
var phase := Phase.READY
var options: Dictionary = {}        # ช่องปลายทาง -> เส้นทาง
var option_list: Array[int] = []    # เรียงจากใกล้กระสวยที่สุด
var selected := 0
var zoom := 1.0
var overview := false

var _focus := Vector3.ZERO
var _dof: CameraAttributesPractical
var _pointer: Node3D
var _dice: Array[Dice] = []
var _turn_label: Label
var _dice_label: Label
var _info_label: Label
var _message_label: Label
var _banner: Label
var _standings: RichTextLabel
var _roll_button: Button
var _equip_button: Button
var _time := 0.0


func _ready() -> void:
	randomize()
	_build_world()

	camera = Camera3D.new()
	camera.fov = CAMERA_FOV
	_dof = CameraAttributesPractical.new()
	_dof.dof_blur_far_enabled = true
	_dof.dof_blur_near_enabled = true
	_dof.dof_blur_amount = 0.2
	camera.attributes = _dof
	add_child(camera)
	camera.current = true
	_build_pointer()

	for i in player_count:
		var piece := Witch.new()
		add_child(piece)
		piece.scale = Vector3.ONE * PIECE_SCALE
		piece.use_hd2d_walk()
		piece.sprite.modulate = PLAYER_COLORS[i]
		piece.position = _piece_pos(i, board.start_tile)
		var stats := PlayerStats.new()
		stats.name = PLAYER_NAMES[i]
		stats.change_job("Fighter")
		stats.weapon = "Walking Stick"
		stats.armor = "Wool Cloak"
		stats.items = ["Healing Moss", "Healing Moss"]
		stats.gold = START_GOLD
		stats.hp = stats.max_hp()
		players.append({name = PLAYER_NAMES[i], color = PLAYER_COLORS[i], tile = board.start_tile, skip = 0, piece = piece, stats = stats})

	for spot in board.enemy_spots:
		enemies[spot.tile] = {monster = spot.monster, retreat = spot.retreat, boss = spot.boss, sprite = _make_enemy_sprite(spot.tile, spot.monster), respawn = 0}

	_build_ui()
	dialogs = Dialogs.new()
	add_child(dialogs)
	equip_window = EquipWindow.new()
	add_child(equip_window)
	shop = StationShop.new()
	add_child(shop)
	shop.setup(dialogs, equip_window)
	_focus = players[0].piece.position
	camera.position = _focus + CAMERA_OFFSET
	camera.look_at(_focus)
	_start_turn()


## สร้างกระดาน + ฉากป่ามืดมนรอบ ๆ (หมู่บ้านในหุบ)
func _build_world() -> void:
	board = StationBoard.new()
	board.base_material = ForestWorld.stone_tile_mat()
	add_child(board)
	board.build()
	world = ForestWorld.new()
	add_child(world)
	world.build(board, "village")


# ================================================================ ลำดับเทิร์น
func _start_turn() -> void:
	phase = Phase.READY
	var p := players[current]
	_turn_label.text = "%s's turn" % p.name
	_turn_label.add_theme_color_override("font_color", p.color)
	_info_label.text = "Press Space or click Roll Dice  (E: equipment)"
	_roll_button.disabled = false
	_equip_button.disabled = false
	_refresh_standings()


func _roll() -> void:
	if phase != Phase.READY:
		return
	phase = Phase.ROLLING
	_roll_button.disabled = true
	_equip_button.disabled = true
	_dice_label.text = "Rolling..."
	for d in _dice:
		d.roll()
	await _dice[-1].rolled # ลูกสุดท้ายหยุดช้าสุด
	var total := 0
	var parts := PackedStringArray()
	for d in _dice:
		total += d.value
		parts.append(str(d.value))
	_dice_label.text = "Rolled %s = %d" % [" + ".join(parts), total]

	options = board.reachable(players[current].tile, total, _active_enemies())
	option_list.assign(options.keys())
	option_list.sort_custom(func(a, b): return board.dist_to_goal[a] < board.dist_to_goal[b])
	selected = 0
	phase = Phase.CHOOSING
	_update_marks()
	if option_list.size() == 1:
		_info_label.text = "Only one tile reachable."
		await get_tree().create_timer(0.6).timeout
		_confirm()


func _confirm() -> void:
	if phase != Phase.CHOOSING:
		return
	phase = Phase.MOVING
	var path: Array = options[option_list[selected]]
	board.clear_marks()
	_pointer.visible = false
	_info_label.text = ""
	var p := players[current]
	var piece: Witch = p.piece
	piece.begin_walk()
	for i in range(1, path.size()):
		await piece.step_to(_piece_pos(current, path[i]), STEP_TIME)
	piece.end_walk()
	p.tile = path[-1]
	_refresh_standings()
	await _land()


func _land() -> void:
	var p := players[current]
	if _active_enemies().has(p.tile):
		var survived := await _fight(p)
		_refresh_standings()
		if not survived:
			await _next_player()
			return
	if board.shops.has(p.tile):
		await shop.visit(p.stats, board.shops[p.tile].id)
		_refresh_standings()
	match board.types[p.tile]:
		"goal":
			phase = Phase.OVER
			_info_label.text = ""
			p.stats.gold += WIN_BONUS
			Campaign.store(players, current) # ทุกคนผ่านศาลหินไปแผนที่ 2 พร้อมเลเวล/เงิน/อุปกรณ์ ผู้ชนะได้เล่นก่อน
			_banner.text = "%s reached the Waystone first! (+%dG)\nPress Enter to venture into the Deep Wilds (Map 2)\nR: replay Map 1" % [p.name, WIN_BONUS]
			_banner.add_theme_color_override("font_color", p.color)
			_banner.visible = true
			return
		"boost":
			await _message("A tailwind! %s rolls again." % p.name)
			_start_turn()
			return
		"hazard":
			p.skip = 1
			await _message("Bramble trap! %s is tangled in thorns and skips the next turn." % p.name)
		"battle":
			var monster: String = WILD_MONSTERS.pick_random()
			await dialogs.message("Battle tile! A %s attacks %s!" % [monster, p.name])
			await _battle(p, monster)
		"weapon":
			await _take_gear(p, STORAGE_WEAPONS.pick_random(), "hunter's cache")
		"armor":
			await _take_gear(p, STORAGE_ARMOR.pick_random(), "old trunk")
		"item":
			var item: String = FOUND_ITEMS.pick_random()
			if p.stats.add_item(item):
				await _message("%s found a %s!" % [p.name, item])
			else:
				await _message("%s found a %s, but the bag is full." % [p.name, item])
		"chest":
			await _open_chest(p)
		"warp":
			await _warp(p)
		"event":
			await _random_event(p)
	_refresh_standings()
	await _next_player()


# ================================================================ ผลของช่อง
## ห้องเก็บอุปกรณ์: หยิบอาวุธ/ชุดเกราะ เข้ากระเป๋าอุปกรณ์ แล้วถามว่าจะสวมเลยไหม
func _take_gear(p: Dictionary, gear: String, where: String) -> void:
	var stats: PlayerStats = p.stats
	if not stats.add_gear(gear):
		await dialogs.message("%s found a %s in the %s, but the gear bag is full." % [p.name, gear, where])
		return
	var pick := await dialogs.choose("%s grabbed a %s from the %s! (%s)\nEquip it now?" % [p.name, gear, where, GameData.stat_text(gear)], ["Equip now", "Keep in gear bag"])
	if pick == 0:
		var old := stats.equip(gear)
		await dialogs.message("Equipped %s.%s" % [gear, " (%s went to the gear bag)" % old if old != "" else ""])

## หีบสมบัติ: ครึ่งหนึ่งได้เงินก้อนใหญ่ อีกครึ่งได้อุปกรณ์ (กระเป๋าเต็ม -> ได้เงินแทน)
func _open_chest(p: Dictionary) -> void:
	# แผนที่นี้ไม่มีเงินจากช่อง: หีบให้อุปกรณ์ (กระเป๋าอุปกรณ์เต็ม -> ได้ยาแทน)
	var stats: PlayerStats = p.stats
	var gear: String = CHEST_GEAR.pick_random()
	if stats.add_gear(gear):
		await dialogs.message("Treasure chest! %s found a %s (%s).\nEquip it from the Equip window." % [p.name, gear, GameData.stat_text(gear)])
		return
	stats.add_item("Elder Moss")
	await dialogs.message("Treasure chest! %s found a Big Medkit." % p.name)


## วาร์ป: ส่งไปช่องวาร์ปอื่นแบบสุ่ม (ไม่ทำงานซ้ำที่ปลายทาง)
func _warp(p: Dictionary) -> void:
	var others: Array = board.warps.filter(func(t): return t != p.tile)
	var dest: int = others.pick_random()
	await _message("FAIRY RING! %s is whisked away..." % p.name)
	var piece: Witch = p.piece
	var shrink := piece.create_tween()
	shrink.tween_property(piece, "scale", Vector3(0.05, 1.6, 0.05), 0.3)
	await shrink.finished
	p.tile = dest
	piece.position = _piece_pos(current, dest)
	var grow := piece.create_tween()
	grow.tween_property(piece, "scale", Vector3.ONE * PIECE_SCALE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await grow.finished
	await _message("%s arrived %d steps from a Waystone." % [p.name, board.dist_to_goal[dest]])


## สุ่มเหตุการณ์: ยังไม่มีเหตุการณ์จริง (เพิ่มภายหลังได้ที่ฟังก์ชันนี้)
func _random_event(_p: Dictionary) -> void:
	await _message("Random event: Nothing happening.")


## ต่อสู้ด้วยระบบ Battle เดิม แพ้ = เสียเงิน 30% และ HP เหลือครึ่ง คืนผล "win"/"lose"/"run"
func _battle(p: Dictionary, monster: String) -> String:
	var battle := Battle.new()
	add_child(battle)
	var result: String = await battle.start(p.stats, monster)
	battle.queue_free()
	if result == "lose":
		var stats: PlayerStats = p.stats
		var lost := roundi(stats.gold * 0.3)
		stats.gold -= lost
		stats.hp = maxi(1, int(stats.max_hp() / 2.0))
		await dialogs.message("%s was defeated... (lost %d Gold, HP halved)" % [p.name, lost])
	_refresh_standings()
	return result


## สู้กับศัตรูที่ยืนขวางช่องนี้ คืน false ถ้าแพ้ (ถูกตีกลับไปแล้ว)
func _fight(p: Dictionary) -> bool:
	var e: Dictionary = enemies[p.tile]
	await dialogs.message(("BOSS! The %s guards this passage!" if e.boss else "A %s blocks the trail!") % e.monster)
	var result := await _battle(p, e.monster)
	match result:
		"win":
			e.respawn = RESPAWN_ROUNDS
			e.sprite.visible = false
			await dialogs.message("%s cleared the trail! (enemies return in %d rounds)" % [p.name, RESPAWN_ROUNDS])
		"run":
			await dialogs.message("%s slipped away but is still stuck here." % p.name)
		"lose":
			p.tile = e.retreat
			var piece: Witch = p.piece
			piece.position = _piece_pos(current, p.tile)
			piece.facing = Witch.Dir.DOWN
			await dialogs.message("%s was knocked back down the trail!" % p.name)
			return false
	return true


func _active_enemies() -> Dictionary:
	var result := {}
	for t in enemies:
		if enemies[t].respawn == 0:
			result[t] = true
	return result


## จบ 1 รอบ (ทุกคนเล่นครบ): นับถอยหลังศัตรูที่จะกลับมา
func _tick_respawns() -> void:
	for t in enemies:
		var e: Dictionary = enemies[t]
		if e.respawn > 0:
			e.respawn -= 1
			if e.respawn == 0:
				e.sprite.visible = true


func _make_enemy_sprite(tile: int, monster: String) -> Sprite3D:
	var m: Dictionary = GameData.MONSTERS[monster]
	var s := Sprite3D.new()
	s.texture = load(m.sprite)
	s.hframes = m.frames
	s.vframes = 2
	var height := 1.1 * float(m.scale)
	s.pixel_size = height / (s.texture.get_height() / 2.0)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.modulate = m.tint
	s.position = board.world_pos(tile) + Vector3(0, height / 2.0, -0.2)
	add_child(s)
	return s


func _open_equip() -> void:
	if phase != Phase.READY or equip_window.is_open() or dialogs.is_open():
		return
	phase = Phase.MOVING # กันทอยเต๋าระหว่างเปิดหน้าต่าง
	_roll_button.disabled = true
	_equip_button.disabled = true
	await equip_window.open(players[current].stats)
	_start_turn()


func _next_player() -> void:
	while true:
		current = (current + 1) % players.size()
		if current == 0:
			_tick_respawns()
		var p := players[current]
		if p.skip > 0:
			p.skip -= 1
			_refresh_standings()
			await _message("%s is still tangled in brambles. Turn skipped." % p.name)
			continue
		break
	_start_turn()


# ================================================================ เลือกช่องปลายทาง
func _update_marks() -> void:
	board.clear_marks()
	var dest := option_list[selected]
	var path: Array = options[dest]
	for i in range(1, path.size() - 1):
		board.set_mark(path[i], StationBoard.Mark.PATH)
	for t in option_list:
		board.set_mark(t, StationBoard.Mark.DEST)
	board.set_mark(dest, StationBoard.Mark.SELECTED)
	_pointer.visible = true
	_pointer.position = board.world_pos(dest) + Vector3(0, 1.5, 0)
	var where := "WAYSTONE!" if board.types[dest] == "goal" else "%d steps from a Waystone" % board.dist_to_goal[dest]
	var effect := ""
	if _active_enemies().has(dest):
		effect = "  [Enemy: %s - battle!]" % enemies[dest].monster
	elif board.shops.has(dest):
		effect = "  [Shop: %s]" % board.shops[dest].name
	elif TILE_HINTS.has(board.types[dest]):
		effect = "  [%s]" % TILE_HINTS[board.types[dest]]
	_info_label.text = "Option %d/%d: %s%s\n<-/-> or mouse to pick, Space/click to move" % [selected + 1, option_list.size(), where, effect]


func _cycle(delta: int) -> void:
	selected = posmod(selected + delta, option_list.size())
	_update_marks()


## ช่องปลายทางที่ใกล้ตำแหน่งเมาส์ที่สุด (index ใน option_list) หรือ -1
func _pick(screen_pos: Vector2) -> int:
	var best := -1
	var best_d := PICK_RADIUS
	for i in option_list.size():
		var wp := board.world_pos(option_list[i])
		if camera.is_position_behind(wp):
			continue
		var d := camera.unproject_position(wp).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = i
	return best


func _unhandled_input(event: InputEvent) -> void:
	if dialogs.is_open() or equip_window.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_open_equip()
		elif event.keycode == KEY_M:
			overview = not overview
		elif event.keycode == KEY_R and phase == Phase.OVER:
			get_tree().reload_current_scene()
	if phase == Phase.OVER:
		if event.is_action_pressed("ui_accept"):
			get_tree().change_scene_to_file(NEXT_MAP)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 0.9, 0.45, 2.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom * 1.1, 0.45, 2.5)
		elif event.button_index == MOUSE_BUTTON_LEFT and phase == Phase.CHOOSING:
			var i := _pick(event.position)
			if i >= 0:
				selected = i
				_update_marks()
				_confirm()
	if event is InputEventMouseMotion and phase == Phase.CHOOSING:
		var i := _pick(event.position)
		if i >= 0 and i != selected:
			selected = i
			_update_marks()

	if phase == Phase.CHOOSING:
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next"):
			_cycle(1)
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_prev"):
			_cycle(-1)
		elif event.is_action_pressed("ui_accept"):
			_confirm()
	elif phase == Phase.READY and event.is_action_pressed("ui_accept"):
		_roll()


# ================================================================ กล้อง
func _process(delta: float) -> void:
	_time += delta
	for t in enemies:
		var s: Sprite3D = enemies[t].sprite
		s.frame = int(_time * 4.0) % s.hframes
	var piece: Witch = players[current].piece
	var target: Vector3 = piece.position
	var offset := CAMERA_OFFSET * zoom
	if overview:
		target = OVERVIEW_FOCUS * StationBoard.UNIT
		offset = OVERVIEW_OFFSET
	elif phase == Phase.CHOOSING and not option_list.is_empty():
		target = (target + board.world_pos(option_list[selected])) / 2.0
		offset *= 1.3 # ถอยกล้องให้เห็นตัวเลือกรอบ ๆ
	elif piece.walking:
		target += Witch.facing_vector(piece.facing) * LOOK_AHEAD
	target.y += 0.45 # โฟกัสที่ลำตัว ไม่ใช่เท้า
	world.set_overview(overview)
	var k := 1.0 - exp(-delta * CAMERA_FOLLOW)
	_focus = _focus.lerp(target, k)
	camera.position = camera.position.lerp(_focus + offset, k)
	camera.look_at(_focus)
	# Tilt-shift: ชัดแค่แถบรอบจุดโฟกัส ใกล้/ไกลกว่านั้นเบลอแบบโมเดลจำลอง
	# มุมมองทั้งแผนที่ (M) ลดเบลอให้อ่านกระดานง่าย
	var dist := camera.position.distance_to(_focus)
	var band := dist * (0.3 if overview else TILT_SHIFT_BAND)
	_dof.dof_blur_far_distance = dist + band
	_dof.dof_blur_far_transition = band * 2.5
	_dof.dof_blur_near_distance = maxf(0.1, dist - band)
	_dof.dof_blur_near_transition = band * 1.5
	_dof.dof_blur_amount = 0.03 if overview else TILT_SHIFT_BLUR


# ================================================================ ตัวช่วย
func _piece_pos(i: int, tile: int) -> Vector3:
	return board.world_pos(tile) + PIECE_OFFSETS[i]


func _message(text: String) -> void:
	_message_label.text = text
	_message_label.visible = true
	await get_tree().create_timer(1.6).timeout
	_message_label.visible = false


func _refresh_standings() -> void:
	var lines := PackedStringArray()
	for i in players.size():
		var p := players[i]
		var arrow := "> " if i == current else "   "
		var extra := "  (skip next turn)" if p.skip > 0 else ""
		var s: PlayerStats = p.stats
		lines.append("%s[color=#%s]%s[/color]  Lv%d  HP %d/%d  %dG  -  %d steps to a Waystone%s" %[arrow, p.color.to_html(false), p.name, s.level, s.hp, s.max_hp(), s.gold, board.dist_to_goal[p.tile], extra])
	_standings.text = "\n".join(lines)


func _build_pointer() -> void:
	_pointer = Node3D.new()
	add_child(_pointer)
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.25
	mesh.bottom_radius = 0.0
	mesh.height = 0.45
	cone.mesh = mesh
	cone.material_override = MeshFactory.glow_mat(Color(1.0, 0.85, 0.3), 3.0)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pointer.add_child(cone)
	var bob := cone.create_tween().set_loops()
	bob.tween_property(cone, "position:y", 0.2, 0.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(cone, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_pointer.visible = false


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var screen := get_viewport().get_visible_rect().size

	ui.add_child(_label("MAP 1 - THE DARKWOOD: race from the village to a Waystone before night falls!", 20, Vector2(24, 14)))
	_turn_label = _label("", 30, Vector2(24, 40))
	ui.add_child(_turn_label)
	_roll_button = Button.new()
	_roll_button.text = "Roll Dice"
	_roll_button.position = Vector2(24, 86)
	_roll_button.custom_minimum_size = Vector2(170, 50)
	_roll_button.add_theme_font_size_override("font_size", 24)
	_roll_button.focus_mode = Control.FOCUS_NONE
	_roll_button.pressed.connect(_roll)
	ui.add_child(_roll_button)
	_equip_button = Button.new()
	_equip_button.text = "Equip"
	_equip_button.position = Vector2(204, 86)
	_equip_button.custom_minimum_size = Vector2(110, 50)
	_equip_button.add_theme_font_size_override("font_size", 24)
	_equip_button.focus_mode = Control.FOCUS_NONE
	_equip_button.pressed.connect(_open_equip)
	ui.add_child(_equip_button)
	_dice_label = _label("", 24, Vector2(330, 96))
	ui.add_child(_dice_label)
	_info_label = _label("", 20, Vector2(24, 146))
	ui.add_child(_info_label)

	_standings = RichTextLabel.new()
	_standings.bbcode_enabled = true
	_standings.fit_content = true
	_standings.scroll_active = false
	_standings.position = Vector2(24, 210)
	_standings.size = Vector2(620, 140)
	_standings.add_theme_font_size_override("normal_font_size", 18)
	_standings.add_theme_constant_override("outline_size", 6)
	_standings.add_theme_color_override("font_outline_color", Color.BLACK)
	_standings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_standings)

	# คำอธิบายสีช่อง มุมขวาบน
	var legend := RichTextLabel.new()
	legend.bbcode_enabled = true
	legend.fit_content = true
	legend.scroll_active = false
	legend.position = Vector2(screen.x - 200, 16)
	legend.size = Vector2(190, 320)
	legend.add_theme_font_size_override("normal_font_size", 17)
	legend.add_theme_constant_override("outline_size", 6)
	legend.add_theme_color_override("font_outline_color", Color.BLACK)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := PackedStringArray()
	for t in StationBoard.TYPE_NAMES:
		rows.append("[color=#%s]■[/color] %s" % [StationBoard.TYPE_COLORS[t].to_html(false), StationBoard.TYPE_NAMES[t]])
	legend.text = "\n".join(rows)
	ui.add_child(legend)

	ui.add_child(_label("Space: roll / move    Arrows / Tab / mouse: pick tile    E: equipment    Wheel: zoom    M: map view", 16, Vector2(24, screen.y - 36)))

	_message_label = _label("", 30, Vector2.ZERO)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message_label.offset_top = 250
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.visible = false
	ui.add_child(_message_label)
	_banner = _label("", 48, Vector2.ZERO)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 200
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	ui.add_child(_banner)

	for i in 2:
		var die := Dice.new()
		die.position = Vector2(screen.x - 170 + i * 100, screen.y - 80)
		die.roll_duration = 0.8 + i * 0.25
		ui.add_child(die)
		_dice.append(die)


func _label(text: String, font_size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
