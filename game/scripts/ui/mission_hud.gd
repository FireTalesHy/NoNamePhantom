extends CanvasLayer
## Interface de mission : état de détection, santé, arme, objectifs, messages.

var mission: Node
var root: Control
var status_lbl: Label
var status_box: PanelContainer
var obj_lbl: Label
var loot_lbl: Label
var weapon_icon: TextureRect
var weapon_name: Label
var ammo_lbl: Label
var tags_lbl: Label
var prompt_lbl: Label
var prompt_box: PanelContainer
var toasts: VBoxContainer
var hurt_rect: ColorRect
var arrows: Control
var bars: Control
var shake_amt := 0.0
var intel_panel: Control
var alarm_vig: TextureRect
var hud_t := 0.0

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.theme()
	add_child(root)

	# Vignette sombre sur les bords.
	var vig := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	gt.gradient = Vfx.grad([0.0, 0.55, 1.0], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62)])
	vig.texture = gt
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vig)

	alarm_vig = TextureRect.new()
	var at := GradientTexture2D.new()
	at.fill = GradientTexture2D.FILL_RADIAL
	at.fill_from = Vector2(0.5, 0.5)
	at.fill_to = Vector2(1.0, 0.5)
	at.gradient = Vfx.grad([0.0, 0.6, 1.0], [Color(0.9, 0, 0, 0), Color(0.9, 0, 0, 0), Color(1, 0.05, 0.05, 0.55)])
	alarm_vig.texture = at
	alarm_vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alarm_vig.stretch_mode = TextureRect.STRETCH_SCALE
	alarm_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alarm_vig.modulate.a = 0.0
	root.add_child(alarm_vig)
	var grain := ColorRect.new()
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	gm.shader = Vfx.shader("vignette")
	gm.set_shader_parameter("strength", 0.0)
	gm.set_shader_parameter("grain", 0.03)
	grain.material = gm
	root.add_child(grain)

	hurt_rect = ColorRect.new()
	hurt_rect.color = Color(0.8, 0.05, 0.05, 0)
	hurt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt_rect)

	arrows = Control.new()
	arrows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrows.draw.connect(_draw_arrows)
	root.add_child(arrows)

	# Objectifs (haut gauche).
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.78), UIKit.LINE, 14))
	op.position = Vector2(20, 20)
	op.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ov := UIKit.vbox(4)
	var c: Dictionary = mission.contract
	ov.add_child(UIKit.caps("%s · %s" % [mission.gang.name, c.name], mission.gang.color))
	obj_lbl = UIKit.label("", 18, UIKit.INK, true)
	ov.add_child(obj_lbl)
	loot_lbl = UIKit.label("", 15, UIKit.MUTED)
	ov.add_child(loot_lbl)
	op.add_child(ov)
	root.add_child(op)

	# État de détection (haut centre).
	status_box = PanelContainer.new()
	status_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	status_box.position = Vector2(-110, 20)
	status_box.custom_minimum_size = Vector2(220, 0)
	status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_lbl = UIKit.title("", 22)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_box.add_child(status_lbl)
	root.add_child(status_box)

	# Santé (bas gauche).
	bars = Control.new()
	bars.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bars.position = Vector2(24, -96)
	bars.custom_minimum_size = Vector2(340, 80)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	root.add_child(bars)

	# Arme (bas droite).
	var wp := PanelContainer.new()
	wp.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.78), UIKit.LINE, 12))
	wp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	wp.position = Vector2(-24, -24)
	wp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wh := UIKit.hbox(14)
	weapon_icon = UIKit.icon("", Vector2(150, 56))
	wh.add_child(weapon_icon)
	var wv := UIKit.vbox(0)
	weapon_name = UIKit.label("", 15, UIKit.MUTED, true)
	ammo_lbl = UIKit.title("", 30)
	tags_lbl = UIKit.label("", 14, UIKit.BLUE, true)
	wv.add_child(weapon_name)
	wv.add_child(ammo_lbl)
	wv.add_child(tags_lbl)
	wh.add_child(wv)
	wp.add_child(wh)
	root.add_child(wp)
	wp.resized.connect(func(): wp.position = root.size - wp.size - Vector2(24, 24))
	root.resized.connect(func(): wp.position = root.size - wp.size - Vector2(24, 24))

	# Invite d'interaction.
	prompt_box = PanelContainer.new()
	prompt_box.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.88), UIKit.BLUE, 10))
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_lbl = UIKit.label("", 18, UIKit.INK, true)
	prompt_box.add_child(prompt_lbl)
	root.add_child(prompt_box)

	toasts = UIKit.vbox(6)
	toasts.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	toasts.position = Vector2(-440, -140)
	toasts.custom_minimum_size = Vector2(420, 0)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)

	var help := UIKit.label("ZQSD/WASD bouger · Maj discret · Clic tirer · 1-2-3 armes · R recharger · G grenade · E interagir · F neutraliser · H pirater · Échap pause", 14, Color(UIKit.MUTED, 0.9))
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.position = Vector2(-560, -30)
	root.add_child(help)
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(help, "modulate:a", 0.0, 1.5)

	mission.player.weapon_changed.connect(_refresh_weapon)
	_refresh_weapon()

