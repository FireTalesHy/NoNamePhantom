class_name Enemy
extends CharacterBody2D
## Garde ennemi : patrouille, perception, enquête, combat, recherche.

enum S { PATROL, GUARD, SUSPICIOUS, INVESTIGATE, DISTRACTED, ALERT, SEARCH, KO, DEAD }

const SPRITE_H := 68.0
const RAYS := 18

var level: Node
var type := ""
var data := {}
var wdata := {}
var hp := 100.0
var state := S.PATROL
var facing := 0.0
var meter := 0.0             ## 0..1 détection du joueur
var last_known := Vector2.ZERO
var route: Array = []        ## Array[Vector2]
var route_i := 0
var home := Vector2.ZERO
var home_facing := 0.0
var path := PackedVector2Array()
var path_i := 0
var wait_t := 0.0
var state_t := 0.0
var fire_t := 0.0
var burst := 0
var reaction := 0.0
var sees_player := false
var alert_t := 0.0           ## temps passé en alerte (appel radio)
var lost_t := 0.0
var marked_t := 0.0
var shown := 0.0             ## opacité (brouillard)
var discovered := false      ## corps déjà découvert
var searched := false        ## corps déjà fouillé
var look_t := 0.0
var cone := PackedVector2Array()
var body_check_t := 0.0
var sprite: Sprite2D
var rig: CharRig
var cone_node: Node2D
var hit_from := Vector2.ZERO

func setup(lvl: Node, t: String, pos: Vector2, rt: Array, face: float) -> void:
	level = lvl
	type = t
	data = DB.ENEMIES[t]
	wdata = DB.ENEMY_WEAPONS[data.weapon]
	hp = float(data.hp)
	position = pos
	home = pos
	facing = face
	home_facing = face
	for p in rt: route.append(Vector2(p[0], p[1]))
	if not route.is_empty(): route.push_front(pos)
	state = S.PATROL if route.size() > 1 else S.GUARD

func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14
	shape.shape = c
	add_child(shape)
	rig = CharRig.new()
	rig.fx_parent = level.fx
	sprite = rig.sprite
	rig.set_texture(load("res://assets/sprites/%s.png" % data.sprite), 74.0 * (1.15 if data.get("boss", false) else 1.0))
	add_child(rig)
	cone_node = Node2D.new()
	cone_node.z_index = -8
	cone_node.draw.connect(_draw_cone)
	add_child(cone_node)
	modulate.a = 0.0

func alive() -> bool:
	return state != S.DEAD and state != S.KO

func aware() -> bool:
	return state == S.ALERT

func view_range() -> float:
	var r := float(data.view)
	if level.alarm: r *= 1.25
	if state == S.ALERT or state == S.SEARCH: r *= 1.3
	return r

func fov() -> float:
	var f := deg_to_rad(float(data.fov))
	if level.alarm or state == S.SEARCH: f *= 1.25
	return f

func can_see(p: Vector2, low_cover := false) -> bool:
	var to := p - global_position
	var d := to.length()
	if d > view_range(): return false
	var close := d < 60.0
	if not close and absf(angle_difference(facing, to.angle())) > fov() * 0.5: return false
	return level.los(global_position, p, low_cover)

# ---------------------------------------------------------------- boucle
func _physics_process(dt: float) -> void:
	if not alive():
		return
	state_t += dt
	marked_t = maxf(0.0, marked_t - dt)
	_perceive(dt)
	match state:
		S.PATROL: _patrol(dt)
		S.GUARD: _guard(dt)
		S.SUSPICIOUS: _suspicious(dt)
		S.INVESTIGATE, S.DISTRACTED: _investigate(dt)
		S.ALERT: _alert(dt)
		S.SEARCH: _search(dt)
	move_and_slide()
	rig.animate(dt, velocity, float(data.speed), facing)
	_update_cone()
	queue_redraw()
	cone_node.queue_redraw()

func _perceive(dt: float) -> void:
	var pl: Player = level.player
	sees_player = false
	if pl == null or pl.dead: return
	var low_cover := pl.sneaking
	if can_see(pl.global_position, low_cover):
		var d := global_position.distance_to(pl.global_position)
		var closeness := clampf(d / view_range(), 0.0, 1.0)
		var rate := lerpf(3.2, 0.45, closeness) * pl.visibility()
		if level.alarm: rate *= 1.6
		if state == S.ALERT or state == S.SEARCH: rate *= 3.0
		if d < 70 and not pl.sneaking: rate = 99.0
		# Dans un buisson et immobile : quasi invisible au-delà de 80 px.
		if pl.in_bush and pl.velocity.length() < 10 and d > 80: rate *= 0.15
		meter = minf(1.0, meter + rate * dt)
		if meter > 0.2 or state == S.ALERT:
			sees_player = meter >= 1.0 or state == S.ALERT
			last_known = pl.global_position
		if meter >= 1.0 and state != S.ALERT:
			_go_alert(true)
		elif meter > 0.3 and state in [S.PATROL, S.GUARD]:
			_set_state(S.SUSPICIOUS)
	elif state != S.ALERT:
		meter = maxf(0.0, meter - 0.22 * dt)
	# Corps découverts.
	body_check_t -= dt
	if body_check_t <= 0 and state != S.ALERT:
		body_check_t = 0.4
		for b in level.bodies:
			if b != self and not b.discovered and can_see(b.global_position):
				b.discovered = true
				level.raise_alarm(b.global_position, "Corps découvert")
				_investigate_at(b.global_position, S.INVESTIGATE)
				break

