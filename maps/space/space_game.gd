extends Node
## แผนที่ 2 "ป่าลึก (The Deep Wilds)": ออกจากค่ายเก่า ลุยป่าลึก ปลดปล่อยหมู่บ้านจากบอสที่ยึดไว้
## แล้วบุก HOLLOW THRONE ปราบบอสใหญ่ ใครปราบได้ก่อนชนะ
## (โค้ด/ชื่อตัวแปรยังใช้คำเดิมจากธีมอวกาศ: colony = หมู่บ้าน, citadel = Hollow Throne, merchant ship = รถเข็นพ่อค้า)
## - ทอยเต๋า 2 ลูก (2-12) -> ระบบคำนวณทุกช่องที่ไปถึงได้ -> เลือกช่อง -> เดิน -> ผลของช่อง
## - หมู่บ้าน: แวะหยุดได้แม้แต้มยังเหลือ  ไม่มีเจ้าของ = สู้บอส (ชนะ = เป็นเจ้าของ เก็บภาษีทุกรอบ)
##           ของเรา = พักฟื้น HP เต็ม,  ของคนอื่น = จ่ายค่าผ่านทางให้เจ้าของ
## - บัลลังก์บอสใหญ่: เข้าได้เมื่อมีหมู่บ้านครบ SpaceBoard.REQUIRED_COLONIES แห่ง
## - รถเข็นพ่อค้าเร่ 3 คัน ย้ายที่ทุกรอบ เดินผ่านแวะซื้อของได้
## - ถ้ามาจากแผนที่ 1 ผู้เล่นทุกคนพาเลเวล/เงิน/อุปกรณ์มาด้วย (Campaign) ผู้ชนะแผนที่ 1 ได้เล่นก่อน
## ปุ่ม: Space/Enter = ทอย/ยืนยัน, ลูกศร/Tab/เมาส์ = เลือกช่อง, E = อุปกรณ์, ล้อเมาส์ = ซูม, M = ดูทั้งแผนที่

const PLAYER_COLORS := [Color(1.0, 0.55, 0.55), Color(0.55, 0.75, 1.0), Color(0.6, 1.0, 0.6), Color(1.0, 0.9, 0.5)]
const PLAYER_NAMES := ["Red", "Blue", "Green", "Yellow"]
const STEP_TIME := 0.2
const START_GOLD := 200 # ใช้ตอนเปิดแผนที่ 2 ตรง ๆ เท่านั้น
const TOLL_RATE := 2    # ค่าผ่านทางโคโลนีคนอื่น = ภาษี x 2
const TIER_MONSTERS := [
	["Forest Bandit", "Restless Bones"],
	["Restless Bones", "Bog Troll", "Will-o-Wisp"],
	["Bog Troll", "Will-o-Wisp", "Dire Wolf"],
]
const FOUND_ITEMS := ["Sap Tonic", "Sap Tonic", "Healing Moss", "Moonflower Elixir", "Smoke Pouch"]
const CHEST_GEAR := ["Moonsteel Sword", "Yew Longbow", "Shadow Shroud", "Bark Mail", "Raven Charm", "Stone Heart", "Root Talisman"]
const MERCHANTS := [
	{id = "caravan", name = "WANDERING CARAVAN", color = Color(1.0, 0.6, 0.25)},
	{id = "hauler", name = "TINKER'S CART", color = Color(0.5, 0.85, 1.0)},
	{id = "bazaar", name = "HEDGE-WITCH STALL", color = Color(0.95, 0.5, 1.0)},
]
const TILE_HINTS := {
	"battle": "Battle: random enemy", "gold": "Gold", "item": "Item", "chest": "Treasure chest",
	"warp": "Fairy ring: jump to another ring", "event": "Random event", "start": "Old Camp: full rest",
}

enum Phase { READY, ROLLING, CHOOSING, MOVING, OVER }

@export_range(2, 4) var player_count := 4
@export var look := HD2DRenderer.Look.HD_2D # HD_2D (ค่าปกติ) / FLAT_2D / DIORAMA_3D (ฉาก 3D รุ่นแรก)

