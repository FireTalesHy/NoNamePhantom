class_name Mission
extends Node2D
## Scène de mission : construit la carte procédurale et gère le déroulement.

const NAV := 24
const ENEMY_BIT := 8
const PLAYER_BIT := 4

var contract := {}
var layout := {}
var gang := {}
var world: Node2D
var fx: Node2D
var player: Player
var enemies: Array = []
var cameras: Array = []
var markers: Array = []
var hack_points: Array = []
var bodies: Array = []
var bush_list: Array = []
var astar := AStarGrid2D.new()
var cam: Camera2D
var hud: Node
var pause_menu: Control

var alarm := false
var alarm_t := 0.0
var detections := 0
var alarms := 0
var kills := 0
var kos := 0
var loot_value := 0
var objectives_done := 0
var objectives_total := 0
var intel_found := false
var time := 0.0
var distance := 0.0
var shots := 0
var hits := 0
var path_points: Array = []
var events: Array = []
var finished := false
var abort_t := 0.0
var prompt := ""
var prompt_pos := Vector2.ZERO
var hold_t := 0.0
const HOLD := 0.55
var focus: Dictionary = {}
var pending_lights: Array = []
var occluders: Array = []

func _ready() -> void:
	contract = Game.contract(Game.selected_contract)
	gang = DB.GANGS[contract.gang]
	var seed: int = int(contract.seed) + int(Game.seed_offsets.get(contract.id, 0)) * 7919
	layout = MapGen.generate(contract.gang, seed, contract.objective, int(contract.difficulty))
	_build()
	_setup_atmosphere()
	hud = load("res://scripts/ui/mission_hud.gd").new()
	hud.mission = self
	add_child(hud)
	hud.toast("%s — %s" % [contract.name.to_upper(), gang.name], UIKit.INK)
	hud.toast(DB.OBJECTIVES[contract.objective].label, UIKit.GOLD)

# ================================================================ ambiance
const ATMOS := {
	"desperados": {"tint": Color(1.0, 0.86, 0.72), "particles": "dust", "amb": "amb_desert", "player_light": 0.0, "lights": 0.55},
	"syndicat": {"tint": Color(0.34, 0.4, 0.58), "particles": "rain", "amb": "amb_city", "player_light": 0.75, "lights": 1.25},
	"gang": {"tint": Color(0.78, 0.64, 0.58), "particles": "ash", "amb": "amb_wild", "player_light": 0.35, "lights": 0.95},
}
var flicker: Array = []
var atmos := {}

func _setup_atmosphere() -> void:
	atmos = ATMOS.get(contract.gang, ATMOS.desperados)
	for pl in pending_lights: _prop_lights(pl[0], pl[1])
	pending_lights.clear()
	var tint := CanvasModulate.new()
	tint.color = atmos.tint
	add_child(tint)
	var parts := Vfx.ambient(atmos.particles)
	cam.add_child(parts)
	if float(atmos.player_light) > 0:
		var pl := Vfx.point_light(Color(1, 0.93, 0.8), float(atmos.player_light), 520)
		player.add_child(pl)
	Sfx.play_ambience(atmos.amb)
	Sfx.play_music("music_tension")
	# Halo vert sur le van d'extraction.
	var ex := Vector2(layout.extract[0], layout.extract[1])
	var vl := Vfx.point_light(Color(0.45, 1.0, 0.55), 0.9, 360)
	vl.position = ex
	add_child(vl)
	flicker.append({"light": vl, "base": 0.9, "speed": 2.0, "amp": 0.25, "phase": 0.0})

## Lumières attachées aux décors (portes, miradors, générateurs, feux).
func _prop_lights(p: Dictionary, spr: Sprite2D) -> void:
	var k: float = atmos.get("lights", 0.6)
	var foot := Vector2(p.x, p.y)
	var h: float = spr.texture.get_height() * float(p.scale)
	var add := func(pos: Vector2, col: Color, e: float, size: float, amp := 0.08, speed := 9.0):
		var l := Vfx.point_light(col, e * k, size)
		l.position = pos
		add_child(l)
		flicker.append({"light": l, "base": e * k, "speed": speed, "amp": amp, "phase": randf() * TAU})
	match p.kind:
		"main":
			add.call(foot + Vector2(0, 20), Color(1, 0.78, 0.45), 1.1, 700)
		"building":
			add.call(foot + Vector2(0, 14), Color(1, 0.8, 0.5), 0.8, 420)
		"tower":
			add.call(foot + Vector2(0, -h * 0.4), Color(0.95, 0.95, 1.0), 1.2 if contract.gang == "syndicat" else 0.7, 640, 0.04, 3.0)
		"generator":
			add.call(foot + Vector2(0, -10), Color(0.5, 0.8, 1.0), 0.7, 260, 0.35, 23.0)
		"cover":
			if "barrel" in String(p.key) and contract.gang != "desperados" and randf() < 0.5:
				add.call(foot + Vector2(0, -h * 0.6), Color(1, 0.55, 0.2), 1.0, 380, 0.3, 13.0)
				var fire := CPUParticles2D.new()
				fire.position = foot + Vector2(0, -h * 0.7)
				fire.amount = 14
				fire.lifetime = 0.8
				fire.texture = Vfx.soft_tex()
				fire.direction = Vector2(0, -1)
				fire.spread = 18
				fire.initial_velocity_min = 20
				fire.initial_velocity_max = 50
				fire.scale_amount_min = 0.15
				fire.scale_amount_max = 0.35
				fire.color_ramp = Vfx.grad([0.0, 0.4, 1.0], [Color(1, 0.9, 0.5, 0.9), Color(1, 0.45, 0.1, 0.7), Color(0.3, 0.3, 0.3, 0)])
				fire.z_index = 30
				add_child(fire)