func _set_state(s: int) -> void:
	state = s
	state_t = 0.0
	path = PackedVector2Array()
	path_i = 0
	wait_t = 0.0

func _go_alert(seen: bool) -> void:
	var was := state
	_set_state(S.ALERT)
	meter = 1.0
	reaction = randf_range(0.6, 1.0)
	alert_t = 0.0
	lost_t = 0.0
	if was != S.ALERT:
		Sfx.at("spotted", global_position, -6.0, 0.05)
	if seen and was != S.ALERT:
		level.on_detected(self)
	level.shout(global_position, last_known, self)

func _investigate_at(p: Vector2, s := S.INVESTIGATE) -> void:
	if state == S.ALERT: return
	last_known = p
	_set_state(s)
	look_t = 3.5

# ---------------------------------------------------------------- états
func _walk_to(target: Vector2, speed: float) -> bool:
	if path.is_empty() or path[path.size() - 1].distance_to(target) > 40:
		path = level.find_path(global_position, target)
		path_i = 0
	while path_i < path.size() and global_position.distance_to(path[path_i]) < 12:
		path_i += 1
	if path_i >= path.size():
		velocity = Vector2.ZERO
		return true
	var dir := (path[path_i] - global_position).normalized()
	velocity = dir * speed
	facing = lerp_angle(facing, dir.angle(), 0.18)
	return false

func _turn_to(a: float, w := 0.12) -> void:
	facing = lerp_angle(facing, a, w)

func _patrol(dt: float) -> void:
	if wait_t > 0:
		wait_t -= dt
		velocity = Vector2.ZERO
		_turn_to(facing + sin(state_t * 1.3) * 0.04, 1.0)
		return
	var target: Vector2 = route[route_i]
	if _walk_to(target, float(data.speed) * 0.55):
		route_i = (route_i + 1) % route.size()
		wait_t = randf_range(1.5, 3.5)
		path = PackedVector2Array()

func _guard(dt: float) -> void:
	if global_position.distance_to(home) > 24:
		_walk_to(home, float(data.speed) * 0.55)
		return
	velocity = Vector2.ZERO
	# Balaye du regard autour de sa direction d'origine.
	_turn_to(home_facing + sin(state_t * 0.6) * 0.9, 0.05)

func _suspicious(dt: float) -> void:
	velocity = Vector2.ZERO
	_turn_to((last_known - global_position).angle(), 0.1)
	if state_t > 1.6:
		_investigate_at(last_known)

func _investigate(dt: float) -> void:
	var spd := float(data.speed) * (0.8 if state == S.DISTRACTED else 0.65)
	if global_position.distance_to(last_known) > 36:
		if _walk_to(last_known, spd) and state_t > 12:
			look_t = 0
	else:
		velocity = Vector2.ZERO
		look_t -= dt
		_turn_to(facing + 0.05, 1.0)
		if look_t <= 0:
			_return_home()
	if state_t > 20: _return_home()

func _return_home() -> void:
	meter = 0.0
	_set_state(S.PATROL if route.size() > 1 else S.GUARD)

func _alert(dt: float) -> void:
	alert_t += dt
	if alert_t > 2.5 and not level.alarm:
		level.raise_alarm(last_known, "Alerte radio")
	var pl: Player = level.player
	if sees_player and not pl.dead:
		lost_t = 0.0
		var to := pl.global_position - global_position
		_turn_to(to.angle(), 0.25)
		var d := to.length()
		var rng: float = float(wdata.range)
		if d > rng * 0.85:
			_walk_to(pl.global_position, float(data.speed))
		else:
			# Léger déplacement latéral en combat.
			velocity = to.normalized().orthogonal() * sin(state_t * 1.7) * 40.0
		reaction -= dt
		if reaction <= 0 and d <= rng and absf(angle_difference(facing, to.angle())) < 0.3:
			_fire(dt)
	else:
		lost_t += dt
		if _walk_to(last_known, float(data.speed)) or lost_t > 7.0:
			_set_state(S.SEARCH)
			meter = 0.6

func _fire(dt: float) -> void:
	fire_t -= dt
	if fire_t > 0: return
	if burst <= 0:
		burst = int(wdata.burst)
	burst -= 1
	fire_t = float(wdata.rate) if burst > 0 else float(wdata.rate) + randf_range(0.5, 1.1)
	for i in int(wdata.pellets):
		var spread := deg_to_rad(float(wdata.spread))
		var dir := Vector2.from_angle(facing + randf_range(-spread, spread))
		level.enemy_shot(self, global_position + Vector2(0, -30) + dir * 26, dir, float(wdata.range), float(wdata.damage))
	level.emit_noise(global_position, 600.0, "gunshot", self)