var board: SpaceBoard
var view: Node                      # View2DMap หรือ MapView3D (ฟังก์ชันชุดเดียวกัน)
var players: Array[Dictionary] = [] # {name, color, tile, piece, stats: PlayerStats}
var colony_owner: Dictionary = {}   # id โคโลนี -> index ผู้เล่น (-1 = บอสยังยึดอยู่)
var bosses: Dictionary = {}         # id ช่อง -> ภาพบอส
var merchants: Array[Dictionary] = [] # {id, name, color, tile, node}
var dialogs: Dialogs
var equip_window: EquipWindow
var passive_window: PassiveWindow
var shop: StationShop
var current := 0
var round_no := 1
var phase := Phase.READY
var options: Dictionary = {}
var option_list: Array[int] = []
var selected := 0

var _dice: Array[Dice] = []
var _turn_label: Label
var _dice_label: Label
var _info_label: Label
var _message_label: Label
var _banner: Label
var _standings: RichTextLabel
var _roll_button: Button
var _equip_button: Button
var _passive_button: Button
var _hud: MapHud
var _rolled := 0


func _ready() -> void:
	randomize()
	board = SpaceBoard.new()
	add_child(board)
	board.build()
	if look == HD2DRenderer.Look.DIORAMA_3D:
		view = MapView3D.new()
	else:
		view = View2DMap.new()
	add_child(view)
	view.build(board, "wilds")
	if look == HD2DRenderer.Look.HD_2D:
		var hd := HD2DRenderer.new()
		add_child(hd)
		hd.attach(view, "forest")

	_setup_players()
	for id in board.colonies:
		colony_owner[id] = -1
		bosses[id] = view.add_enemy(id, board.colonies[id].boss)
	bosses[board.citadel_tile] = view.add_enemy(board.citadel_tile, SpaceBoard.FINAL_BOSS)
	for i in MERCHANTS.size():
		var m: Dictionary = MERCHANTS[i].duplicate()
		m.tile = board.merchant_spawns[i]
		m.node = view.add_merchant(m.color, m.name, m.tile)
		merchants.append(m)

	_build_ui()
	dialogs = Dialogs.new()
	add_child(dialogs)
	equip_window = EquipWindow.new()
	add_child(equip_window)
	passive_window = PassiveWindow.new()
	passive_window.can_reset = false # แผนที่นี้ไม่มีปราสาทให้รีเซ็ตต้น
	add_child(passive_window)
	shop = StationShop.new()
	add_child(shop)
	shop.setup(dialogs, equip_window)
	_start_turn()
	if not Campaign.players.is_empty():
		_message("Through the Waystone into the Deep Wilds! %s leads the way." % players[current].name)


## ผู้เล่นจากแผนที่ 1 (ถ้ามี) หรือสร้างใหม่ เริ่มที่สถานี HP เต็ม
func _setup_players() -> void:
	var source: Array = Campaign.players
	var count := source.size() if not source.is_empty() else player_count
	for i in count:
		var stats: PlayerStats
		var pname: String
		var color: Color
		if not source.is_empty():
			stats = source[i].stats
			pname = source[i].name
			color = source[i].color
		else:
			pname = PLAYER_NAMES[i]
			color = PLAYER_COLORS[i]
			stats = PlayerStats.new()
			stats.name = pname
			stats.change_job("Vanguard")
			stats.weapon = "Thorn Dagger"
			stats.armor = "Hide Jerkin"
			stats.items = ["Healing Moss", "Healing Moss"]
			stats.gold = START_GOLD
		stats.hp = stats.max_hp()
		var piece: Node = view.add_piece(i, color, board.start_tile)
		players.append({name = pname, color = color, tile = board.start_tile, piece = piece, stats = stats})
	current = clampi(Campaign.first, 0, players.size() - 1) if not source.is_empty() else 0


# ================================================================ ลำดับเทิร์น
func _start_turn() -> void:
	phase = Phase.READY
	var p := players[current]
	_turn_label.text = "Round %d - %s's turn" % [round_no, p.name]
	_turn_label.add_theme_color_override("font_color", p.color)
	_info_label.text = "Press Space or click Roll Dice  (E: equipment, P: passive)"
	_roll_button.disabled = false
	_equip_button.disabled = false
	_passive_button.disabled = false
	_hud.set_passive_points(p.stats.unspent_points())
	_refresh_standings()