# ================================================================ routes
const ROAD_STYLE := {
	"sand": {"road": "track", "street": "track", "path": "track", "trail": "track", "pad": "pad", "edge": Color(0.45, 0.33, 0.2, 0.35)},
	"asphalt": {"road": "road", "street": "road", "path": "gravel", "trail": "gravel", "pad": "pad", "edge": Color(0.08, 0.08, 0.1, 0.5)},
	"dirt": {"road": "gravel", "street": "gravel", "path": "track", "trail": "track", "pad": "concrete", "edge": Color(0.2, 0.18, 0.12, 0.4)},
}

func _road_line(pts: PackedVector2Array, width: float, tex_kind: String, col := Color.WHITE) -> Line2D:
	var l := Line2D.new()
	l.points = pts
	l.width = width
	l.default_color = col
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	if tex_kind != "":
		l.texture = Ground.texture(tex_kind)
		l.texture_mode = Line2D.LINE_TEXTURE_TILE
		l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.z_index = -19
	add_child(l)
	return l

func _build_roads() -> void:
	var st: Dictionary = ROAD_STYLE.get(layout.ground, ROAD_STYLE.dirt)
	var roads: Array = layout.get("roads", [])
	var pads: Array = layout.get("pads", [])
	# Dalles (place, parvis) : texture + bordure.
	for pd in pads:
		var rr := Rect2(pd[0], pd[1], pd[2], pd[3])
		var edge := Polygon2D.new()
		edge.polygon = PackedVector2Array([rr.position - Vector2(6, 6), Vector2(rr.end.x + 6, rr.position.y - 6), rr.end + Vector2(6, 6), Vector2(rr.position.x - 6, rr.end.y + 6)])
		edge.color = st.edge
		edge.z_index = -19
		add_child(edge)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)])
		poly.texture = Ground.texture(st.pad)
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		poly.texture_offset = rr.position
		poly.z_index = -19
		add_child(poly)
	# Les plus larges d'abord, les sentiers par-dessus.
	var order := {"trail": 0, "path": 1, "street": 2, "road": 3}
	roads.sort_custom(func(a, b): return order.get(a.kind, 0) < order.get(b.kind, 0))
	for rd in roads:
		var pts := PackedVector2Array()
		for q in rd.pts: pts.append(Vector2(q[0], q[1]))
		var w: float = rd.w
		var kind: String = rd.kind
		_road_line(pts, w + 14.0, "", st.edge)
		var main := _road_line(pts, w, st.get(kind, "track"))
		if kind in ["trail", "path"]:
			main.modulate.a = 0.8
		# Marquages / ornières selon le revêtement.
		if st.get(kind) == "road" and kind == "road":
			var dash := _road_line(pts, 4.0, "", Color(0.92, 0.78, 0.25, 0.75))
			dash.texture = _dash_tex()
			dash.texture_mode = Line2D.LINE_TEXTURE_TILE
			dash.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			for sgn in [-1.0, 1.0]:
				_road_line(_offset_line(pts, sgn * (w * 0.5 - 7.0)), 2.0, "", Color(0.85, 0.85, 0.8, 0.35))
		elif st.get(kind) in ["track", "gravel"] and kind in ["road", "street", "path"]:
			for sgn in [-1.0, 1.0]:
				_road_line(_offset_line(pts, sgn * w * 0.22), 9.0, "", Color(0.0, 0.0, 0.0, 0.12))

static var _dash: Texture2D
func _dash_tex() -> Texture2D:
	if _dash: return _dash
	var img := Image.create(48, 4, false, Image.FORMAT_RGBA8)
	for x in 48:
		for y in 4:
			img.set_pixel(x, y, Color(1, 1, 1, 1) if x < 26 else Color(1, 1, 1, 0))
	_dash = ImageTexture.create_from_image(img)
	return _dash

