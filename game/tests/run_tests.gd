extends SceneTree
## Tests de logique : godot --headless --path game -s tests/run_tests.gd

var failures := 0
var passed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("ÉCHEC : ", msg)

func _initialize() -> void:
	test_scripts_compile()
	test_scoring()
	test_mapgen()
	test_loadout()
	print("Tests : %d réussis, %d échoués" % [passed, failures])
	quit(1 if failures > 0 else 0)

## Chaque script du jeu doit se compiler (une erreur de syntaxe fait planter le jeu exporté).
func test_scripts_compile() -> void:
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d): dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			var sc: GDScript = load(d + "/" + f)
			check(sc != null and sc.can_instantiate(), "le script se compile : %s/%s" % [d, f])

func test_scoring() -> void:
	var base := {"success": true, "kills": 0, "kos": 2, "detections": 0, "alarms": 0, "enemies": 10, "loot": 300, "reward": 1000, "bonus": 600}
	var r: Dictionary = Scoring.evaluate(base)
	check(r.rating == "FANTÔME", "fantôme sans détection ni mort")
	check(r.total == 1000 + 600 + 300 + 300, "total fantôme = base + bonus + 50%% + butin (%d)" % r.total)
	var b2 := base.duplicate(); b2.kills = 2
	r = Scoring.evaluate(b2)
	check(r.rating == "OMBRE", "ombre : morts mais jamais repéré")
	check(r.penalty == 300, "pénalité 150 par mort")
	var b3 := base.duplicate(); b3.kills = 8; b3.detections = 3
	r = Scoring.evaluate(b3)
	check(r.rating == "BOUCHER", "boucher au-delà de 70 %% de morts")
	check(r.stealth_bonus == 0, "pas de bonus si repéré")
	var b4 := base.duplicate(); b4.success = false
	r = Scoring.evaluate(b4)
	check(r.total == 0 and r.rating == "ÉCHEC", "échec : rien")
	var b5 := base.duplicate(); b5.kills = 20; b5.detections = 1; b5.reward = 100; b5.loot = 0; b5.bonus = 0
	check(Scoring.evaluate(b5).total == 0, "total jamais négatif")

func test_mapgen() -> void:
	for c in DB.CONTRACTS:
		var t0 := Time.get_ticks_msec()
		var m: Dictionary = MapGen.generate(c.gang, c.seed, c.objective, c.difficulty)
		var ms := Time.get_ticks_msec() - t0
		check(ms < 3000, "%s généré en %d ms" % [c.id, ms])
		check(m.objectives.size() == DB.OBJECTIVES[c.objective].count, "%s : %d objectifs" % [c.id, m.objectives.size()])
		check(m.enemies.size() >= 7, "%s : %d ennemis" % [c.id, m.enemies.size()])
		check(m.props.size() > 40, "%s : %d décors" % [c.id, m.props.size()])
		var boss: Array = m.enemies.filter(func(e): return DB.ENEMIES[e.type].get("boss", false))
		check(boss.size() == 1, "%s : un boss" % c.id)
		# Aucun ennemi ni objectif à l'intérieur d'un décor solide.
		var rects: Array = MapGen.solid_rects(m)
		for e in m.enemies:
			check(not _inside(Vector2(e.x, e.y), rects), "%s : ennemi %s hors décor" % [c.id, e.type])
		for o in m.objectives:
			check(not _inside(Vector2(o.x, o.y), rects), "%s : objectif hors décor" % c.id)
		var spawn: Vector2 = Vector2(m.spawn[0], m.spawn[1])
		for e in m.enemies:
			check(spawn.distance_to(Vector2(e.x, e.y)) > 400, "%s : ennemi loin de l'insertion" % c.id)
		if c.gang == "syndicat":
			check(m.cameras.size() > 0, "%s : caméras" % c.id)
		# Déterminisme.
		var m2: Dictionary = MapGen.generate(c.gang, c.seed, c.objective, c.difficulty)
		check(JSON.stringify(m) == JSON.stringify(m2), "%s : même graine, même carte" % c.id)
	var a: Dictionary = MapGen.generate("desperados", 1, "crates", 1)
	var b: Dictionary = MapGen.generate("desperados", 2, "crates", 1)
	check(JSON.stringify(a.props) != JSON.stringify(b.props), "graines différentes, cartes différentes")
	# Robustesse : beaucoup de graines aléatoires.
	for s in range(100, 130):
		for g in ["desperados", "syndicat", "gang"]:
			var m: Dictionary = MapGen.generate(g, s, "crates", 2)
			check(m.objectives.size() == 3, "%s/%d : objectifs complets (%d)" % [g, s, m.objectives.size()])
			check(m.enemies.size() >= 7, "%s/%d : ennemis (%d)" % [g, s, m.enemies.size()])

func _inside(p: Vector2, rects: Array) -> bool:
	for r in rects:
		if r.has_point(p): return true
	return false

func test_loadout() -> void:
	var g = load("res://scripts/autoload/game.gd").new()
	g.persist = false
	g.new_game()
	g.money = 99999
	check(g.equip("ak") != "", "équiper non possédé refusé")
	check(g.buy("sniper") != "", "objet verrouillé refusé")
	g.story_done = 2
	check(g.buy("sil_large") == "", "achat gros silencieux")
	check(g.equip("sil_large") == "", "gros silencieux sur M4")
	check(g.equipped.sil_primary == "sil_large", "monté sur la principale")
	g.buy("ak"); g.equip("ak")
	check(g.equipped.sil_primary == "", "silencieux retiré en passant à l'AK")
	g.buy("sil_small")
	check(g.equip("sil_small") == "" and g.equipped.sil_secondary == "sil_small", "petit silencieux sur le pistolet")
	g.buy("boots"); g.buy("vest"); g.buy("hack")
	var s0: Dictionary = g.stats()
	g.equip("boots")
	check(g.stats().stealth > s0.stealth and g.stats().speed < s0.speed, "bottes : + discrétion, - mobilité")
	g.equip("vest")
	check(g.equip("hack") != "", "2 équipements maximum")
	g.free()
