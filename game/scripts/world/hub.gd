extends Node2D
## Le hangar : hub jouable. On s'y déplace et on utilise les postes.

const W := 1760.0
const H := 1080.0
const WALL := 150.0

var world: Node2D
var player: Player
var cam: Camera2D
var stations: Array = []
var active: Dictionary = {}
var panel: Control
var hud: CanvasLayer
var ui_root: Control
var prompt_box: PanelContainer
var prompt_lbl: Label
var money_lbl: Label
var info_lbl: Label
var notif_lbl: Label
var t := 0.0

func _ready() -> void:
	_build()
	_build_hud()
	if Game.final_choice_ready():
		_toast_later("Message prioritaire de la Fondation : rendez-vous au terminal.")

func _build() -> void:
	var floor_s := Sprite2D.new()
	floor_s.texture = Ground.texture("concrete")
	floor_s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	floor_s.region_enabled = true
	floor_s.region_rect = Rect2(0, 0, W, H)
	floor_s.centered = false
	floor_s.z_index = -20
	add_child(floor_s)
	var deco := Node2D.new()
	deco.z_index = -15
	deco.draw.connect(func(): _draw_hangar(deco))
	add_child(deco)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	# Murs (collisions).
	_wall(Rect2(0, 0, W, WALL - 20))
	_wall(Rect2(-40, 0, 70, H))
	_wall(Rect2(W - 30, 0, 70, H))
	_wall(Rect2(0, H - 30, W * 0.5 - 210, 70))
	_wall(Rect2(W * 0.5 + 210, H - 30, W * 0.5 - 210, 70))
	_wall(Rect2(W * 0.5 - 210, H + 30, 420, 40))
	# Postes et décor (planche « base du joueur »).
	_station("armory", "Armurerie", Vector2(330, 300), 1.75, "Armes, silencieux")
	_station("workbench", "Établi", Vector2(760, 300), 1.75, "Améliorations")
	_station("terminal", "Terminal", Vector2(1300, 285), 1.9, "Contrats, messages, dossiers")
	_station("garage", "Garage", Vector2(880, 930), 1.15, "Partir en mission", "s_van")
	_prop("lockers", Vector2(1030, 250), 1.7)
	_prop("vending", Vector2(1110, 255), 1.6)
	_prop("medbay", Vector2(1560, 380), 1.5)
	_prop("tank", Vector2(110, 470), 1.6)
	_prop("tent", Vector2(240, 760), 1.5)
	_prop("shelter", Vector2(1610, 640), 1.5)
	_prop("g_barrels", Vector2(1580, 930), 1.1)
	_prop("d_crate_wide", Vector2(1470, 960), 1.0)
	_prop("g_crate", Vector2(1520, 990), 1.1)
	_prop("d_tirestack", Vector2(110, 960), 1.0)
	_prop("s_pallet", Vector2(1340, 990), 1.0)
	_prop("d_moto", Vector2(520, 960), 0.95)
	_prop("s_generator", Vector2(150, 640), 1.0)
	_prop("d_barrels_tan", Vector2(1650, 820), 1.0)
	player = Player.new()
	player.level = self
	player.combat = false
	player.position = Vector2(880, 620)
	world.add_child(player)
	cam = Camera2D.new()
	cam.limit_left = -40
	cam.limit_top = -60
	cam.limit_right = int(W) + 40
	cam.limit_bottom = int(H) + 120
	cam.position_smoothing_enabled = true
	add_child(cam)
	cam.make_current()
	add_child(_tint())

func _tint() -> CanvasModulate:
	var c := CanvasModulate.new()
	c.color = Color(0.92, 0.94, 1.0)
	return c

func _draw_hangar(n: Node2D) -> void:
	# Mur du fond en tôle ondulée, vu de face.
	n.draw_rect(Rect2(0, 0, W, WALL), Color("3b4654"))
	for x in range(0, int(W), 14):
		n.draw_line(Vector2(x, 0), Vector2(x, WALL), Color("2f3945"), 6)
	n.draw_rect(Rect2(0, WALL - 14, W, 14), Color("232a32"))
	for i in 5:
		var wx := 160 + i * 360
		n.draw_rect(Rect2(wx, 26, 150, 54), Color("1a2330"))
		n.draw_rect(Rect2(wx, 26, 150, 54), Color("7d8c9c"), false, 3)
		n.draw_line(Vector2(wx + 75, 26), Vector2(wx + 75, 80), Color("7d8c9c"), 2)
		n.draw_rect(Rect2(wx + 4, 30, 60, 20), Color(0.7, 0.8, 1.0, 0.08))
	# Emblème.
	n.draw_circle(Vector2(W / 2, 62), 34, Color("1c2026"))
	n.draw_arc(Vector2(W / 2, 62), 34, 0, TAU, 48, UIKit.BLUE, 3)
	n.draw_string(UIKit.title_font, Vector2(W / 2 - 22, 76), "BP", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, UIKit.INK)
	# Murs latéraux et portail.
	n.draw_rect(Rect2(0, WALL, 30, H - WALL), Color("2a323c"))
	n.draw_rect(Rect2(W - 30, WALL, 30, H - WALL), Color("2a323c"))
	n.draw_rect(Rect2(0, H - 30, W / 2 - 210, 30), Color("2a323c"))
	n.draw_rect(Rect2(W / 2 + 210, H - 30, W / 2 - 210, 30), Color("2a323c"))
	n.draw_rect(Rect2(W / 2 - 210, H - 30, 420, 120), Color("0c0f12"))
	for i in 9:
		var x := W / 2 - 200 + i * 50
		n.draw_line(Vector2(x, H - 30), Vector2(x + 30, H - 30), Color(UIKit.GOLD, 0.8), 6)
	# Marquages au sol.
	var y := Color(UIKit.GOLD, 0.55)
	n.draw_rect(Rect2(W / 2 - 200, 760, 400, 300), y, false, 5)
	n.draw_line(Vector2(60, 560), Vector2(W - 60, 560), Color(y, 0.35), 4)
	for s in stations:
		var p: Vector2 = s.spot
		n.draw_rect(Rect2(p.x - 80, p.y - 30, 160, 60), Color(y, 0.6), false, 3)
		n.draw_string(UIKit.bold_font, Vector2(p.x - 80, p.y + 52), s.label.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Color(UIKit.GOLD, 0.85))