## Décale une polyligne perpendiculairement (pour bas-côtés et ornières).
func _offset_line(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var n := (b - a).normalized().orthogonal()
		out.append(pts[i] + n * d)
	return out

# ================================================================ construction
func _build() -> void:
	var w: float = layout.w
	var h: float = layout.h
	var bg := Sprite2D.new()
	bg.texture = Ground.texture(layout.ground)
	bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bg.region_enabled = true
	bg.region_rect = Rect2(-600, -600, w + 1200, h + 1200)
	bg.centered = false
	bg.position = Vector2(-600, -600)
	bg.z_index = -20
	add_child(bg)
	_build_roads()
	for d in layout.decals:
		var s := Sprite2D.new()
		s.texture = load(UIKit.sprite_path(d.key))
		s.position = Vector2(d.x, d.y)
		s.scale = Vector2.ONE * float(d.scale)
		s.flip_h = d.flip
		s.z_index = -15
		s.modulate.a = 0.85
		add_child(s)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	fx = Node2D.new()
	fx.z_index = 40
	add_child(fx)

	astar.region = Rect2i(0, 0, int(ceil(w / NAV)), int(ceil(h / NAV)))
	astar.cell_size = Vector2(NAV, NAV)
	astar.offset = Vector2(NAV / 2.0, NAV / 2.0)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()

	for p in layout.props:
		_add_prop(p)
	for b in layout.bushes:
		var s := Sprite2D.new()
		s.texture = load(UIKit.sprite_path(b.key))
		s.scale = Vector2.ONE * float(b.scale)
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
		s.position = Vector2(b.x, b.y)
		s.material = Vfx.sway_material(3.5 if "tree" in String(b.key) else 2.0, randf() * TAU)
		world.add_child(s)
		add_child(Vfx.drop_shadow(s, 0.55))
		var center := Vector2(b.x, b.y - s.texture.get_height() * float(b.scale) * 0.35)
		bush_list.append({"pos": center, "r": float(b.radius), "sprite": s})

	# Objectifs et butin.
	var okind: String = contract.objective
	var mk := {"crates": "crates", "documents": "documents", "samples": "samples", "cash": "cash_obj", "sabotage": "sabotage"}
	for o in layout.objectives:
		_add_marker(mk[okind], Vector2(o.x, o.y), 0)
	objectives_total = layout.objectives.size()
	for l in layout.loot:
		_add_marker(l.kind, Vector2(l.x, l.y), int(l.value))
	if layout.intel.size() == 2 and DB.INTEL.has(contract.id):
		_add_marker("intel", Vector2(layout.intel[0], layout.intel[1]), 0)
	for hk in layout.hackables:
		var pos := Vector2(hk.x, hk.y)
		if hk.kind == "relay":
			var m := _add_marker("relay", pos, 0)
			hack_points.append({"pos": pos, "kind": "relay", "node": m, "used": false})
		else:
			hack_points.append({"pos": pos, "kind": hk.kind, "node": null, "used": false})
	for c in layout.cameras:
		var sc := SecCamera.new()
		sc.level = self
		sc.position = Vector2(c.x, c.y)
		sc.base_angle = float(c.angle)
		sc.sweep = float(c.sweep)
		sc.z_index = 20
		add_child(sc)
		cameras.append(sc)
		hack_points.append({"pos": sc.position, "kind": "camera", "node": sc, "used": false})

	for e in layout.enemies:
		var en := Enemy.new()
		en.setup(self, e.type, Vector2(e.x, e.y), e.route, float(e.facing))
		world.add_child(en)
		enemies.append(en)

	player = Player.new()
	player.level = self
	player.position = Vector2(layout.spawn[0], layout.spawn[1])
	world.add_child(player)
	player.died.connect(_on_player_died)
	cam = Camera2D.new()
	cam.position = player.position
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.limit_left = -300
	cam.limit_top = -300
	cam.limit_right = int(w) + 300
	cam.limit_bottom = int(h) + 300
	add_child(cam)
	cam.make_current()

func _add_prop(p: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = load(UIKit.sprite_path(p.key))
	s.scale = Vector2.ONE * float(p.scale)
	s.position = Vector2(p.x, p.y)
	if is_zero_approx(float(p.rot)):
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	else:
		s.rotation = float(p.rot)
	world.add_child(s)
	if is_zero_approx(float(p.rot)) and p.kind != "fence":
		add_child(Vfx.drop_shadow(s, 0.55))
	if p.kind == "nature" and ("tree" in String(p.key) or "bush" in String(p.key)):
		s.material = Vfx.sway_material(2.5, randf() * TAU)
	pending_lights.append([p, s])
	if p.kind in ["main", "building", "tower", "vehicle", "van", "nature", "cover"] and is_zero_approx(float(p.rot)):
		var sz: Vector2 = s.texture.get_size() * float(p.scale)
		occluders.append({"sprite": s, "rect": Rect2(p.x - sz.x / 2, p.y - sz.y, sz.x, sz.y - float(p.solid[3]) + 6), "foot": float(p.y)})
	var r := Rect2(p.solid[0], p.solid[1], p.solid[2], p.solid[3])
	var body := StaticBody2D.new()
	body.collision_layer = 1 | (2 if p.blocks_view else 0)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	body.position = r.get_center()
	body.add_child(cs)
	add_child(body)
	var g := r.grow(14)
	var a := Vector2i(floori(g.position.x / NAV), floori(g.position.y / NAV))
	var b := Vector2i(floori(g.end.x / NAV), floori(g.end.y / NAV))
	astar.fill_solid_region(Rect2i(a, b - a + Vector2i.ONE).intersection(astar.region))

func _add_marker(kind: String, pos: Vector2, value: int) -> Marker:
	var m := Marker.new()
	m.setup(kind)
	m.value = value
	m.position = pos
	world.add_child(m)
	markers.append(m)
	return m

# ================================================================ requêtes
func ui_blocking() -> bool:
	return finished or get_tree().paused

func in_bush(p: Vector2) -> bool:
	for b in bush_list:
		if p.distance_to(b.pos) < b.r: return true
	return false

func los(a: Vector2, b: Vector2, low_cover: bool) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 2 | (1 if low_cover else 0))
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func ray_point(a: Vector2, b: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(a, b, 2)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	return b if r.is_empty() else r.position

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / NAV), 0, astar.region.size.x - 1), clampi(int(p.y / NAV), 0, astar.region.size.y - 1))