func _refresh_weapon() -> void:
	var pl: Player = mission.player
	var id := pl.weapon_id()
	var it := Game.item(id)
	weapon_icon.texture = load(UIKit.sprite_path(it.icon))
	weapon_name.text = it.name.to_upper()
	var w: Dictionary = it.weapon
	if int(w.mag) == 0:
		ammo_lbl.text = "—"
	else:
		ammo_lbl.text = "%d / %d" % [pl.ammo[id].mag, pl.ammo[id].reserve]
	var tags := []
	if pl.slot < 2 and pl.silenced(): tags.append("SILENCIEUX")
	if pl.reload_t > 0: tags.append("RECHARGE…")
	tags.append("GRENADES ×%d" % pl.grenades)
	tags.append("PIRATAGES ×%d" % pl.hacks)
	tags_lbl.text = "  ·  ".join(tags)

func _process(dt: float) -> void:
	var m = mission
	var pl: Player = m.player
	hud_t += dt
	var target_a := (0.55 + 0.45 * sin(hud_t * 6.0)) if m.alarm else 0.0
	alarm_vig.modulate.a = move_toward(alarm_vig.modulate.a, target_a, dt * 3.0)
	# Statut de détection.
	var st := "INVISIBLE"
	var col := UIKit.BLUE
	var susp := false
	var alert := false
	for e in m.enemies:
		if not e.alive(): continue
		if e.state == Enemy.S.ALERT: alert = true
		elif e.meter > 0.25 or e.state in [Enemy.S.SUSPICIOUS, Enemy.S.INVESTIGATE, Enemy.S.SEARCH]: susp = true
	if m.alarm:
		st = "ALARME  %d s" % int(ceil(m.alarm_t))
		col = UIKit.RED if fmod(m.time, 0.8) < 0.5 else Color("ff8a7a")
	elif alert:
		st = "REPÉRÉ"
		col = UIKit.RED
	elif susp:
		st = "SUSPECT"
		col = UIKit.GOLD
	elif pl.in_bush:
		st = "CACHÉ"
	status_lbl.text = st
	status_lbl.add_theme_color_override("font_color", col)
	status_box.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.8), col, 8))
	status_box.position.x = root.size.x / 2 - status_box.size.x / 2

	var odef: Dictionary = DB.OBJECTIVES[m.contract.objective]
	if m.objectives_done >= m.objectives_total:
		obj_lbl.text = "✔ Rejoignez le van d'extraction"
		obj_lbl.add_theme_color_override("font_color", UIKit.GREEN)
	else:
		obj_lbl.text = "%s  (%d/%d)" % [odef.label, m.objectives_done, m.objectives_total]
	var intel_txt := ""
	if DB.INTEL.has(m.contract.id):
		intel_txt = "   ·   Dossier : %s" % ("trouvé" if m.intel_found else "?")
	loot_lbl.text = "Butin : %s   ·   Morts : %d   ·   Neutralisés : %d%s" % [UIKit.money(m.loot_value), m.kills, m.kos, intel_txt]

	prompt_box.visible = m.prompt != ""
	prompt_lbl.text = m.prompt
	prompt_box.position = Vector2(root.size.x / 2 - prompt_box.size.x / 2, root.size.y - 150)
	if pl.reload_t > 0 or tags_lbl.text.contains("RECHARGE"): _refresh_weapon()
	bars.position = Vector2(24, root.size.y - 100)
	bars.queue_redraw()
	arrows.queue_redraw()
	hurt_rect.color.a = move_toward(hurt_rect.color.a, 0.0, dt * 1.5)
	if shake_amt > 0:
		shake_amt = move_toward(shake_amt, 0.0, dt * 30)
		m.cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt

