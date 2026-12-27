class_name WreckVisit
extends RoomVisit
## เดินสำรวจซากยาน The Quiet Star: หาแบตเตอรี่ -> เปิดไฟ -> หยิบแกนข้อมูล -> ออกทางแอร์ล็อก
## แบตเตอรี่ซ่อนอยู่ 1 ใน 3 จุด (สุ่มทุกครั้ง สมุดบันทึกใบ้ให้) อีกสองจุดมีของเล็ก ๆ น้อย ๆ
##   var v := WreckVisit.new();  root.add_child(v);  var got := await v.run(state, dialogs)  ->  {"core": bool, "took": bool}
## ฉากอยู่ที่ world/wreck_hall.gd

const INFO := { # ไอคอน ชื่อสั้น รายละเอียดเมื่อชี้
	"airlock": ["travel", "Airlock", "Go back to your ship. (Esc)"],
	"log": ["log", "Purser's log", "The screen is dead, but the guest book is open."],
	"bags": ["bag", "Luggage", "Search the bags."],
	"bar": ["bag", "Bar", "Search behind the counter."],
	"pod": ["bag", "Open pod", "Search the empty sleep pod."],
	"breaker": ["energy", "Breaker", "Needs a power cell."],
	"core": ["module", "Data core", "The ship's memory. Still glowing."],
}
const SPOTS := ["bags", "bar", "pod"]
const HINTS := {"bags": "under the red suitcase, with the luggage", "bar": "behind the bar, where nobody looks sober", "pod": "in my own sleep pod. I won't need it"}
const FOUND := {"bags": "You dig through forty-year-old holiday clothes.", "bar": "You reach behind the bottles.", "pod": "The blanket is still folded back. Nobody ever climbed in."}

var _state: GameState
var _hall: WreckHall
var _goal: Label
var _cell_at := ""
var _has_cell := false
var _powered := false
var _core := false
var _took := false


func _init() -> void:
	super()
	layer = 4 # ทับแผนที่อวกาศ (3) แต่ใต้กล่องข้อความ (5)
	_exit = "airlock"


func run(state: GameState, dialogs: Dialogs) -> Dictionary:
	_state = state
	_dialogs = dialogs
	_cell_at = SPOTS.pick_random()
	await _enter(_build)
	await closed
	_busy = true
	await _fade(1.0)
	queue_free()
	return {"core": _core, "took": _took}


func _build() -> void:
	_hall = WreckHall.new()
	_show(_hall, "THE QUIET STAR")
	_hall.build(_state.player.job)
	_build_marks()
	_goal = UiKit.label(15, Color(0.93, 0.9, 0.82), "")
	_goal.position = Vector2(16, 62)
	add_child(_goal)
	_aim()


func _aim() -> void:
	_goal.text = "Go back to the airlock" if _core else "Take the data core" if _powered else "Put the power cell in the breaker" if _has_cell else "Find a power cell"


func _info(id: String) -> Array:
	return INFO[id]


func _use(id: String) -> void:
	if _busy:
		return
	_busy = true
	_hall.stop()
	_place_marks("")
	if id == "airlock":
		if _core or await _dialogs.choose("Leave without the data core?", ["Leave", "Keep looking"]) == 0:
			closed.emit()
			return
	elif id in SPOTS:
		await _search(id)
	else:
		await call("_use_" + id)
	_aim()
	await get_tree().create_timer(0.12).timeout # กันปุ่มที่เพิ่งกดปิดกล่องข้อความมาเปิดซ้ำ
	_busy = false


func _search(id: String) -> void:
	_hall.used[id] = true
	_took = true
	var text: String = FOUND[id] + "\n"
	if id == _cell_at:
		_has_cell = true
		await _dialogs.message(text + "Found a POWER CELL. It's still warm.")
		return
	match randi_range(0, 2):
		0:
			text += "Found %d Salvage." % _state.ship.add_scrap(randi_range(3, 6))
		1 when _state.ship.kits < SpaceData.KITS_MAX:
			_state.ship.kits += 1
			text += "Found a repair kit."
		_:
			var gold := randi_range(15, 35)
			_state.player.gold += gold
			text += "Found %d Gold." % gold
	await _dialogs.message(text)


func _use_log() -> void:
	await _dialogs.message("\"Day 9. The lights are gone and the guests are asleep. I left the beacon on.\nIf you came because of it: the last power cell is %s.\nPlease take our data core home.\"\n- Odell, purser" % HINTS[_cell_at])


func _use_breaker() -> void:
	if not _has_cell:
		await _dialogs.message("The breaker is dead. One socket is empty: it needs a power cell.")
		return
	_hall.used["breaker"] = true
	_powered = true
	await _hall.power_up()


func _use_core() -> void:
	_core = true
	_took = true
	_hall.used["core"] = true
	await _hall.take_core()
	await _dialogs.message("You lift the data core out.\nAfter forty years, the beacon stops blinking.")