func _free_cell(c: Vector2i) -> Vector2i:
	if not astar.is_point_solid(c): return c
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if astar.region.has_point(n) and not astar.is_point_solid(n): return n
	return c

func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := astar.get_point_path(_free_cell(_cell(a)), _free_cell(_cell(b)), true)
	if pts.size() > 1: pts.remove_at(0)
	if pts.is_empty(): pts.append(b)
	return pts

func random_free_near(p: Vector2, r: float) -> Vector2:
	for i in 12:
		var q := p + Vector2.from_angle(randf() * TAU) * randf_range(40, r)
		var c := _cell(q)
		if not astar.is_point_solid(c): return q
	return p

func record_path(p: Vector2) -> void:
	if not path_points.is_empty():
		distance += p.distance_to(Vector2(path_points[-1][0], path_points[-1][1]))
	path_points.append([snappedf(p.x, 1), snappedf(p.y, 1)])

# ================================================================ événements
func emit_noise(pos: Vector2, radius: float, kind: String, source: Node = null) -> void:
	if radius <= 0: return
	for e in enemies:
		if e != source: e.hear(pos, radius, kind)
	if source == null and kind != "step":
		_fx_ring(pos, radius)

func shout(pos: Vector2, target: Vector2, src: Node) -> void:
	for e in enemies:
		if e != src and e.alive() and e.state != Enemy.S.ALERT and e.global_position.distance_to(pos) < 420:
			e._investigate_at(target)
			e.meter = maxf(e.meter, 0.6)

func on_detected(e: Enemy) -> void:
	detections += 1
	events.append({"kind": "detected", "x": e.global_position.x, "y": e.global_position.y})
	hud.toast("Repéré par %s !" % e.data.name, UIKit.RED)

func raise_alarm(pos: Vector2, reason: String) -> void:
	alarm_t = 35.0
	if alarm: return
	alarm = true
	Sfx.set_alarm(true)
	alarms += 1
	events.append({"kind": "alarm", "x": pos.x, "y": pos.y})
	hud.toast("ALARME — %s" % reason, UIKit.RED)
	for e in enemies:
		e.hear(pos, 1e9, "alarm")

func on_enemy_down(e: Enemy, ko: bool) -> void:
	if ko: kos += 1
	else: kills += 1
	bodies.append(e)
	events.append({"kind": "ko" if ko else "kill", "x": e.global_position.x, "y": e.global_position.y})
	if not ko:
		hud.toast("Mort provoquée : −%d $" % Scoring.KILL_PENALTY, UIKit.RED)
		Vfx.decal(self, e.global_position, Color(0.3, 0.02, 0.02, 0.6), 26)

func on_player_hurt() -> void:
	hud.hurt_flash()

func _on_player_died() -> void:
	events.append({"kind": "death", "x": player.global_position.x, "y": player.global_position.y})
	await get_tree().create_timer(1.6).timeout
	finish(false, "Vous êtes mort")

# ================================================================ combat
func _shot_sound(wid: String) -> String:
	match wid:
		"sniper": return "shot_sniper"
		"smg": return "shot_smg"
		"p9", "p45", "pistol": return "shot_pistol"
		"shotgun": return "shot_shotgun"
	return "shot_rifle"