func _roll() -> void:
	if phase != Phase.READY:
		return
	phase = Phase.ROLLING
	_roll_button.disabled = true
	_equip_button.disabled = true
	_passive_button.disabled = true
	_dice_label.text = "Rolling..."
	for d in _dice:
		d.roll()
	await _dice[-1].rolled
	var total := 0
	var parts := PackedStringArray()
	for d in _dice:
		total += d.value
		parts.append(str(d.value))
	_rolled = total
	_dice_label.text = "Rolled %s = %d" % [" + ".join(parts), total]

	options = board.reachable(players[current].tile, total, _walls(), _optional_stops())
	if options.is_empty():
		await _message("No route for %d steps. %s stays put." % [total, players[current].name])
		await _next_player()
		return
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
	view.clear_marks()
	view.hide_pointer()
	_info_label.text = ""
	var p := players[current]
	p.piece.play("walk")
	for i in range(1, path.size()):
		await view.step_piece(p.piece, current, path[i], STEP_TIME)
	p.piece.play("idle")
	p.tile = path[-1]
	_refresh_standings()
	await _land()


func _land() -> void:
	var p := players[current]
	var m := _merchant_at(p.tile)
	if not m.is_empty():
		await dialogs.message("The %s hails %s: \"Care to trade, traveler?\"" % [m.name, p.name])
		await shop.visit(p.stats, m.id)
		_refresh_standings()
	match board.types[p.tile]:
		"citadel":
			if await _final_battle(p):
				return
		"colony":
			await _visit_colony(p)
		"start":
			p.stats.hp = p.stats.max_hp()
			await _message("Old Camp: %s rests by the fire. HP fully restored." % p.name)
		"battle":
			var monster: String = TIER_MONSTERS[board.danger(p.tile)].pick_random()
			await dialogs.message("Battle tile! A %s attacks %s!" % [monster, p.name])
			await _battle(p, monster)
		"gold":
			var amount := randi_range(20, 50) + board.danger(p.tile) * 15
			p.stats.gold += amount
			await _message("%s found %d Gold in an abandoned satchel." % [p.name, amount])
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
			await _message("Random event: Nothing happening.")
	_refresh_standings()
	await _next_player()


# ================================================================ โคโลนี / บอส
func _visit_colony(p: Dictionary) -> void:
	var id: int = p.tile
	var info: Dictionary = board.colonies[id]
	var holder: int = colony_owner[id]
	var stats: PlayerStats = p.stats
	if holder == current:
		stats.hp = stats.max_hp()
		await _message("%s: \"Welcome back, %s!\" HP fully restored." % [info.name, p.name])
		return
	if holder >= 0:
		var lord: Dictionary = players[holder]
		var toll := mini(stats.gold, info.tax * TOLL_RATE)
		stats.gold -= toll
		lord.stats.gold += toll
		await dialogs.message("%s belongs to %s.\n%s pays a road toll of %d Gold." % [info.name, lord.name, p.name, toll])
		return
	var pick := await dialogs.choose("%s is held by the %s!\nDefeat it to free the village (+%dG tax every round).\nLv%d  HP %d/%d" % [info.name, info.boss, info.tax, stats.level, stats.hp, stats.max_hp()], ["Fight the boss", "Not yet"])
	if pick != 0:
		await _message("%s retreats to prepare..." % p.name)
		return
	var result := await _battle(p, info.boss)
	if result == "win":
		colony_owner[id] = current
		bosses[id].visible = false
		view.set_owner_color(id, p.color)
		var owned := _colonies_of(current)
		var note := ""
		if owned == SpaceBoard.REQUIRED_COLONIES:
			note = "\nThe thorns around the Hollow Throne part for %s!" % p.name
		await dialogs.message("%s freed %s! (%d villages owned)%s" % [p.name, info.name, owned, note])


## คืน true ถ้าเกมจบ (ชนะบอสใหญ่)
func _final_battle(p: Dictionary) -> bool:
	await dialogs.message("The %s rises from the Hollow Throne!" % SpaceBoard.FINAL_BOSS)
	var result := await _battle(p, SpaceBoard.FINAL_BOSS)
	if result != "win":
		return false
	bosses[board.citadel_tile].visible = false
	phase = Phase.OVER
	_info_label.text = ""
	_banner.text = "%s defeated the %s\nand lifted the curse on the Deep Wilds!\nPress R to play Map 2 again" % [p.name, SpaceBoard.FINAL_BOSS]
	_banner.add_theme_color_override("font_color", p.color)
	_banner.visible = true
	_refresh_standings()
	return true


func _colonies_of(i: int) -> int:
	var n := 0
	for id in colony_owner:
		if colony_owner[id] == i:
			n += 1
	return n


