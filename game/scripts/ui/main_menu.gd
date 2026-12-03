extends Control
## Écran titre.

var t := 0.0
var art: Array = []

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

	var v := UIKit.vbox(12)
	v.position = Vector2(110, 150)
	v.custom_minimum_size.x = 460
	var tag := UIKit.caps("Un mercenaire. Un serment. Un mensonge.", UIKit.BLUE, 16)
	v.add_child(tag)
	v.add_child(UIKit.title("BLACK", 96))
	v.add_child(UIKit.title("PHANTOM", 96, UIKit.RED))
	v.add_child(UIKit.spacer(18))
	var first: Button
	if Game.has_save() and (Game.career.missions > 0 or Game.story_done > 0):
		first = UIKit.button("Continuer", func(): Game.goto("res://scenes/hub.tscn"), 420)
		v.add_child(first)
	var ng := UIKit.button("Nouvelle partie", func():
		Game.new_game()
		Game.goto("res://scenes/hub.tscn"), 420)
	v.add_child(ng)
	if first == null: first = ng
	v.add_child(UIKit.button("Quitter", func(): get_tree().quit(), 420))
	v.add_child(UIKit.spacer(24))
	v.add_child(UIKit.para("Shooter d'infiltration en vue de dessus. Pillez les Desperados, le Syndicat et la Meute pour le compte de la Fondation Lumen… sans vous faire repérer.", 16, UIKit.MUTED))
	add_child(v)
	var credit := UIKit.label("Un jeu de Lùca & Cédric", 14, UIKit.MUTED)
	credit.name = "Credit"
	add_child(credit)
	first.grab_focus.call_deferred()

func _process(dt: float) -> void:
	t += dt
	var s := size
	for i in art.size():
		art[i].position = Vector2(s.x * 0.52 + i * 230, s.y * 0.14 + i * 170) + Vector2(sin(t * 0.3 + i), cos(t * 0.25 + i)) * 6
	var hero: Control = get_node("Hero")
	hero.position = Vector2(s.x * 0.5, s.y * 0.38 + sin(t * 0.8) * 4)
	get_node("Credit").position = Vector2(110, s.y - 50)
