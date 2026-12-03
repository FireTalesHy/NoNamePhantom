extends PanelBase
## Armurerie (armes, silencieux) et établi (équipements).

var selected := ""
var message := ""

func accent() -> Color: return UIKit.BLUE
func kicker() -> String: return "Hangar"
func heading() -> String: return "Armurerie" if mode == "armory" else "Établi"

func _ids() -> Array:
	var slots := ["primary", "secondary", "melee", "silencer"] if mode == "armory" else ["gear"]
	return DB.ITEM_ORDER.filter(func(id): return Game.item(id).slot in slots)

func build() -> void:
	if selected == "" or not selected in _ids():
		selected = Game.equipped.primary if mode == "armory" else _ids()[0]
	var row := UIKit.hbox(22)
	fill(row)
	# Colonne 1 : liste.
	var list := UIKit.vbox(6)
	list.custom_minimum_size.x = 330
	var last_slot := ""
	var first_btn: Button = null
	for id in _ids():
		var it := Game.item(id)
		if it.slot != last_slot:
			last_slot = it.slot
			var names := {"primary": "Armes principales", "secondary": "Armes secondaires", "melee": "Corps à corps", "silencer": "Silencieux", "gear": "Équipements (2 actifs max.)"}
			list.add_child(UIKit.spacer(4))
			list.add_child(UIKit.caps(names[it.slot]))
		var b := Button.new()
		UIKit.animate_button(b)
		b.pressed.connect(func(): Sfx.ui("tap", -8.0))
		b.custom_minimum_size = Vector2(0, 50)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var status := ""
		if Game.is_equipped(id): status = "ÉQUIPÉ"
		elif id in Game.owned: status = "possédé"
		elif not Game.is_unlocked(id): status = "verrouillé"
		else: status = UIKit.money(int(it.price))
		b.text = "%s   ·   %s" % [it.name, status]
		if it.icon != "":
			b.icon = load(UIKit.sprite_path(it.icon))
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 64)
		if id == selected:
			b.add_theme_stylebox_override("normal", UIKit.flat_box(Color("26303a"), UIKit.BLUE, 8))
			first_btn = b
		if Game.is_equipped(id): b.add_theme_color_override("font_color", UIKit.BLUE)
		elif not Game.is_unlocked(id): b.add_theme_color_override("font_color", UIKit.MUTED)
		b.pressed.connect(func(): selected = id; message = ""; rebuild())
		b.focus_entered.connect(func(): if selected != id: selected = id; message = ""; rebuild.call_deferred())
		list.add_child(b)
	row.add_child(PanelBase.scroll(list))
	list.get_parent().custom_minimum_size.x = 350
	if first_btn: first_btn.grab_focus.call_deferred()
	# Colonne 2 : détail.
	row.add_child(UIKit.expand(_detail()))
	# Colonne 3 : chargement.
	row.add_child(_loadout())

