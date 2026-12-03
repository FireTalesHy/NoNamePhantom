extends PanelBase
## Garage : vérifier le contrat et le chargement, puis partir.

func accent() -> Color: return UIKit.GREEN
func kicker() -> String: return "Garage"
func heading() -> String: return "Départ"

func build() -> void:
	var c := Game.contract(Game.selected_contract)
	var g: Dictionary = DB.GANGS[c.gang]
	var row := UIKit.hbox(30)
	fill(row)
	var left := UIKit.vbox(10)
	left.add_child(UIKit.icon(UIKit.sprite_path(g.thumb), Vector2(460, 330)))
	left.add_child(UIKit.caps("%s · %s" % [g.name, g.full], g.color))
	left.add_child(UIKit.title(c.name, 44))
	left.add_child(UIKit.label(DB.OBJECTIVES[c.objective].label, 18, UIKit.GOLD, true))
	left.add_child(UIKit.label("Récompense %s  ·  bonus discrétion +%s" % [UIKit.money(int(c.reward)), UIKit.money(int(c.bonus))], 16, UIKit.INK))
	row.add_child(left)
	var right := UIKit.vbox(10)
	right.add_child(UIKit.caps("Chargement"))
	var e: Dictionary = Game.equipped
	for id in [e.primary, e.secondary, e.melee]:
		var h := UIKit.hbox(12)
		h.add_child(UIKit.icon(UIKit.sprite_path(Game.item(id).icon), Vector2(110, 44)))
		h.add_child(UIKit.label(Game.item(id).name, 18, UIKit.INK, true))
		right.add_child(h)
	var sil := []
	if e.sil_primary != "": sil.append(Game.item(e.sil_primary).name + " (principale)")
	if e.sil_secondary != "": sil.append(Game.item(e.sil_secondary).name + " (secondaire)")
	right.add_child(UIKit.label("Silencieux : " + (", ".join(sil) if not sil.is_empty() else "aucun"), 16, UIKit.BLUE if not sil.is_empty() else UIKit.MUTED))
	right.add_child(UIKit.label("Équipement : " + (", ".join(e.gear.map(func(x): return Game.item(x).name)) if not e.gear.is_empty() else "—"), 16, UIKit.INK))
	right.add_child(UIKit.spacer(4))
	var st := Game.stats()
	for k in DB.STAT_LABELS:
		right.add_child(UIKit.stat_bar(DB.STAT_LABELS[k], st[k]))
	right.add_child(UIKit.spacer(10))
	var go := UIKit.button("PARTIR EN MISSION", func(): Game.goto("res://scenes/mission.tscn"), 420)
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.custom_minimum_size.y = 64
	go.add_theme_font_override("font", UIKit.title_font)
	go.add_theme_font_size_override("font_size", 26)
	for st in ["normal", "focus", "hover"]:
		go.add_theme_stylebox_override(st, UIKit.flat_box(Color("24361f") if st == "normal" else Color("2f4a28"), UIKit.GREEN, 12))
	right.add_child(go)
	right.add_child(UIKit.button("Changer de contrat (terminal)", func():
		hub.close_panel()
		hub.open_panel("terminal"), 420))
	row.add_child(UIKit.expand(right))
	go.grab_focus.call_deferred()