func player_shot(from: Vector2, dir: Vector2, rng: float, dmg: float, sil: bool) -> void:
	shots += 1
	Vfx.muzzle(fx, from, dir, sil)
	Sfx.at("shot_sil" if sil else _shot_sound(player.weapon_id()), from, -2.0 if sil else 0.0)
	if player.weapon_id() != "sniper" or true:
		Vfx.casing(self, player.global_position + dir * 10, dir)
	if not sil: hud.shake(2.5 if player.weapon_id() != "sniper" else 6.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * rng, 1 | ENEMY_BIT)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	var end := from + dir * rng
	if not r.is_empty():
		end = r.position
		if r.collider is Enemy:
			hits += 1
			r.collider.hit(dmg, player.global_position)
			Vfx.burst(fx, end, Color(0.7, 0.05, 0.05), 12, 160, 0.45, dir, 35, 5)
			Vfx.decal(self, end + dir * 14, Color(0.35, 0.02, 0.02, 0.55), 12)
			Sfx.at("hit", end, -4.0)
		else:
			_fx_spark(end, Color(1, 0.85, 0.5))
			Vfx.burst(fx, end, Color(1, 0.85, 0.5), 8, 220, 0.3, -dir, 70, 3)
			Vfx.smoke(fx, end, 3, 14, 0.7)
			if randf() < 0.3: Sfx.at("ricochet", end, -8.0, 0.2)
	_fx_tracer(from, end, Color(1, 0.9, 0.6, 0.9))

func enemy_shot(e: Enemy, from: Vector2, dir: Vector2, rng: float, dmg: float) -> void:
	Vfx.muzzle(fx, from, dir, false)
	var near := from.distance_to(player.global_position) < 700
	Sfx.at(_shot_sound(String(e.data.weapon)) if near else "shot_far", from, -3.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * rng, 1 | PLAYER_BIT)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	var end := from + dir * rng
	if not r.is_empty():
		end = r.position
		if r.collider is Player:
			# Chance de toucher : baisse avec la distance et si le joueur bouge.
			var d := from.distance_to(end)
			var chance := clampf(0.62 - d / rng * 0.4, 0.18, 0.62)
			if player.velocity.length() > 40.0: chance *= 0.7
			if randf() < chance:
				r.collider.hurt(dmg)
				Vfx.burst(fx, end, Color(0.7, 0.05, 0.05), 10, 150, 0.4, dir, 35, 5)
				Sfx.at("hit", end, -2.0)
			else:
				end = from + dir * minf(rng, d + 220.0)
		else:
			_fx_spark(end, Color(1, 0.85, 0.5))
			Vfx.burst(fx, end, Color(1, 0.8, 0.5), 6, 200, 0.3, -dir, 70, 3)
	_fx_tracer(from, end, Color(1, 0.55, 0.4, 0.8))

func player_melee(pos: Vector2, dir: Vector2) -> void:
	var best: Enemy = null
	for e in enemies:
		if not e.alive(): continue
		var to: Vector2 = e.global_position - pos
		if to.length() < 58 and absf(dir.angle_to(to)) < 1.2:
			best = e
	_fx_slash(pos + dir * 30, dir)
	if best == null: return
	if best.state != Enemy.S.ALERT:
		best.die(false)
	else:
		best.hit(45, pos)

func try_takedown() -> bool:
	var best: Enemy = null
	var bd := 64.0
	for e in enemies:
		if not e.alive() or e.state == Enemy.S.ALERT or e.sees_player: continue
		var d: float = e.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = e
	if best == null: return false
	player.busy_t = 0.6
	Sfx.at("takedown", best.global_position, 0.0)
	player.rig.kick(-8.0)
	best.die(true)
	emit_noise(player.global_position, 70, "step", player)
	return true

func throw_grenade(from: Vector2, to: Vector2) -> void:
	var g := Node2D.new()
	g.position = from
	g.draw.connect(func(): g.draw_circle(Vector2.ZERO, 6, Color("3d4a2c")); g.draw_circle(Vector2(-2, -2), 2, Color("7a8a5a")); g.draw_circle(Vector2(3, -4), 1.5, Color(1, 0.3, 0.2)))
	fx.add_child(g)
	Sfx.at("swish", from, -6.0)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(g, "position", to, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "rotation", 14.0, 0.55)
	tw.tween_property(g, "scale", Vector2(1.6, 1.6), 0.27).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(g, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func(): Sfx.at("grenade_bounce", to, -4.0))
	tw.chain().tween_interval(0.9)
	tw.tween_callback(func():
		_explode(g.position)
		g.queue_free())

