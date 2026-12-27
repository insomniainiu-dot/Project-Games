extends SceneTree
## Simulation การต่อสู้ของยาน: เลเวลชิ้นส่วน × ศัตรู × อาชีพ → % ชนะ / ตัวถังที่เหลือ / จำนวนรอบ
##   Godot --headless --path . --script res://tools/space_simulate.gd [-- ครั้งต่อช่อง seed]

const BUILDS := {"new": {"missile": 0}, "Lv 2": {"missile": 1}, "Lv 3": {"missile": 2}, "Lv 4": {"missile": 4}, "Lv 5": {"missile": 5}}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var per := int(args[0]) if args.size() > 0 else 200
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[1]) if args.size() > 1 else 1
	var jobs: Array = GameData.JOBS.keys()
	print("win%% / hull left / rounds, %d battles per cell, jobs mixed, 1 repair kit" % (per * jobs.size()))
	print("%-8s" % "ship" + "".join(SpaceData.ENEMIES.keys().map(func(e: String) -> String: return "%-19s" % e)))
	var by_job := {}
	var level := 0
	for b: String in BUILDS:
		level += 1
		var line := "%-8s" % b
		for e: String in SpaceData.ENEMIES:
			var wins := 0
			var left := 0.0
			var rounds := 0
			for i in per * jobs.size():
				var ship := ShipState.new()
				for p: String in ship.levels:
					ship.levels[p] = BUILDS[b].get(p, level)
				ship.hull = ship.max_hull()
				var who := PlayerStats.new()
				who.job = jobs[i % jobs.size()]
				var s := ShipBattle.create(ship.battle_config(who, e, rng.randi()))
				while s.result == "":
					s = ShipBattle.apply(s, ShipAi.choose(s)).state
				rounds += s.round
				if s.result == "win":
					wins += 1
					left += float(s.units[0].hull) / s.units[0].max_hull
				if level == 3 and e == "The Red Regent":
					by_job[who.job] = by_job.get(who.job, 0) + int(s.result == "win")
			var n := per * jobs.size()
			line += "%-19s" % ("%3d%% %3d%% %4.1f" % [wins * 100 / n, roundi(left * 100 / maxi(1, wins)), rounds / float(n)])
		print(line)
	print("boss wins at Lv 3 by job: ", by_job.keys().map(func(j: String) -> String: return "%s %d%%" % [j, by_job[j] * 100 / per]))
	quit()