func _walls() -> Dictionary:
	if _colonies_of(current) >= SpaceBoard.REQUIRED_COLONIES:
		return {}
	return {board.citadel_tile: true}


func _optional_stops() -> Dictionary:
	var result := {}
	for id in board.colonies:
		result[id] = true
	for m in merchants:
		result[m.tile] = true
	return result


# ================================================================ ผลของช่อง
func _open_chest(p: Dictionary) -> void:
	var stats: PlayerStats = p.stats
	if randf() < 0.5:
		var gear: String = CHEST_GEAR.pick_random()
		if stats.add_gear(gear):
			await dialogs.message("Treasure chest! %s found a %s (%s).\nEquip it from the Equip window." % [p.name, gear, GameData.stat_text(gear)])
			return
	var amount := randi_range(80, 160)
	stats.gold += amount
	await dialogs.message("Treasure chest! %s found %d Gold." % [p.name, amount])


func _warp(p: Dictionary) -> void:
	var others: Array = board.warps.filter(func(t): return t != p.tile)
	var dest: int = others.pick_random()
	await _message("FAIRY RING! %s is whisked away through the mist..." % p.name)
	p.tile = dest
	await view.warp_piece(p.piece, current, dest)
	await _message("%s arrived %d steps from the Hollow Throne." % [p.name, board.dist_to_goal[dest]])


func _battle(p: Dictionary, monster: String) -> String:
	var result := await MapBattle.run(self, dialogs, p, monster)
	_refresh_standings()
	return result


# ================================================================ จบรอบ: ภาษี + ยานพ่อค้าย้ายที่
func _end_round() -> void:
	round_no += 1
	var lines := PackedStringArray()
	for i in players.size():
		var total := 0
		for id in colony_owner:
			if colony_owner[id] == i:
				total += board.colonies[id].tax
		if total > 0:
			players[i].stats.gold += total
			lines.append("%s +%dG" % [players[i].name, total])
	if not lines.is_empty():
		await _message("Village taxes: " + ", ".join(lines))
	await _move_merchants()


func _move_merchants() -> void:
	var taken := {}
	for m in merchants:
		taken[m.tile] = true
	var tweens: Array[Tween] = []
	for m in merchants:
		taken.erase(m.tile)
		var route := _merchant_route(m.tile, randi_range(3, 6), taken)
		taken[route[-1]] = true
		if route.size() < 2:
			continue
		m.tile = route[-1]
		tweens.append(view.move_merchant(m.node, route))
	_message_label.text = "The merchant carts move on..."
	_message_label.visible = true
	for tw in tweens:
		if tw.is_running():
			await tw.finished
	_message_label.visible = false


## เดินสุ่มไม่ย้อนทาง หลบโคโลนี/ป้อม/จุดเริ่ม และช่องที่ยานลำอื่นจอด
func _merchant_route(from: int, steps: int, taken: Dictionary) -> Array:
	var route := [from]
	var prev := -1
	var node := from
	for s in steps:
		var opts: Array = board.links[node].filter(func(n): return n != prev and board.types[n] in ["normal", "battle", "gold", "item", "event", "chest"])
		if opts.is_empty():
			break
		prev = node
		node = opts.pick_random()
		route.append(node)
	while route.size() > 1 and taken.has(route[-1]):
		route.pop_back()
	return route


func _merchant_at(tile: int) -> Dictionary:
	for m in merchants:
		if m.tile == tile:
			return m
	return {}


func _next_player() -> void:
	current = (current + 1) % players.size()
	if current == 0:
		await _end_round()
	_start_turn()


## หน้าต่าง Passive Tree ของผู้เล่นตาปัจจุบัน
func _open_passive() -> void:
	if phase != Phase.READY or equip_window.is_open() or passive_window.is_open() or dialogs.is_open():
		return
	phase = Phase.MOVING # กันทอยเต๋าระหว่างเปิดหน้าต่าง
	_roll_button.disabled = true
	_equip_button.disabled = true
	_passive_button.disabled = true
	await passive_window.open(players[current].stats)
	_start_turn()


func _open_equip() -> void:
	if phase != Phase.READY or equip_window.is_open() or dialogs.is_open():
		return
	phase = Phase.MOVING
	_roll_button.disabled = true
	_equip_button.disabled = true
	_passive_button.disabled = true
	await equip_window.open(players[current].stats)
	_start_turn()


