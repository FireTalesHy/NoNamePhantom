extends PanelBase
## Terminal : contrats (cartes générées par gang), messages, dossiers, carrière.

var tab := "contracts"
var sel_contract := ""
var sel_message := -1

func accent() -> Color: return UIKit.GOLD
func kicker() -> String: return "Terminal — Fondation Lumen"
func heading() -> String: return "Opérations"

func build() -> void:
	if sel_contract == "": sel_contract = Game.selected_contract
	var v := UIKit.vbox(14)
	fill(v)
	var tabs := UIKit.hbox(8)
	var defs := [["contracts", "Contrats"], ["messages", "Messages (%d)" % Game.unread_messages()], ["intel", "Dossiers (%d)" % Game.intel.size()], ["career", "Carrière"]]
	if Game.final_choice_ready():
		defs.push_front(["final", "⚠ Prioritaire"])
		if tab == "contracts" and not has_meta("seen_final"):
			tab = "final"
			set_meta("seen_final", true)
	for d in defs:
		var b := UIKit.button(d[1], func(): tab = d[0]; rebuild(), 170)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if d[0] == tab:
			b.add_theme_stylebox_override("normal", UIKit.flat_box(Color("2a2414"), UIKit.GOLD, 8))
			b.add_theme_color_override("font_color", UIKit.GOLD)
		tabs.add_child(b)
	v.add_child(tabs)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var inner: Control
	match tab:
		"contracts": inner = _contracts()
		"messages": inner = _messages()
		"intel": inner = _intel()
		"career": inner = _career()
		"final": inner = _final()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_child(inner)

func _contracts() -> Control:
	var row := UIKit.hbox(24)
	var list := UIKit.vbox(6)
	for gid in ["desperados", "syndicat", "gang"]:
		var g: Dictionary = DB.GANGS[gid]
		list.add_child(UIKit.spacer(4))
		list.add_child(UIKit.caps("%s — %s" % [g.name, g.full], g.color))
		for c in DB.CONTRACTS:
			if c.gang != gid: continue
			var unlocked := Game.story_done >= int(c.requires)
			var b := Button.new()
			UIKit.animate_button(b)
			b.pressed.connect(func(): Sfx.ui("tap", -8.0))
			b.custom_minimum_size = Vector2(0, 46)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var tag := "★ HISTOIRE" if int(c.story) >= 0 else "contrat"
			var best: String = Game.completed.get(c.id, "")
			b.text = "%s   %s   %s%s" % [c.name, "◆".repeat(int(c.difficulty)) + "◇".repeat(3 - int(c.difficulty)), tag, ("   ·   " + best) if best != "" else ""]
			if not unlocked:
				b.text = "%s — verrouillé (suite de l'histoire)" % c.name
				b.disabled = true
			if c.id == sel_contract:
				b.add_theme_stylebox_override("normal", UIKit.flat_box(Color("2a2414"), UIKit.GOLD, 8))
			if Game.is_story_next(c) and unlocked:
				b.add_theme_color_override("font_color", UIKit.GOLD)
			b.pressed.connect(func(): sel_contract = c.id; rebuild())
			list.add_child(b)
	var sc := PanelBase.scroll(list)
	sc.custom_minimum_size.x = 470
	row.add_child(sc)
	row.add_child(UIKit.expand(PanelBase.scroll(_dossier(Game.contract(sel_contract)))))
	return row

func _dossier(c: Dictionary) -> Control:
	var g: Dictionary = DB.GANGS[c.gang]
	var v := UIKit.vbox(10)
	var h := UIKit.hbox(20)
	var img := UIKit.icon(UIKit.sprite_path(g.thumb), Vector2(320, 240))
	h.add_child(img)
	var t := UIKit.vbox(6)
	t.add_child(UIKit.caps("%s · %s" % [g.name, g.full], g.color))
	t.add_child(UIKit.title(c.name, 40))
	t.add_child(UIKit.label(("Mission d'histoire n°%d" % (int(c.story) + 1)) if int(c.story) >= 0 else "Contrat annexe — nouvelle carte à chaque réussite", 15, UIKit.GOLD if int(c.story) >= 0 else UIKit.MUTED, true))
	t.add_child(UIKit.label("Difficulté : " + "◆".repeat(int(c.difficulty)) + "◇".repeat(3 - int(c.difficulty)), 16, UIKit.RED, true))
	var br := UIKit.para(c.brief, 17)
	br.custom_minimum_size.x = 360
	t.add_child(br)
	h.add_child(UIKit.expand(t))
	v.add_child(h)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 6)
	var rows := [
		["Objectif", DB.OBJECTIVES[c.objective].label],
		["Récompense", UIKit.money(int(c.reward))],
		["Bonus si jamais repéré", "+ " + UIKit.money(int(c.bonus))],
		["Bonus fantôme (aucune mort)", "+ " + UIKit.money(int(c.bonus) / 2)],
		["Pénalité par mort provoquée", "− " + UIKit.money(Scoring.KILL_PENALTY)],
		["Menaces", ", ".join(_roster(g))],
		["Surveillance", "Caméras de sécurité" if g.cameras else "Gardes, miradors"],
	]
	for r in rows:
		grid.add_child(UIKit.label(r[0], 16, UIKit.MUTED))
		var val := UIKit.label(r[1], 16, UIKit.INK, true)
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size.x = 380
		grid.add_child(val)
	v.add_child(grid)
	var best: String = Game.completed.get(c.id, "")
	if best != "": v.add_child(UIKit.label("Meilleure note : " + best, 16, UIKit.GOLD, true))
	v.add_child(UIKit.spacer(6))
	if Game.selected_contract == c.id:
		v.add_child(UIKit.label("✔ Contrat préparé — rendez-vous au garage pour partir.", 17, UIKit.GREEN, true))
	elif Game.story_done >= int(c.requires):
		v.add_child(UIKit.button("Préparer ce contrat", func():
			Game.selected_contract = c.id
			Game.save_game()
			rebuild(), 300))
	return v