func _detail() -> Control:
	var it := Game.item(selected)
	var v := UIKit.vbox(10)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UIKit.flat_box(Color("e6e0d2"), Color.TRANSPARENT, 10))
	plate.custom_minimum_size = Vector2(0, 170)
	if it.icon != "":
		plate.add_child(UIKit.icon(UIKit.sprite_path(it.icon), Vector2(0, 150)))
	else:
		var gear_l := UIKit.title(it.name.to_upper(), 30, Color("2a2f36"))
		gear_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gear_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plate.add_child(gear_l)
	v.add_child(plate)
	v.add_child(UIKit.title(it.name, 32))
	if it.has("weapon") and int(it.weapon.mag) > 0:
		var w: Dictionary = it.weapon
		var wrow := UIKit.hbox(24)
		for pair in [["Dégâts", str(w.damage)], ["Cadence", "%d/min" % int(60.0 / float(w.rate))], ["Chargeur", str(w.mag)],
				["Portée", "%d m" % int(float(w.range) / 20.0)], ["Bruit", "%d m" % int(float(w.noise) / 20.0)]]:
			var c := UIKit.vbox(0)
			c.add_child(UIKit.caps(pair[0]))
			c.add_child(UIKit.label(pair[1], 20, UIKit.INK, true))
			wrow.add_child(c)
		v.add_child(wrow)
	if it.has("fits"):
		v.add_child(UIKit.label("Compatible : " + ", ".join(it.fits.map(func(f): return Game.item(f).name)), 15, UIKit.MUTED))
	v.add_child(UIKit.caps("Effet sur votre profil"))
	var cur := Game.stats()
	var prev := Game.preview_stats(selected)
	for k in DB.STAT_LABELS:
		v.add_child(UIKit.stat_bar(DB.STAT_LABELS[k], cur[k], prev[k]))
	var pc := UIKit.hbox(30)
	var pros := UIKit.vbox(2)
	pros.add_child(UIKit.caps("Avantages", UIKit.GREEN))
	for p in it.pros: pros.add_child(UIKit.label("+  " + p, 16))
	var cons := UIKit.vbox(2)
	cons.add_child(UIKit.caps("Inconvénients", UIKit.RED))
	for p in it.cons: cons.add_child(UIKit.label("−  " + p, 16))
	pc.add_child(UIKit.expand(pros))
	pc.add_child(UIKit.expand(cons))
	v.add_child(pc)
	v.add_child(UIKit.spacer(4))
	var actions := UIKit.hbox(10)
	if not Game.is_unlocked(selected):
		actions.add_child(UIKit.label("Verrouillé — disponible après la mission d'histoire n°%d" % int(it.unlock), 17, UIKit.MUTED, true))
	elif not selected in Game.owned:
		var b := UIKit.button("Acheter — %s" % UIKit.money(int(it.price)), func(): _act(Game.buy(selected), "%s acheté" % it.name), 280)
		b.disabled = Game.money < int(it.price)
		actions.add_child(b)
	elif Game.is_equipped(selected) and it.slot in ["gear", "silencer"]:
		actions.add_child(UIKit.button("Retirer", func(): Game.unequip(selected); _act("", "Retiré"), 220))
	elif Game.is_equipped(selected):
		actions.add_child(UIKit.label("✔  Équipé", 18, UIKit.BLUE, true))
	else:
		actions.add_child(UIKit.button("Équiper", func(): _act(Game.equip(selected), "Équipé"), 220))
	v.add_child(actions)
	if message != "":
		v.add_child(UIKit.label(message, 16, UIKit.GOLD, true))
	return PanelBase.scroll(v)

func _act(err: String, ok: String) -> void:
	message = err if err != "" else ok
	if err != "": Sfx.ui("error", -6.0)
	elif "acheté" in ok: Sfx.ui("buy", -4.0)
	else: Sfx.ui("equip", -6.0)
	rebuild()

func _loadout() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.flat_box(UIKit.PANEL2, UIKit.LINE, 16))
	p.custom_minimum_size.x = 340
	var v := UIKit.vbox(8)
	v.add_child(UIKit.caps("Chargement"))
	var e: Dictionary = Game.equipped
	for pair in [["Principale", e.primary, e.sil_primary], ["Secondaire", e.secondary, e.sil_secondary], ["Corps à corps", e.melee, ""]]:
		var h := UIKit.hbox(10)
		h.add_child(UIKit.icon(UIKit.sprite_path(Game.item(pair[1]).icon), Vector2(90, 40)))
		var t := UIKit.vbox(0)
		t.add_child(UIKit.label(pair[0], 13, UIKit.MUTED))
		t.add_child(UIKit.label(Game.item(pair[1]).name, 16, UIKit.INK, true))
		if pair[2] != "": t.add_child(UIKit.label("+ " + Game.item(pair[2]).name, 14, UIKit.BLUE))
		h.add_child(t)
		v.add_child(h)
	v.add_child(UIKit.label("Équipement : " + (", ".join(e.gear.map(func(g): return Game.item(g).name)) if not e.gear.is_empty() else "—"), 15, UIKit.INK))
	v.add_child(UIKit.spacer(6))
	v.add_child(UIKit.caps("Profil"))
	var st := Game.stats()
	for k in DB.STAT_LABELS:
		v.add_child(UIKit.stat_bar(DB.STAT_LABELS[k], st[k]))
	v.add_child(UIKit.spacer(6))
	v.add_child(UIKit.para("Tout a un prix : une arme plus puissante fait plus de bruit, un équipement protecteur vous alourdit.", 14, UIKit.MUTED))
	p.add_child(v)
	return p