func _explode(p: Vector2) -> void:
	const R := 140.0
	for e in enemies:
		if not e.alive(): continue
		var d: float = e.global_position.distance_to(p)
		if d < R and los(p, e.global_position, false):
			e.hit(110.0 * (1.0 - d / R) + 45.0, p)
	var dp := player.global_position.distance_to(p)
	if dp < R: player.hurt(70.0 * (1.0 - dp / R))
	emit_noise(p, 1100, "gunshot")
	Sfx.at("explosion", p, 2.0, 0.05)
	Vfx.burst(fx, p, Color(1, 0.75, 0.3), 40, 520, 0.6, Vector2.ZERO, 180, 5)
	Vfx.burst(fx, p, Color(0.25, 0.22, 0.2), 24, 300, 1.2, Vector2.ZERO, 180, 7, 200)
	Vfx.smoke(fx, p, 18, 70, 2.6, Color(0.3, 0.28, 0.27, 0.65))
	Vfx.decal(self, p, Color(0.06, 0.05, 0.04, 0.55), 70)
	var bl := Vfx.point_light(Color(1, 0.6, 0.25), 3.0, 900)
	bl.position = p
	add_child(bl)
	var tl := create_tween()
	tl.tween_property(bl, "energy", 0.0, 0.6)
	tl.tween_callback(bl.queue_free)
	var boom := Node2D.new()
	boom.position = p
	var t := [0.0]
	boom.draw.connect(func():
		var k: float = t[0]
		boom.draw_circle(Vector2.ZERO, R * (0.3 + k), Color(1, 0.6, 0.2, 0.6 * (1.0 - k)))
		boom.draw_circle(Vector2.ZERO, R * 0.5 * (0.3 + k), Color(1, 0.95, 0.7, 0.8 * (1.0 - k))))
	fx.add_child(boom)
	var tw := create_tween()
	tw.tween_method(func(v): t[0] = v; boom.queue_redraw(), 0.0, 1.0, 0.45)
	tw.tween_callback(boom.queue_free)
	hud.shake(16.0)

# ================================================================ interactions
func _update_focus() -> void:
	focus = {}
	prompt = ""
	prompt_pos = player.global_position + Vector2(0, -60)
	if player.dead: return
	var pp := player.global_position
	var best := 70.0
	for m in markers:
		if m.taken or m.kind == "relay": continue
		m.highlight = false
		var d: float = m.position.distance_to(pp)
		if d < best:
			best = d
			focus = {"type": "marker", "node": m}
	for b in bodies:
		if b.searched: continue
		var d: float = b.global_position.distance_to(pp)
		if d < minf(best, 50.0):
			best = d
			focus = {"type": "body", "node": b}
	var ex := Vector2(layout.extract[0], layout.extract[1])
	if pp.distance_to(ex) < 130 and focus.is_empty():
		focus = {"type": "extract"}
	match focus.get("type", ""):
		"marker":
			var m: Marker = focus.node
			m.highlight = true
			prompt_pos = m.global_position + Vector2(0, -64)
			prompt = {
				"crates": "[E] Récupérer la caisse", "samples": "[E] Récupérer les échantillons", "documents": "[E] Voler les registres",
				"cash_obj": "[E] Vider le coffre", "cash": "[E] Ramasser %s" % UIKit.money(m.value), "ammo": "[E] Munitions",
				"intel": "[E] Lire le dossier", "sabotage": "[H] Pirater le relais",
			}.get(m.kind, "[E]")
		"body":
			prompt = "[E] Fouiller le corps"
			prompt_pos = focus.node.global_position + Vector2(0, -30)
		"extract":
			prompt_pos = ex + Vector2(0, -70)
			if objectives_done >= objectives_total: prompt = "[E] Partir — mission accomplie"
			elif abort_t > 0: prompt = "[E] Confirmer : abandonner la mission"
			else: prompt = "[E] Abandonner la mission"
	# Neutralisation possible ?
	if prompt == "":
		for e in enemies:
			if e.alive() and e.state != Enemy.S.ALERT and not e.sees_player and e.global_position.distance_to(pp) < 64:
				prompt = "[F] Neutraliser (non létal)"
				prompt_pos = e.global_position + Vector2(0, -96)
				break
	if prompt == "":
		var hp := _nearest_hack()
		if not hp.is_empty():
			var names := {"camera": "caméra", "generator": "générateur (leurre)", "relay": "relais radio (scan)"}
			prompt = "[H] Pirater : %s — %d restant(s)" % [names[hp.kind], player.hacks]
			prompt_pos = hp.pos + Vector2(0, -50)

## Les actions importantes (objectifs, extraction) se maintiennent.
func needs_hold() -> bool:
	match focus.get("type", ""):
		"marker": return focus.node.kind in ["crates", "samples", "documents", "cash_obj"]
		"extract": return true
	return false

func _update_hold(dt: float) -> void:
	if hold_t <= 0.0: return
	if not Input.is_action_pressed("interact") or not needs_hold():
		hold_t = 0.0
		return
	hold_t += dt
	if hold_t >= HOLD:
		hold_t = 0.0
		_interact()

