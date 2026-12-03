extends Control
## Écran titre.

var t := 0.0
var art: Array = []
var phantom: Label
var beam: TextureRect
var glitch_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	var bg := TextureRect.new()
	bg.texture = Ground.texture("asphalt")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.45, 0.47, 0.52)
	add_child(bg)
	# Dossiers des trois gangs, posés en vrac à droite.
	var thumbs := ["mission_syndicat", "mission_gang", "mission_desperados"]
	for i in 3:
		var f := PanelContainer.new()
		f.add_theme_stylebox_override("panel", UIKit.flat_box(Color("e6e0d2"), Color.TRANSPARENT, 10))
		var img := UIKit.icon(UIKit.sprite_path(thumbs[i]), Vector2(380, 300))
		f.add_child(img)
		f.rotation = deg_to_rad([-7.0, 5.0, -2.0][i])
		f.modulate = Color(0.8, 0.8, 0.8)
		add_child(f)
		art.append(f)
	var p := TextureRect.new()
	p.texture = load(UIKit.sprite_path("player_rifle"))
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	p.custom_minimum_size = Vector2(300, 400)
	p.name = "Hero"
	add_child(p)
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(UIKit.BG, 0.97))
	g.set_color(1, Color(UIKit.BG, 0.2))
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	# Projecteur qui balaie la scène.
	beam = TextureRect.new()
	beam.texture = Vfx.light_tex()
	beam.size = Vector2(1100, 1100)
	beam.pivot_offset = beam.size / 2
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	beam.modulate = Color(1, 0.92, 0.75, 0.32)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(beam)
	# Fumée basse qui dérive.
	var smoke := CPUParticles2D.new()
	smoke.texture = Vfx.soft_tex()
	smoke.amount = 40
	smoke.lifetime = 14.0
	smoke.preprocess = 14.0
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(1000, 120)
	smoke.position = Vector2(800, 860)
	smoke.direction = Vector2(1, -0.2)
	smoke.spread = 20
	smoke.initial_velocity_min = 10
	smoke.initial_velocity_max = 35
	smoke.scale_amount_min = 3.0
	smoke.scale_amount_max = 7.0
	smoke.color = Color(0.6, 0.62, 0.68, 0.10)
	smoke.color_ramp = Vfx.grad([0.0, 0.3, 0.7, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	add_child(smoke)
	var embers := CPUParticles2D.new()
	embers.texture = Vfx.soft_tex()
	embers.amount = 30
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(900, 20)
	embers.position = Vector2(900, 940)
	embers.direction = Vector2(0.2, -1)
	embers.spread = 25
	embers.initial_velocity_min = 30
	embers.initial_velocity_max = 80
	embers.scale_amount_min = 0.05
	embers.scale_amount_max = 0.12
	embers.color = Color(1, 0.55, 0.25, 0.8)
	embers.color_ramp = Vfx.grad([0.0, 0.2, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	add_child(embers)

	var v := UIKit.vbox(12)
	v.position = Vector2(110, 150)
	v.custom_minimum_size.x = 460
	var tag := UIKit.caps("Un mercenaire. Un serment. Un mensonge.", UIKit.BLUE, 16)
	v.add_child(tag)
	v.add_child(UIKit.title("BLACK", 96))
	phantom = UIKit.title("PHANTOM", 96, UIKit.RED)
	v.add_child(phantom)
	v.add_child(UIKit.spacer(18))
	var first: Button
	if Game.has_save() and (Game.career.missions > 0 or Game.story_done > 0):
		first = UIKit.button("Continuer", func(): Game.goto("res://scenes/hub.tscn"), 420, "ENTRÉE")
		v.add_child(first)
	var ng := UIKit.button("Nouvelle partie", func():
		Game.new_game()
		Game.goto("res://scenes/hub.tscn"), 420)
	v.add_child(ng)
	if first == null: first = ng
	var qb := UIKit.button("Quitter", func(): get_tree().quit(), 420)
	UIKit.style_button(qb, UIKit.RED)
	v.add_child(qb)
	v.add_child(UIKit.spacer(24))
	v.add_child(UIKit.para("Shooter d'infiltration en vue de dessus. Pillez les Desperados, le Syndicat et la Meute pour le compte de la Fondation Lumen… sans vous faire repérer.", 16, UIKit.MUTED))
	add_child(v)
	var credit := UIKit.label("Un jeu de Lùca & Cédric", 14, UIKit.MUTED)
	credit.name = "Credit"
	add_child(credit)
	first.grab_focus.call_deferred()
	# Grain et vignette par-dessus tout.
	var over := ColorRect.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Vfx.shader("vignette")
	m.set_shader_parameter("strength", 0.7)
	m.set_shader_parameter("grain", 0.05)
	m.set_shader_parameter("scan", 0.6)
	over.material = m
	add_child(over)
	# Entrée en scène.
	var i := 0
	for c in v.get_children():
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.15 + i * 0.09)
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1
	v.position.x = 60
	create_tween().tween_property(v, "position:x", 110.0, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	Sfx.play_music("music_menu")
	Sfx.play_ambience("")

func _process(dt: float) -> void:
	t += dt
	var s := size
	for i in art.size():
		art[i].position = Vector2(s.x * 0.52 + i * 230, s.y * 0.14 + i * 170) + Vector2(sin(t * 0.3 + i), cos(t * 0.25 + i)) * 6
	var hero: Control = get_node("Hero")
	hero.position = Vector2(s.x * 0.5, s.y * 0.38 + sin(t * 0.8) * 4)
	get_node("Credit").position = Vector2(110, s.y - 50)
	beam.position = Vector2(s.x * 0.62 + sin(t * 0.35) * s.x * 0.3, s.y * 0.35 + cos(t * 0.23) * 120) - beam.size / 2
	# Petit « glitch » sur PHANTOM de temps en temps.
	glitch_t -= dt
	if glitch_t <= 0:
		glitch_t = randf_range(2.0, 5.0)
		var tw := create_tween()
		for k in 4:
			tw.tween_callback(func():
				phantom.position.x = randf_range(-8, 8)
				phantom.modulate = Color(randf_range(0.8, 1.4), 1, randf_range(0.8, 1.6)))
			tw.tween_interval(0.04)
		tw.tween_callback(func():
			phantom.position.x = 0
			phantom.modulate = Color.WHITE)