func _search(dt: float) -> void:
	if wait_t > 0:
		wait_t -= dt
		velocity = Vector2.ZERO
		_turn_to(facing + 0.06, 1.0)
	elif _walk_to(last_known, float(data.speed) * 0.7):
		wait_t = 1.5
		last_known = level.random_free_near(last_known, 220.0)
		path = PackedVector2Array()
	if state_t > 14.0 and not level.alarm:
		_return_home()

# ---------------------------------------------------------------- stimuli
func hear(pos: Vector2, radius: float, kind: String) -> void:
	if not alive(): return
	var d := global_position.distance_to(pos)
	if d > radius: return
	match kind:
		"gunshot":
			if state == S.ALERT:
				return
			if d < radius * 0.45:
				last_known = pos
				_go_alert(false)
			else:
				_investigate_at(pos)
				meter = maxf(meter, 0.5)
		"distraction":
			if state != S.ALERT:
				_investigate_at(pos, S.DISTRACTED)
				look_t = 5.0
		"step":
			if state in [S.PATROL, S.GUARD]:
				last_known = pos
				_set_state(S.SUSPICIOUS)
				meter = maxf(meter, 0.35)
		"alarm":
			if state != S.ALERT:
				last_known = pos
				_set_state(S.SEARCH)

func hit(dmg: float, from: Vector2) -> void:
	if not alive(): return
	if state != S.ALERT:
		dmg *= 2.0   # attaque surprise
	hp -= dmg
	hit_from = from
	rig.hit()
	if hp <= 0:
		die(false)
		return
	last_known = from
	_go_alert(false)

func die(knockout: bool) -> void:
	state = S.KO if knockout else S.DEAD
	velocity = Vector2.ZERO
	collision_layer = 0
	var away := global_position - hit_from if hit_from != Vector2.ZERO else -Vector2.from_angle(facing)
	rig.fall(away, knockout)
	cone = PackedVector2Array()
	cone_node.queue_redraw()
	z_index = -1
	level.on_enemy_down(self, knockout)
	queue_redraw()

# ---------------------------------------------------------------- dessin
func _update_cone() -> void:
	if shown < 0.05:
		cone = PackedVector2Array()
		return
	var pts := PackedVector2Array([Vector2.ZERO])
	var r := view_range()
	var f := fov()
	for i in RAYS + 1:
		var a := facing - f * 0.5 + f * i / RAYS
		var end := global_position + Vector2.from_angle(a) * r
		var hit: Vector2 = level.ray_point(global_position, end)
		pts.append(hit - global_position)
	cone = pts

func _draw() -> void:
	if not alive():
		return
	# Indicateur au-dessus de la tête.
	var top := Vector2(0, -92)
	if state == S.ALERT:
		var pop := 1.0 + maxf(0.0, 0.5 - state_t) * 1.6
		var bob := sin(state_t * 8.0) * 2.0
		draw_set_transform(top + Vector2(0, bob), 0, Vector2(pop, pop))
		draw_circle(Vector2(0, -10), 15, Color(0.1, 0.02, 0.02, 0.75))
		draw_string(UIKit.title_font, Vector2(-7, 2), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 30, UIKit.RED)
		draw_set_transform(Vector2.ZERO)
	elif meter > 0.02:
		draw_arc(top + Vector2(0, -8), 11, -PI / 2, -PI / 2 + TAU * meter, 24, UIKit.GOLD, 4)
		if state in [S.SUSPICIOUS, S.INVESTIGATE, S.SEARCH, S.DISTRACTED]:
			draw_string(UIKit.title_font, top + Vector2(-5, 2), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 20, UIKit.GOLD)
	if marked_t > 0:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
		draw_arc(Vector2.ZERO, 34, 0, TAU, 32, Color(UIKit.RED, 0.85), 3)
		draw_set_transform(Vector2.ZERO)

func _draw_cone() -> void:
	if not alive(): return
	if cone.size() > 2:
		var col := Color(1, 0.97, 0.85, 0.16)
		if state == S.ALERT: col = Color(UIKit.RED, 0.34)
		elif state in [S.SUSPICIOUS, S.INVESTIGATE, S.SEARCH, S.DISTRACTED] or meter > 0.1:
			col = Color(UIKit.GOLD, 0.22 + meter * 0.14)
		# Dégradé : opaque près du garde, transparent au bout du regard.
		var cols := PackedColorArray()
		var r := view_range()
		for i in cone.size():
			var k := cone[i].length() / r
			cols.append(Color(col, col.a * (1.0 - k * 0.92)))
		cone_node.draw_polygon(cone, cols)
		cone_node.draw_polyline(cone.slice(1), Color(col, col.a * 0.5), 1.0)