# ================================================================ เลือกช่องปลายทาง
func _update_marks() -> void:
	view.clear_marks()
	var dest := option_list[selected]
	var path: Array = options[dest]
	for i in range(1, path.size() - 1):
		view.set_mark(path[i], SpaceBoard.Mark.PATH)
	for t in option_list:
		view.set_mark(t, SpaceBoard.Mark.DEST)
	view.set_mark(dest, SpaceBoard.Mark.SELECTED)
	view.show_pointer(dest)
	var steps := path.size() - 1
	var where := "%d steps to the Hollow Throne" % board.dist_to_goal[dest]
	var effects := PackedStringArray()
	var m := _merchant_at(dest)
	if not m.is_empty():
		effects.append("Merchant: %s" % m.name)
	match board.types[dest]:
		"citadel":
			where = "HOLLOW THRONE"
			effects.append("Final boss: %s!" % SpaceBoard.FINAL_BOSS)
		"colony":
			var info: Dictionary = board.colonies[dest]
			var holder: int = colony_owner[dest]
			where = info.name
			if holder < 0:
				effects.append("Boss: %s" % info.boss)
			elif holder == current:
				effects.append("Your village: full heal")
			else:
				effects.append("%s's village: toll %dG" % [players[holder].name, info.tax * TOLL_RATE])
		var t:
			if TILE_HINTS.has(t):
				effects.append(TILE_HINTS[t])
	var effect := "  [%s]" % " / ".join(effects) if not effects.is_empty() else ""
	var stop_note := "  (stop early: %d steps)" % steps if steps < _rolled else ""
	_info_label.text = "Option %d/%d: %s%s%s\n<-/-> or mouse to pick, Space/click to move" % [selected + 1, option_list.size(), where, effect, stop_note]


func _cycle(delta: int) -> void:
	selected = posmod(selected + delta, option_list.size())
	_update_marks()


func _unhandled_input(event: InputEvent) -> void:
	if dialogs.is_open() or equip_window.is_open() or passive_window.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_open_equip()
		elif event.keycode == KEY_P:
			_open_passive()
		elif event.keycode == KEY_M:
			view.overview = not view.overview
		elif event.keycode == KEY_R and phase == Phase.OVER:
			Campaign.players.clear() # เล่นใหม่ = ผู้เล่นเริ่มใหม่หมด
			get_tree().reload_current_scene()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view.zoom_step(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view.zoom_step(-1)
		elif event.button_index == MOUSE_BUTTON_LEFT and phase == Phase.CHOOSING:
			var i: int = view.pick(event.position, option_list)
			if i >= 0:
				selected = i
				_update_marks()
				_confirm()
	if event is InputEventMouseMotion and phase == Phase.CHOOSING:
		var i: int = view.pick(event.position, option_list)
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
	var choosing := phase == Phase.CHOOSING and not option_list.is_empty()
	view.update_camera(delta, players[current].piece, option_list[selected] if choosing else -1)


# ================================================================ ตัวช่วย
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
		var s: PlayerStats = p.stats
		lines.append("%s[color=#%s]%s[/color]  Lv%d  HP %d/%d  %dG  Villages %d/%d  -  %d to Throne" %[arrow, p.color.to_html(false), p.name, s.level, s.hp, s.max_hp(), s.gold, _colonies_of(i), SpaceBoard.REQUIRED_COLONIES, board.dist_to_goal[p.tile]])
	_standings.text = "\n".join(lines)


func _build_ui() -> void:
	var rows := PackedStringArray()
	for t in SpaceBoard.TYPE_NAMES:
		rows.append("[color=#%s]■[/color] %s" % [SpaceBoard.TYPE_COLORS[t].to_html(false), SpaceBoard.TYPE_NAMES[t]])
	rows.append("[color=#ffa040]▲[/color] Merchant cart")
	var hud := MapHud.new()
	_hud = hud
	add_child(hud)
	hud.build("MAP 2 - THE DEEP WILDS: free the villages, then face the Hollow King!", rows)
	_turn_label = hud.turn_label
	_dice_label = hud.dice_label
	_info_label = hud.info_label
	_message_label = hud.message_label
	_banner = hud.banner
	_standings = hud.standings
	_roll_button = hud.roll_button
	_equip_button = hud.equip_button
	_passive_button = hud.passive_button
	_dice = hud.dice
	_roll_button.pressed.connect(_roll)
	_equip_button.pressed.connect(_open_equip)
	_passive_button.pressed.connect(_open_passive)