func _wall(r: Rect2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	b.position = r.get_center()
	b.add_child(cs)
	add_child(b)

func _prop(key: String, foot: Vector2, sc: float, solid := 0.6) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(UIKit.sprite_path(key))
	s.scale = Vector2.ONE * sc
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	s.position = foot
	world.add_child(s)
	var sz := s.texture.get_size() * sc
	_wall(Rect2(foot.x - sz.x * 0.45, foot.y - sz.y * solid, sz.x * 0.9, sz.y * solid - 6))
	return s

func _station(kind: String, label: String, foot: Vector2, sc: float, sub: String, key := "") -> void:
	var k: String = key if key != "" else {"armory": "armory", "workbench": "workshop", "terminal": "opsdesk"}[kind]
	_prop(k, foot, sc, 0.55 if kind != "garage" else 0.62)
	var spot := foot + Vector2(0, 70) if kind != "garage" else foot + Vector2(0, -260)
	if kind == "garage": spot = foot + Vector2(-210, -40)
	stations.append({"kind": kind, "label": label, "sub": sub, "spot": spot})

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = UIKit.theme()
	hud.add_child(ui_root)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.85), UIKit.LINE, 14))
	top.position = Vector2(20, 20)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UIKit.vbox(2)
	v.add_child(UIKit.caps("Hangar — Black Phantom", UIKit.BLUE))
	money_lbl = UIKit.title("", 30, UIKit.GOLD)
	v.add_child(money_lbl)
	info_lbl = UIKit.label("", 15, UIKit.MUTED)
	v.add_child(info_lbl)
	notif_lbl = UIKit.label("", 15, UIKit.GOLD, true)
	v.add_child(notif_lbl)
	top.add_child(v)
	ui_root.add_child(top)
	prompt_box = PanelContainer.new()
	prompt_box.add_theme_stylebox_override("panel", UIKit.flat_box(Color(UIKit.BG, 0.9), UIKit.BLUE, 12))
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_lbl = UIKit.label("", 19, UIKit.INK, true)
	prompt_box.add_child(prompt_lbl)
	ui_root.add_child(prompt_box)
	var help := UIKit.label("ZQSD / WASD se déplacer · E utiliser un poste · Échap menu", 14, UIKit.MUTED)
	help.position = Vector2(24, 0)
	help.name = "Help"
	ui_root.add_child(help)
	_refresh_hud()

func _refresh_hud() -> void:
	money_lbl.text = UIKit.money(Game.money)
	var c := Game.contract(Game.selected_contract)
	info_lbl.text = "Contrat préparé : %s — %s   ·   Histoire %d/3" % [c.name, DB.GANGS[c.gang].name, Game.story_done]
	var n := Game.unread_messages()
	notif_lbl.text = ("✉ %d message(s) non lu(s) au terminal" % n) if n > 0 else ""
	if Game.final_choice_ready(): notif_lbl.text = "⚠ Message prioritaire au terminal"

func _toast_later(text: String) -> void:
	await get_tree().create_timer(0.8).timeout
	notif_lbl.text = text

# Interface attendue par Player.
func ui_blocking() -> bool: return panel != null
func in_bush(_p: Vector2) -> bool: return false
func emit_noise(_p: Vector2, _r: float, _k: String, _s: Node = null) -> void: pass
func record_path(_p: Vector2) -> void: pass

func _process(dt: float) -> void:
	t += dt
	cam.position = player.position
	active = {}
	for s in stations:
		if player.position.distance_to(s.spot) < 95:
			active = s
	prompt_box.visible = not active.is_empty() and panel == null
	if prompt_box.visible:
		prompt_lbl.text = "[E] %s — %s" % [active.label, active.sub]
		prompt_box.position = Vector2(ui_root.size.x / 2 - prompt_box.size.x / 2, ui_root.size.y - 120)
	var help := ui_root.get_node("Help")
	help.position.y = ui_root.size.y - 34
	if notif_lbl.text != "":
		notif_lbl.modulate.a = 0.6 + 0.4 * sin(t * 4.0)

func _unhandled_input(event: InputEvent) -> void:
	if panel != null: return
	if event.is_action_pressed("interact") and not active.is_empty():
		open_panel(active.kind)
	elif event.is_action_pressed("pause"):
		open_panel("menu")

func open_panel(kind: String) -> void:
	var scripts := {"armory": "res://scripts/ui/shop_panel.gd", "workbench": "res://scripts/ui/shop_panel.gd",
		"terminal": "res://scripts/ui/terminal_panel.gd", "garage": "res://scripts/ui/garage_panel.gd",
		"menu": "res://scripts/ui/hub_menu.gd"}
	panel = load(scripts[kind]).new()
	panel.set("mode", kind)
	panel.hub = self
	ui_root.add_child(panel)
	player.velocity = Vector2.ZERO

func close_panel() -> void:
	if panel: panel.queue_free()
	panel = null
	player._setup_from_loadout()
	_refresh_hud()
