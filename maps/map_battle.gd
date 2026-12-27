class_name MapBattle
## การต่อสู้ในแผนที่ 1/2: ใช้ระบบช่องเช็ค (หน้าจอที่แสดง stats) ตัวเดียวกับกระดานหลัก

const LOSE_GOLD_RATIO := 0.3 # แพ้ = เสียเงินเท่านี้ และ HP เหลือครึ่ง
const PLACE := "ship:garden" # ฉากหลังตอนสู้: มีต้นไม้ ใกล้เคียงป่าที่สุดที่มีตอนนี้ (ดู BattleStage)


## สู้จนจบ แจกรางวัล/บทลงโทษ แล้วคืนผล "win" / "lose" / "run"
static func run(parent: Node, dialogs: Dialogs, player: Dictionary, monster: String) -> String:
	var stats: PlayerStats = player.stats
	var ui := CCBattleUI.new()
	ui.place = PLACE
	parent.add_child(ui)
	var final: Dictionary = await ui.start(CCBridge.config(stats, monster, randi()))
	ui.queue_free()
	CCBridge.apply_result(stats, final)
	match final.result:
		"win":
			var m: Dictionary = GameData.MONSTERS[monster]
			var gold := roundi(m.gold * stats.gold_mult())
			stats.gold += gold
			var text := "Victory! %s got %d EXP and %d Gold." % [player.name, m.exp, gold]
			var ups := stats.gain_exp(m.exp)
			if ups > 0:
				text += "\nLEVEL UP! Now Lv %d." % stats.level
				text += "\n+%d Passive Point%s! Press Passive on your turn to spend." % [ups, "" if ups == 1 else "s"]
			await dialogs.message(text)
		"lose":
			var lost := roundi(stats.gold * LOSE_GOLD_RATIO)
			stats.gold -= lost
			stats.hp = maxi(1, int(stats.max_hp() / 2.0))
			await dialogs.message("%s was defeated... (lost %d Gold, HP halved)" % [player.name, lost])
	return final.result
