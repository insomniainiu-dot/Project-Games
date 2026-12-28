extends SceneTree
## โอกาสชนะศัตรูบนดาว (HP เต็ม อุปกรณ์เริ่มต้น + Medkit 2) ทุกอาชีพ × เลเวล พร้อมตัวคูณของดาว
##   Godot --headless --path . --script res://tools/planet_simulate.gd -- 150 [ดาว] [boss]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var per := int(args[0]) if args.size() > 0 else 150
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for planet: String in PlanetData.PLANETS:
		if args.size() > 1 and args[1] != planet:
			continue
		var foes := {} # ชื่อ -> เป็นมินิบอสไหม
		for f: String in PlanetData.PLANETS[planet].foes:
			foes[f] = false
		for id: String in PlanetData.cases(planet):
			var c := PlanetData.case_data(id)
			if c.kind == "boss":
				foes[c.foe] = true
		for f: String in foes:
			if args.has("boss") and not foes[f]:
				continue
			var line := "%-10s %-16s%s" % [planet, f, " (boss)" if foes[f] else "       "]
			for lv in [1, 3, 5, 8]:
				var low := 1.0
				var sum := 0.0
				var hp := 0.0
				for job: String in GameData.JOBS:
					var wins := 0
					for i in per:
						var p := PlayerStats.new()
						p.change_job(job)
						for l in range(1, lv):
							p.gain_exp(GameData.EXP_TO_LEVEL * l)
						p.hp = p.max_hp()
						var s := CCBattle.create_battle(CCBridge.config(p, f, rng.randi(), {"scale": PlanetData.fight_scale(planet, lv, foes[f])}))
						while s.result == "":
							s = CCBattle.apply_action(s, CCAi.choose(s)).state
						if s.result == "win":
							wins += 1
							hp += float(s.units[0].hp) / s.units[0].max_hp
					low = minf(low, wins / float(per))
					sum += wins
				line += "   Lv%d %3d%% (min %3d%%, HP %2d%%)" % [lv, roundi(100.0 * sum / per / GameData.JOBS.size()), roundi(low * 100), roundi(100.0 * hp / maxf(sum, 1.0))]
			print(line)
	quit()
