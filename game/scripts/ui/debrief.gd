extends Control
## Débriefing : note, statistiques, trajet parcouru sur la carte, récompense.

var r: Dictionary
var map_view: Control
var reveal := 0.0

func _ready() -> void:
	Sfx.play_ambience("")
	Sfx.play_music("music_menu")
	r = Game.last_result
	if r.is_empty():
		Game.goto.call_deferred("res://scenes/hub.tscn")
		set_process(false)
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	var bg := ColorRect.new()
	bg.color = UIKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 50)
	add_child(margin)
	var row := UIKit.hbox(40)
	margin.add_child(row)
	var c := Game.contract(r.contract)
	var success: bool = r.success
	var left := UIKit.vbox(10)
	left.custom_minimum_size.x = 560
	left.add_child(UIKit.caps("Débriefing — %s · %s" % [DB.GANGS[c.gang].name, c.name], DB.GANGS[c.gang].color))
	var col := {"FANTÔME": UIKit.BLUE, "OMBRE": UIKit.BLUE, "PROFESSIONNEL": UIKit.GOLD, "MERCENAIRE": UIKit.GOLD, "BOUCHER": UIKit.RED, "ÉCHEC": UIKit.RED}
	var stamp := UIKit.title(r.rating, 72, col.get(r.rating, UIKit.INK))
	left.add_child(stamp)
	stamp.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		stamp.pivot_offset = Vector2(0, stamp.size.y / 2)
		stamp.scale = Vector2(1.8, 1.8)
		Sfx.ui("achievement" if success and r.rating in ["FANTÔME", "OMBRE"] else ("success" if success else "error"), -4.0))
	tw.tween_property(stamp, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(stamp, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	left.add_child(UIKit.label(r.reason + ("" if success else " — aucune récompense"), 19, UIKit.INK, true))
	left.add_child(UIKit.spacer(8))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	var acc := "%d %%" % int(100.0 * r.hits / r.shots) if int(r.shots) > 0 else "—"
	for s in [["Durée", "%d min %02d s" % [int(r.time) / 60, int(r.time) % 60]], ["Distance parcourue", "%d m" % int(r.distance / 20.0)],
			["Objectifs", r.objectives], ["Neutralisés (non létal)", str(r.kos)], ["Morts provoquées", str(r.kills)],
			["Fois repéré", str(r.detections)], ["Alarmes déclenchées", str(r.alarms)], ["Tirs / précision", "%d · %s" % [r.shots, acc]],
			["Dossier secret", "trouvé" if r.intel_found else ("—" if not DB.INTEL.has(r.contract) else "manqué")]]:
		grid.add_child(UIKit.label(s[0], 17, UIKit.MUTED))
		grid.add_child(UIKit.label(s[1], 17, UIKit.INK, true))
	left.add_child(grid)
	left.add_child(UIKit.spacer(8))
	left.add_child(UIKit.caps("Paie"))
	var pay := GridContainer.new()
	pay.columns = 2
	pay.add_theme_constant_override("h_separation", 40)
	for s in [["Contrat", r.base, UIKit.INK], ["Discrétion (jamais repéré)", r.stealth_bonus, UIKit.BLUE],
			["Fantôme (aucune mort)", r.ghost_bonus, UIKit.BLUE], ["Butin ramassé", r.loot, UIKit.GREEN],
			["Pénalités (%d mort(s))" % int(r.kills), -int(r.penalty), UIKit.RED]]:
		pay.add_child(UIKit.label(s[0], 17, UIKit.MUTED))
		var l := UIKit.label(("+ " if int(s[1]) >= 0 else "") + UIKit.money(int(s[1])), 17, s[2], true)
		pay.add_child(l)
	left.add_child(pay)
	var total := UIKit.title("Total : %s" % UIKit.money(int(r.total)), 38, UIKit.GOLD)
	left.add_child(total)
	left.add_child(UIKit.spacer(10))
	var btns := UIKit.hbox(12)
	var cont := UIKit.button("Retour au hangar", func(): Game.goto("res://scenes/hub.tscn"), 260)
	btns.add_child(cont)
	if not success:
		btns.add_child(UIKit.button("Réessayer", func(): Game.goto("res://scenes/mission.tscn"), 200))
	left.add_child(btns)
	row.add_child(left)
	var right := UIKit.vbox(8)
	right.add_child(UIKit.caps("Votre trajet"))
	map_view = Control.new()
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.draw.connect(_draw_map)
	right.add_child(map_view)
	var legend := UIKit.label("━ trajet   ✕ mort   ○ neutralisé   ! repéré   ◎ alarme   ■ décor", 15, UIKit.MUTED)
	right.add_child(legend)
	row.add_child(UIKit.expand(right))
	cont.grab_focus.call_deferred()

func _process(dt: float) -> void:
	if reveal < 1.0:
		reveal = minf(1.0, reveal + dt / 2.5)
		map_view.queue_redraw()

func _draw_map() -> void:
	var m: Dictionary = r.map
	var area := map_view.size
	var sc := minf(area.x / float(m.w), area.y / float(m.h))
	var off := (area - Vector2(m.w, m.h) * sc) / 2
	var tf := func(x: float, y: float) -> Vector2: return off + Vector2(x, y) * sc
	var ground := {"sand": Color("4a3f2c"), "asphalt": Color("24272b"), "dirt": Color("33331f")}
	map_view.draw_rect(Rect2(off, Vector2(m.w, m.h) * sc), ground.get(m.ground, Color("222")))
	var cp: Array = m.compound
	map_view.draw_rect(Rect2(tf.call(cp[0], cp[1]), Vector2(cp[2], cp[3]) * sc), Color(1, 1, 1, 0.15), false, 1)
	for rc in m.rects:
		map_view.draw_rect(Rect2(tf.call(rc[0], rc[1]), Vector2(rc[2], rc[3]) * sc), Color(0.75, 0.75, 0.75, 0.35))
	var pts := PackedVector2Array()
	var n := int(r.path.size() * reveal)
	for i in n:
		pts.append(tf.call(r.path[i][0], r.path[i][1]))
	if pts.size() > 1:
		map_view.draw_polyline(pts, UIKit.BLUE, 3.0, true)
	map_view.draw_circle(tf.call(m.spawn[0], m.spawn[1]), 7, UIKit.BLUE)
	map_view.draw_circle(tf.call(m.extract[0], m.extract[1]), 7, UIKit.GREEN)
	if reveal < 1.0: return
	for e in r.events:
		var p: Vector2 = tf.call(e.x, e.y)
		match e.kind:
			"kill":
				map_view.draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), UIKit.RED, 3)
				map_view.draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), UIKit.RED, 3)
			"ko": map_view.draw_arc(p, 6, 0, TAU, 16, UIKit.BLUE, 2.5)
			"detected": map_view.draw_string(UIKit.title_font, p + Vector2(-4, 8), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.GOLD)
			"alarm": map_view.draw_arc(p, 12, 0, TAU, 24, UIKit.RED, 2)
			"death":
				map_view.draw_circle(p, 8, UIKit.RED)