func _roster(g: Dictionary) -> Array:
	var names := [DB.ENEMIES[g.boss].name]
	for r in g.roster:
		var n: String = DB.ENEMIES[r].name
		if not n in names: names.append(n)
	return names

func _messages() -> Control:
	var row := UIKit.hbox(24)
	var list := UIKit.vbox(6)
	var avail := []
	for i in DB.MESSAGES.size():
		if DB.MESSAGES[i].after <= Game.story_done: avail.append(i)
	avail.reverse()
	if sel_message < 0 and not avail.is_empty(): sel_message = avail[0]
	for i in avail:
		var m: Dictionary = DB.MESSAGES[i]
		var b := Button.new()
		UIKit.animate_button(b)
		b.pressed.connect(func(): Sfx.ui("tap", -8.0))
		b.custom_minimum_size = Vector2(0, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = ("●  " if not i in Game.read_messages else "    ") + m.title + "\n      " + m.from
		if i == sel_message: b.add_theme_stylebox_override("normal", UIKit.flat_box(Color("2a2414"), UIKit.GOLD, 8))
		b.pressed.connect(func(): sel_message = i; rebuild())
		list.add_child(b)
	var sc := PanelBase.scroll(list)
	sc.custom_minimum_size.x = 470
	row.add_child(sc)
	var v := UIKit.vbox(10)
	if sel_message >= 0:
		if not sel_message in Game.read_messages:
			Game.read_messages.append(sel_message)
			Game.save_game()
		var m: Dictionary = DB.MESSAGES[sel_message]
		v.add_child(UIKit.caps("De : " + m.from, UIKit.GOLD))
		v.add_child(UIKit.title(m.title, 34))
		v.add_child(UIKit.para(m.body, 19))
	row.add_child(UIKit.expand(PanelBase.scroll(v)))
	return row

func _intel() -> Control:
	var v := UIKit.vbox(16)
	if Game.intel.is_empty():
		v.add_child(UIKit.para("Aucun dossier. Fouillez les bâtiments pendant les missions : la vérité se cache dans les papiers des gangs.", 18, UIKit.MUTED))
	for id in Game.intel:
		var info: Dictionary = DB.INTEL[id]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UIKit.flat_box(UIKit.PANEL2, UIKit.LINE, 16))
		var b := UIKit.vbox(4)
		b.add_child(UIKit.caps("Trouvé pendant : " + Game.contract(id).name, UIKit.GOLD))
		b.add_child(UIKit.title(info.title, 26))
		b.add_child(UIKit.para(info.body, 18))
		p.add_child(b)
		v.add_child(p)
	return PanelBase.scroll(v)

func _career() -> Control:
	var c: Dictionary = Game.career
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 12)
	for r in [["Missions jouées", c.missions], ["Missions fantôme", c.ghost], ["Argent gagné", UIKit.money(c.money)],
			["Ennemis neutralisés", c.kos], ["Morts provoquées", c.kills], ["Fois repéré", c.detected],
			["Histoire", "%d / 3" % Game.story_done]]:
		grid.add_child(UIKit.label(r[0], 20, UIKit.MUTED))
		grid.add_child(UIKit.title(str(r[1]), 26))
	return grid

func _final() -> Control:
	var v := UIKit.vbox(14)
	var m: Dictionary = DB.MESSAGES[DB.MESSAGES.size() - 1]
	v.add_child(UIKit.caps("De : " + m.from, UIKit.RED))
	v.add_child(UIKit.title("Le serment", 44))
	v.add_child(UIKit.para(m.body, 20))
	v.add_child(UIKit.para("Vous avez les échantillons Aube-7, les registres du Parrain et la note du laboratoire. Il est temps de choisir.", 19, UIKit.GOLD))
	v.add_child(UIKit.button("Prendre la décision", func(): Game.goto("res://scenes/ending.tscn"), 320))
	return v