func _nearest_hack() -> Dictionary:
	var best := {}
	var bd := player.hack_range
	for hp in hack_points:
		if hp.used and hp.kind != "camera": continue
		if hp.kind == "camera" and hp.node.disabled_t > 0: continue
		var d: float = hp.pos.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = hp
	return best

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not finished:
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if ui_blocking() or player.dead: return
	if event.is_action_pressed("interact"):
		if needs_hold(): hold_t = 0.001
		else: _interact()
	elif event.is_action_pressed("takedown"): try_takedown()
	elif event.is_action_pressed("hack"): _hack()

func _interact() -> void:
	match focus.get("type", ""):
		"marker":
			var m: Marker = focus.node
			match m.kind:
				"sabotage":
					return
				"cash":
					Sfx.ui("buy", -4.0)
					loot_value += m.value
					hud.toast("+%s" % UIKit.money(m.value), UIKit.GREEN)
				"ammo":
					Sfx.at("reload", m.position, -2.0)
					player.add_ammo()
					hud.toast("Munitions récupérées", UIKit.BLUE)
				"intel":
					Sfx.ui("notify", -2.0)
					intel_found = true
					var info: Dictionary = DB.INTEL[contract.id]
					hud.show_intel(info.title, info.body)
				_:
					_objective_done()
			m.taken = true
			Vfx.burst(fx, m.position, Color(1, 0.85, 0.4), 18, 160, 0.6, Vector2.UP, 70, 4)
			m.queue_redraw()
		"body":
			var b: Enemy = focus.node
			b.searched = true
			Sfx.ui("buy", -6.0)
			var cash := randi_range(2, 6) * 10
			loot_value += cash
			var w: Dictionary = player.weapon()
			if int(w.get("mag", 0)) > 0:
				player.ammo[player.weapon_id()].reserve += int(w.mag) / 2
				player.weapon_changed.emit()
			hud.toast("Fouille : +%s et des munitions" % UIKit.money(cash), UIKit.GREEN)
		"extract":
			if objectives_done >= objectives_total:
				finish(true, "Extraction réussie")
			elif abort_t > 0:
				finish(false, "Mission abandonnée")
			else:
				abort_t = 2.5

func _objective_done() -> void:
	objectives_done += 1
	Sfx.ui("achievement" if objectives_done >= objectives_total else "equip", -2.0)
	if objectives_done >= objectives_total:
		hud.toast("Objectif accompli — rejoignez le van", UIKit.GOLD)
	else:
		hud.toast("Objectif : %d / %d" % [objectives_done, objectives_total], UIKit.GOLD)

func _hack() -> void:
	# Relais à saboter (objectif) : pas de charge requise.
	if focus.get("type", "") == "marker" and focus.node.kind == "sabotage":
		focus.node.taken = true
		_fx_ring(focus.node.position, 90)
		_objective_done()
		return
	var hp := _nearest_hack()
	if hp.is_empty(): return
	if player.hacks <= 0:
		hud.toast("Plus de piratage disponible", UIKit.MUTED)
		return
	player.hacks -= 1
	Sfx.at("hack", hp.pos, -2.0)
	match hp.kind:
		"camera":
			hp.node.disabled_t = 25.0
			hud.toast("Caméra coupée 25 s", UIKit.BLUE)
		"generator":
			hp.used = true
			emit_noise(hp.pos, 560, "distraction", player)
			_fx_ring(hp.pos, 560)
			_fx_spark(hp.pos + Vector2(0, -20), Color(0.5, 0.8, 1))
			hud.toast("Générateur en surcharge : les gardes vont voir", UIKit.BLUE)
		"relay":
			hp.used = true
			for e in enemies:
				if e.alive(): e.marked_t = 14.0
			hud.toast("Scan radio : ennemis marqués 14 s", UIKit.BLUE)
	player.weapon_changed.emit()

