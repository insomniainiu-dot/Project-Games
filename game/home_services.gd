class_name HomeServices
extends RefCounted
## บริการของบ้าน (ยานแม่ / สะพานเดินเรือ): พัก เปลี่ยนอาชีพ ล้าง Passive + กิจกรรมประจำวันในโถงยาน
##   await services.rest(player)
##   var got := HomeServices.claim_supplies(player, day, rng)     ("" = วันนี้รับไปแล้ว)
## ของที่ทำได้จำกัดต่อวันจดไว้ที่ PlayerStats.hall = {"ชื่อ": [วัน, จำนวนครั้ง]} (เซฟไปด้วย)

const BETS := [10, 25, 50]
const BETS_PER_DAY := 3
const SPAR_EXP := 0.5 # EXP จากการชนะห้องจำลองครั้งแรกของวัน (เท่าของ EXP จริง)
const SUPPLIES := ["Medkit", "Medkit", "Medkit", "Smoke Bomb", "Stim Shot", "Armor Gel"]

## คำพูดลูกเรือ: คำแนะนำที่ตรงกับกติกาจริง วนไปเรื่อย ๆ
const TALK := {
	"Vanguard": ["Guard halves the next hit and gives you a Focus. Use it when you're out of options.",
		"Block runs on ARM, but against tech attacks it runs on TEC. Watch what they ready before you pick.",
		"Hold the line at the towns. Every one we free pays us Gold each day."],
	"Marksman": ["A rifle shot that passes every check goes straight through armor.",
		"Dodge is all or nothing. Pass and nothing lands. Fail and it hurts half again as much.",
		"Each Focus you spend adds to every check of that move. Save it for the ones with many checks."],
	"Psion": ["Each job keeps its own passive tree. Change freely, nothing you learned is lost.",
		"Mind Spike burns the target when every check passes. Let the fire do the work.",
		"Fatigue clouds your Focus at the start of a fight. The med pod clears it."],
	"Engineer": ["A drone keeps firing for three turns. Five, if you deploy it without a single failed check.",
		"Taking a piece of gear past its limits? Carry a Phase Stabilizer. A failed overclock won't cost you a level.",
		"The simulator can't hurt you. Try a new weapon there before you trust it outside."],
	"Infiltrator": ["Twin Shiv lifts credits off the target when both checks pass. Easy money.",
		"Keep a Smoke Bomb in the bag. It always gets you out.",
		"House rules: two dice each, high total takes the pot, a tie pays back."],
	"Onyx": ["Overload Shot stuns when all three checks pass. They lose a turn. You don't.",
		"Rifles and pistols check SPD, not ATK. Travel light and more of your shots land.",
		"In a ship fight, break the engines first. They can't evade, and you can always leave."],
	"Argent": ["Orbit Blade runs on TEC, but it cuts with ATK. Pass all three checks and it comes back for a second cut.",
		"The ring steers the blade. Give it a plain blade or a heavy one, it won't carry a rifle.",
		"My armor is thin. I Guard when I run low on Focus, then finish it on the next turn."],
}

var _state: GameState
var _dialogs: Dialogs
var _said := {}


func _init(state: GameState, dialogs: Dialogs) -> void:
	_state = state
	_dialogs = dialogs


# ================================================================ บริการเดิมของปราสาท
func rest(player: PlayerStats) -> void:
	player.hp = player.max_hp()
	player.fatigue = 0
	_state.notify()
	await _dialogs.message("You rest well. HP fully restored, fatigue gone!")


func change_job(player: PlayerStats) -> void:
	var jobs: Array = GameData.JOBS.keys()
	var labels: Array = []
	for j in jobs:
		labels.append("%s - %s%s" % [j, GameData.JOBS[j].desc, "  (current)" if j == player.job else ""])
	labels.append("Back")
	var pick := await _dialogs.choose("Choose a job. (Level is kept. Each job keeps its own Passive Tree.)", labels)
	if pick < jobs.size() and jobs[pick] != player.job:
		player.change_job(jobs[pick])
		_state.notify()
		var pts := player.unspent_points()
		await _dialogs.message("You are now a %s!%s" % [player.job, "\nYou have %d Passive Point%s to spend." % [pts, "" if pts == 1 else "s"] if pts > 0 else ""])


static func reset_label(player: PlayerStats) -> String:
	var cost := player.reset_cost()
	return "Reset Passive Tree (%s)" % ("free" if cost == 0 else "%d Gold" % cost)


func reset_tree(player: PlayerStats) -> void:
	var cost := player.reset_cost()
	if player.allocated().is_empty():
		await _dialogs.message("Your %s tree is already empty." % player.job)
	elif player.gold < cost:
		await _dialogs.message("You need %d Gold to reset (free until Lv %d)." % [cost, GameData.FREE_RESET_LEVEL])
	else:
		var yes := await _dialogs.choose("Refund every %s passive node%s" % [player.job, " for %d Gold?" % cost if cost > 0 else "?"], ["Reset", "Cancel"])
		if yes == 0:
			player.gold -= cost
			var n := player.reset_tree()
			_state.notify()
			await _dialogs.message("Refunded %d point%s. Spend them with the Passive button." % [n, "" if n == 1 else "s"])


# ================================================================ กิจกรรมประจำวัน (ตรรกะล้วน ทดสอบได้)
static func used_today(player: PlayerStats, key: String, day: int) -> int:
	var rec: Array = player.hall.get(key, [0, 0])
	return int(rec[1]) if int(rec[0]) == day else 0


static func mark_used(player: PlayerStats, key: String, day: int) -> void:
	player.hall[key] = [day, used_today(player, key, day) + 1]


## เสบียงวันละครั้ง คืนข้อความ ("" = วันนี้รับไปแล้ว) กระเป๋าเต็ม = ได้เงินแทน
static func claim_supplies(player: PlayerStats, day: int, rng: RandomNumberGenerator) -> String:
	if used_today(player, "supply", day) > 0:
		return ""
	mark_used(player, "supply", day)
	var item: String = SUPPLIES[rng.randi_range(0, SUPPLIES.size() - 1)]
	if player.add_item(item):
		return "You found a %s." % item
	var gold := rng.randi_range(10, 20)
	player.gold += gold
	return "Your bag is full, so you trade the spares for %d Gold." % gold


## คิดผลเดิมพัน (แต้มมากกว่าได้เงินเท่าที่ลง เท่ากันคืนเงิน) คืนเงินที่เปลี่ยนไป
static func settle_bet(player: PlayerStats, day: int, bet: int, you: int, them: int) -> int:
	mark_used(player, "dice", day)
	var change := bet * signi(you - them)
	player.gold += change
	return change


## EXP ที่ได้จากการชนะห้องจำลอง (ครั้งแรกของวันเท่านั้น)
static func spar_reward(player: PlayerStats, day: int, monster_id: String) -> int:
	if used_today(player, "spar", day) > 0:
		return 0
	mark_used(player, "spar", day)
	return maxi(1, roundi(float(GameData.MONSTERS[monster_id].exp) * SPAR_EXP))


## ประโยคถัดไปของลูกเรือ (เรื่องด่วนของผู้เล่นมาก่อน)
func line_of(job: String, player: PlayerStats) -> String:
	if player.hp < player.max_hp() * 0.4 and not _said.has("hurt"):
		_said["hurt"] = true
		return "You're bleeding on the deck. Go use the med pod."
	if player.unspent_points() > 0 and not _said.has("points"):
		_said["points"] = true
		return "You have passive points to spend. The orb on the left can help with that."
	var n: int = _said.get(job, 0)
	_said[job] = n + 1
	return TALK[job][n % TALK[job].size()]
