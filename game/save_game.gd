class_name SaveGame
## เซฟ / โหลดเกม (JSON ที่ user://save.json)
## เก็บ: วัน + PlayerStats ทุกค่า + ข้อมูล Rare/Epic ที่ผู้เล่นถืออยู่ (ItemDB instance ใช้ id เดิม)
## เซฟอัตโนมัติตอนจบวัน (TurnManager) · เปิดเกมถ้ามีเซฟจะถาม Continue / New Game (main.gd)

const PATH := "user://save.json"
const VERSION := 4 ## v2: ฝ่าย / อีเวนต์ (karma, renown, scrip, fatigue, ...) — โหลด v1 ได้ (ใช้ค่าเริ่มต้น)
                   ## v3: กระดาน 90 ช่องในยาน — เซฟเก่าย้ายพิกัดเมือง + ผู้เล่นกลับโรงจอด (_migrate_board)
                   ## v4: มี 2 ด่าน (player.stage) — เซฟเก่าอยู่ด่านทะเลทรายที่ช่องเดิม

## พิกัดเมืองกระดานเก่า (30 ช่อง) -> ใหม่ (90 ช่อง)
const OLD_TOWNS := {Vector2i(-2, 2): Vector2i(-1, 5), Vector2i(8, 2): Vector2i(18, 5)}
const MIN_VERSION := 1


static func has_save(path := PATH) -> bool:
	return FileAccess.file_exists(path)


## state → Dictionary (ส่งเข้า JSON ได้ตรง ๆ)
static func to_dict(state: GameState) -> Dictionary:
	var p := state.player
	var instances := {}
	for id in p.all_gear():
		if ItemDB.is_instance(id):
			instances[id] = ItemDB.record(id)
	return {"version": VERSION, "day": state.day, "board_seed": state.board_seed, "player": p.to_dict(), "ship": state.ship.to_dict(), "items": instances}


## เขียนทับ state ด้วยข้อมูลเซฟ (แก้ในที่ ไม่สร้าง object ใหม่ — ระบบอื่นถือ reference ไว้อยู่)
static func apply(state: GameState, data: Dictionary) -> bool:
	var v := int(data.get("version", 0))
	if v < MIN_VERSION or v > VERSION or not data.has("player"):
		return false
	var items: Dictionary = data.get("items", {})
	for id in items:
		ItemDB.restore(id, items[id])
	state.day = int(data.get("day", 1))
	state.board_seed = int(data.get("board_seed", 0)) # เซฟก่อนมีการสุ่ม: ร้านและบอสอยู่ที่เดิม
	state.player.from_dict(data.player)
	state.ship.from_dict(data.get("ship", {})) # เซฟก่อนมีแผนที่อวกาศ: ได้ยานใหม่
	if v < 3:
		_migrate_board(state.player)
	if not Board.layout(state.player.stage).has(state.player.tile): # ผังเปลี่ยนไปแล้ว: กลับจุดเริ่ม ไม่ให้ค้างนอกกระดาน
		state.player.go_to_start()
	return true


## เซฟก่อน v3 ใช้กระดาน 30 ช่อง: ย้ายเมืองที่ยึดไว้ไปพิกัดใหม่ ผู้เล่นกลับโรงจอด ล้างเส้นทางถอย
static func _migrate_board(p: PlayerStats) -> void:
	var towns: Array[Vector2i] = []
	for t in p.towns:
		var nt: Vector2i = OLD_TOWNS.get(t, t)
		if GameData.TOWNS.has(nt) and not towns.has(nt):
			towns.append(nt)
	p.towns = towns
	p.tile = Board.CASTLE_TILE
	p.came_from = Board.NO_TILE
	p.trail.clear()


static func save(state: GameState, path := PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveGame: can't write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(to_dict(state), "\t"))
	return true


## โหลดเข้า state (false = ไม่มีไฟล์ / ไฟล์เสีย / คนละเวอร์ชัน — state ไม่ถูกแตะ)
static func load_into(state: GameState, path := PATH) -> bool:
	if not has_save(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("SaveGame: %s is not valid JSON" % path)
		return false
	return apply(state, data)


## วันที่ในเซฟ (แสดงในปุ่ม Continue) — 0 = อ่านไม่ได้
static func saved_day(path := PATH) -> int:
	return _peek("day", path)


## board_seed ในเซฟ (main.gd สร้างกระดานของเซฟไว้ก่อนถาม Continue) — 0 = ตำแหน่งตั้งต้น
static func saved_board_seed(path := PATH) -> int:
	return _peek("board_seed", path)


static func _peek(key: String, path: String) -> int:
	if not has_save(path):
		return 0
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return int(data.get(key, 0)) if typeof(data) == TYPE_DICTIONARY else 0


static func delete(path := PATH) -> void:
	if has_save(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