# ================================================================ boucle
func _process(dt: float) -> void:
	if finished: return
	time += dt
	abort_t = maxf(0.0, abort_t - dt)
	if alarm:
		alarm_t -= dt
		var anyone_alert := enemies.any(func(e): return e.state == Enemy.S.ALERT)
		if anyone_alert: alarm_t = maxf(alarm_t, 10.0)
		if alarm_t <= 0:
			alarm = false
			Sfx.set_alarm(false)
			hud.toast("L'alarme retombe… les gardes restent sur leurs gardes", UIKit.MUTED)
	# Brouillard : on ne voit que ce que le mercenaire voit.
	var pp := player.global_position
	for e in enemies:
		var vis: bool
		if not e.alive():
			vis = e.global_position.distance_to(pp) < 900
		else:
			vis = e.marked_t > 0 or (e.global_position.distance_to(pp) < 760 and los(pp, e.global_position, false))
		e.shown = move_toward(e.shown, 1.0 if vis else 0.0, dt * 5.0)
		e.modulate.a = e.shown
	# Décors devant le joueur : ils deviennent translucides.
	for o in occluders:
		var behind: bool = o.rect.has_point(pp + Vector2(0, -20)) and pp.y < o.foot
		var spr: Sprite2D = o.sprite
		spr.modulate.a = move_toward(spr.modulate.a, 0.42 if behind else 1.0, dt * 5.0)
	for b in bush_list:
		var inside: bool = pp.distance_to(b.pos) < b.r
		b.sprite.modulate.a = move_toward(b.sprite.modulate.a, 0.45 if inside else 1.0, dt * 4)
	for f in flicker:
		var l: PointLight2D = f.light
		l.energy = f.base * (1.0 + f.amp * (sin(time * f.speed + f.phase) * 0.6 + sin(time * f.speed * 2.3 + f.phase) * 0.4))
	_update_focus()
	_update_hold(dt)
	# Caméra avec anticipation vers le viseur.
	var look := (get_global_mouse_position() - pp).limit_length(600.0) * 0.28
	cam.position = pp + look

# ================================================================ fin
func finish(success: bool, reason: String) -> void:
	if finished: return
	finished = true
	Sfx.set_alarm(false)
	Sfx.play_music("")
	Sfx.ui("success" if success else "error", -2.0)
	var r := Scoring.evaluate({
		"success": success, "kills": kills, "kos": kos, "detections": detections, "alarms": alarms,
		"enemies": enemies.size(), "loot": loot_value, "reward": int(contract.reward), "bonus": int(contract.bonus)})
	r.contract = contract.id
	r.reason = reason
	r.time = time
	r.distance = distance
	r.path = path_points
	r.events = events
	r.shots = shots
	r.hits = hits
	r.intel_found = intel_found
	r.objectives = "%d / %d" % [objectives_done, objectives_total]
	r.map = {"w": layout.w, "h": layout.h, "ground": layout.ground,
		"rects": layout.props.map(func(p): return p.solid), "compound": layout.compound,
		"spawn": layout.spawn, "extract": layout.extract}
	Game.apply_result(r)
	hud.toast(reason, UIKit.GOLD if success else UIKit.RED)
	await get_tree().create_timer(1.2).timeout
	Game.goto("res://scenes/debrief.tscn")

func toggle_pause() -> void:
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
		get_tree().paused = false
		return
	get_tree().paused = true
	pause_menu = load("res://scripts/ui/pause_menu.gd").new()
	pause_menu.mission = self
	hud.add_child(pause_menu)

# ================================================================ effets
func _fx_tracer(a: Vector2, b: Vector2, col: Color) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([a, b])
	l.width = 2.0
	l.default_color = col
	fx.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.12)
	tw.tween_callback(l.queue_free)

func _fx_spark(p: Vector2, col: Color) -> void:
	var n := Node2D.new()
	n.position = p
	n.draw.connect(func():
		for i in 6:
			var d := Vector2.from_angle(i * TAU / 6.0 + 0.3)
			n.draw_line(d * 3, d * 11, col, 2))
	fx.add_child(n)
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.2)
	tw.tween_callback(n.queue_free)

func _fx_slash(p: Vector2, dir: Vector2) -> void:
	var n := Node2D.new()
	n.position = p
	n.draw.connect(func(): n.draw_arc(Vector2.ZERO, 22, dir.angle() - 1.0, dir.angle() + 1.0, 12, Color(1, 1, 1, 0.8), 3))
	fx.add_child(n)
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.18)
	tw.tween_callback(n.queue_free)

func _fx_ring(p: Vector2, r: float) -> void:
	var n := Node2D.new()
	n.position = p
	var k := [0.0]
	n.draw.connect(func(): n.draw_arc(Vector2.ZERO, r * k[0], 0, TAU, 64, Color(0.85, 0.9, 1.0, 0.35 * (1.0 - k[0])), 2))
	fx.add_child(n)
	var tw := create_tween()
	tw.tween_method(func(v): k[0] = v; n.queue_redraw(), 0.0, 1.0, 0.6)
	tw.tween_callback(n.queue_free)


# Aide pour les tests automatiques : place le joueur face à l'ennemi le plus proche.
func _autotest_near_enemy() -> void:
	var best: Node2D = null
	for e in enemies:
		if best == null or e.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = e
	if best:
		var p: Vector2 = random_free_near(best.global_position + Vector2(0, 160), 80)
		player.global_position = p
		get_viewport().warp_mouse(Vector2(800, 450) + (best.global_position - p))

func _autotest_near_objective() -> void:
	for m in markers:
		if m.kind in ["crates", "samples", "documents", "cash_obj"] and not m.taken:
			player.global_position = m.global_position + Vector2(30, 20)
			return