func _draw_bars() -> void:
	var pl: Player = mission.player
	bars.draw_string(UIKit.bold_font, Vector2(0, 14), "SANTÉ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.MUTED)
	bars.draw_rect(Rect2(0, 22, 300, 14), Color(UIKit.BG, 0.8))
	bars.draw_rect(Rect2(0, 22, 300 * pl.hp / 100.0, 14), UIKit.GREEN if pl.hp > 40 else UIKit.RED)
	bars.draw_rect(Rect2(0, 22, 300, 14), UIKit.LINE, false, 1)
	if pl.max_armor > 0:
		bars.draw_rect(Rect2(0, 40, 300, 6), Color(UIKit.BG, 0.8))
		bars.draw_rect(Rect2(0, 40, 300 * pl.armor / pl.max_armor, 6), UIKit.BLUE)
	var mode := "DISCRET" if pl.sneaking else "EN MOUVEMENT"
	if pl.in_bush: mode += " · DANS UN BUISSON"
	bars.draw_string(UIKit.bold_font, Vector2(0, 68), mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.BLUE if pl.sneaking or pl.in_bush else UIKit.MUTED)

## Flèches au bord de l'écran vers les objectifs et le van.
func _draw_arrows() -> void:
	var m = mission
	var xf: Transform2D = m.get_viewport().get_canvas_transform()
	var targets := []
	if m.objectives_done < m.objectives_total:
		for mk in m.markers:
			if mk.is_objective() and not mk.taken: targets.append([mk.position, UIKit.GOLD])
	else:
		targets.append([Vector2(m.layout.extract[0], m.layout.extract[1]), UIKit.GREEN])
	var sz: Vector2 = arrows.size
	var center := sz / 2
	for t in targets:
		var sp: Vector2 = xf * t[0]
		var inside := Rect2(Vector2(40, 40), sz - Vector2(80, 80)).has_point(sp)
		if inside:
			arrows.draw_arc(sp, 34, 0, TAU, 32, Color(t[1], 0.6), 2)
			continue
		var dir := (sp - center).normalized()
		var edge := center + dir * minf(absf((sz.x / 2 - 50) / dir.x) if dir.x != 0 else 1e9, absf((sz.y / 2 - 50) / dir.y) if dir.y != 0 else 1e9)
		var pts := PackedVector2Array([edge + dir * 16, edge + dir.orthogonal() * 9 - dir * 6, edge - dir.orthogonal() * 9 - dir * 6])
		arrows.draw_colored_polygon(pts, t[1])

func toast(text: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.85), Color(col, 0.7), 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text, 17, col, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	toasts.add_child(p)
	if toasts.get_child_count() > 5: toasts.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func hurt_flash() -> void:
	hurt_rect.color.a = 0.28
	shake(4.0)

func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)

func show_intel(title: String, body: String) -> void:
	if intel_panel: intel_panel.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.panel_box(UIKit.GOLD))
	p.custom_minimum_size = Vector2(520, 0)
	var v := UIKit.vbox(8)
	v.add_child(UIKit.caps("Dossier trouvé", UIKit.GOLD))
	v.add_child(UIKit.title(title, 26))
	var b := UIKit.para(body, 17)
	b.custom_minimum_size.x = 480
	v.add_child(b)
	p.add_child(v)
	p.position = Vector2(root.size.x / 2 - 260, 110)
	root.add_child(p)
	intel_panel = p
	var tw := create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func(): if is_instance_valid(p): p.queue_free())
