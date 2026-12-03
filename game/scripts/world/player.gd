class_name Player
extends CharacterBody2D
## Le mercenaire. En mode « hub », pas d'armes ni de bruit.

signal died
signal weapon_changed

const SPRITE_H := 66.0

var level: Node   # Level
var combat := true
var hp := 100.0
var armor := 0.0
var max_armor := 0.0
var slots: Array = []          ## ids d'armes : principale, secondaire, corps à corps
var slot := 0
var ammo := {}                 ## id -> {mag, reserve}
var fire_cd := 0.0
var reload_t := 0.0
var grenades := 2
var hacks := 2
var hack_range := 150.0
var base_speed := 200.0
var stealth := 50
var sneaking := false
var in_bush := false
var dead := false
var busy_t := 0.0              ## immobilisé (neutralisation, fouille)
var step_t := 0.0
var flash_t := 0.0
var pose_override_t := 0.0
var aim := Vector2.RIGHT
var path_t := 0.0

var sprite: Sprite2D
var rig: CharRig
var textures := {}

func _ready() -> void:
	collision_layer = 1 << 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 13
	shape.shape = c
	add_child(shape)
	for k in ["rifle", "sniper", "pistol", "knife", "grenade"]:
		textures[k] = load("res://assets/sprites/player_%s.png" % k)
	rig = CharRig.new(Color(0.75, 0.9, 1.0, 0.5) if combat else Color(0, 0, 0, 0))
	sprite = rig.sprite
	add_child(rig)
	if level and "fx" in level: rig.fx_parent = level.fx
	_setup_from_loadout()
	_update_pose()

func _setup_from_loadout() -> void:
	var st: Dictionary = Game.stats()
	stealth = st.stealth
	base_speed = 210.0 * (0.62 + st.speed / 100.0 * 0.6)
	slots = [Game.equipped.primary, Game.equipped.secondary, Game.equipped.melee]
	var ammo_mul := 0.7 if Game.has_gear("hack") else 1.0
	for id in slots:
		var w: Dictionary = Game.item(id).get("weapon", {})
		ammo[id] = {"mag": int(w.get("mag", 0)), "reserve": int(round(int(w.get("reserve", 0)) * ammo_mul))}
	grenades = 2 + (2 if Game.has_gear("grenades") else 0)
	hacks = 2 + (3 if Game.has_gear("hack") else 0)
	hack_range = 150.0 * (2.0 if Game.has_gear("hack") else 1.0)
	max_armor = 60.0 if Game.has_gear("vest") else 0.0
	armor = max_armor

func weapon_id() -> String:
	return slots[slot]

func weapon() -> Dictionary:
	return Game.item(weapon_id()).get("weapon", {})

func silenced() -> bool:
	if slot == 0: return Game.equipped.sil_primary != ""
	if slot == 1: return Game.equipped.sil_secondary != ""
	return true

func _update_pose() -> void:
	var pose := "rifle"
	if pose_override_t > 0: pose = "grenade"
	elif not combat: pose = "rifle"
	else: pose = Game.item(weapon_id()).get("pose", "rifle")
	sprite.texture = textures[pose]
	var s := SPRITE_H / sprite.texture.get_height()
	sprite.scale = Vector2(s, s)

## Facteur de visibilité (1 = normal, plus bas = plus discret).
func visibility() -> float:
	var v := 1.35 - stealth / 100.0
	if sneaking: v *= 0.55
	elif velocity.length() > 60: v *= 1.15
	if in_bush: v *= 0.3
	return maxf(v, 0.05)

func _physics_process(dt: float) -> void:
	if dead: return
	fire_cd = maxf(0.0, fire_cd - dt)
	flash_t = maxf(0.0, flash_t - dt)
	if pose_override_t > 0:
		pose_override_t -= dt
		if pose_override_t <= 0: _update_pose()
	if reload_t > 0:
		reload_t -= dt
		if reload_t <= 0: _finish_reload()
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if busy_t > 0 or (level and level.ui_blocking()):
		busy_t -= dt
		input = Vector2.ZERO
	sneaking = Input.is_action_pressed("sneak")
	var speed := base_speed * (0.45 if sneaking else 1.0)
	velocity = input * speed
	move_and_slide()
	aim = (get_global_mouse_position() - global_position)
	if aim.length() > 4:
		sprite.rotation = aim.angle() - PI / 2
	rig.animate(dt, velocity, base_speed, aim.angle())
	if level:
		in_bush = level.in_bush(global_position)
	# Bruit de pas.
	if combat and velocity.length() > 20 and not sneaking:
		step_t -= dt
		if step_t <= 0:
			step_t = 0.35
			Sfx.at("step%d" % (randi() % 3), global_position, -8.0 if Game.has_gear("boots") else -3.0, 0.15)
			var r := 110.0 * (0.4 if Game.has_gear("boots") else 1.0) * (1.4 if Game.has_gear("stims") else 1.0)
			level.emit_noise(global_position, r, "step")
	path_t -= dt
	if path_t <= 0 and level:
		path_t = 0.25
		level.record_path(global_position)
	if combat and not level.ui_blocking():
		_combat_input()

func _combat_input() -> void:
	if busy_t > 0: return
	for i in 3:
		if Input.is_action_just_pressed("slot%d" % (i + 1)): switch_to(i)
	if Input.is_action_just_pressed("reload"): start_reload()
	var w := weapon()
	var want_fire := Input.is_action_pressed("fire") if w.get("auto", false) else Input.is_action_just_pressed("fire")
	if want_fire and fire_cd <= 0 and reload_t <= 0:
		if weapon_id() == Game.equipped.melee: melee()
		else: shoot()
	if Input.is_action_just_pressed("grenade"): throw_grenade()

func _unhandled_input(event: InputEvent) -> void:
	if not combat or dead: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: switch_to((slot + 2) % 3)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: switch_to((slot + 1) % 3)

func switch_to(i: int) -> void:
	if i == slot: return
	slot = i
	reload_t = 0
	fire_cd = 0.25
	_update_pose()
	weapon_changed.emit()

func start_reload() -> void:
	var a: Dictionary = ammo[weapon_id()]
	var w := weapon()
	if int(w.get("mag", 0)) == 0 or a.mag >= int(w.mag) or a.reserve <= 0 or reload_t > 0: return
	reload_t = 2.2 if weapon_id() == "sniper" else (1.2 if slot == 1 else 1.6)
	Sfx.at("reload", global_position, -4.0, 0.05)
	weapon_changed.emit()

func _finish_reload() -> void:
	var a: Dictionary = ammo[weapon_id()]
	var need := int(weapon().mag) - int(a.mag)
	var take := mini(need, int(a.reserve))
	a.mag += take
	a.reserve -= take
	weapon_changed.emit()

func shoot() -> void:
	var a: Dictionary = ammo[weapon_id()]
	if a.mag <= 0:
		Sfx.at("dry", global_position, -4.0)
		start_reload()
		return
	var w := weapon()
	a.mag -= 1
	fire_cd = float(w.rate)
	var spread := deg_to_rad(float(w.spread) * (1.8 if velocity.length() > 40 else 1.0))
	var dir := aim.normalized().rotated(randf_range(-spread, spread))
	var dmg := float(w.damage)
	if silenced() and slot < 2: dmg *= 0.9
	rig.kick(7.0 if weapon_id() == "sniper" else 4.0)
	level.player_shot(global_position + dir * 28, dir, float(w.range), dmg, silenced())
	level.emit_noise(global_position, float(w.noise_sil) if silenced() else float(w.noise), "gunshot")
	if a.mag == 0: start_reload()
	weapon_changed.emit()

func melee() -> void:
	fire_cd = 0.45
	Sfx.at("swish", global_position, -2.0)
	rig.kick(-6.0)
	level.player_melee(global_position, aim.normalized())

func throw_grenade() -> void:
	if grenades <= 0: return
	grenades -= 1
	pose_override_t = 0.5
	_update_pose()
	var target := global_position + aim.limit_length(340.0)
	level.throw_grenade(global_position, target)
	weapon_changed.emit()

func hurt(dmg: float) -> void:
	if dead: return
	if armor > 0:
		var absorbed := minf(armor, dmg * 0.6)
		armor -= absorbed
		dmg -= absorbed
	hp -= dmg
	flash_t = 0.12
	rig.hit()
	if level: level.on_player_hurt()
	if hp <= 0:
		hp = 0
		dead = true
		rig.fall(-aim, false)
		died.emit()

func add_ammo() -> void:
	for id in slots:
		var w: Dictionary = Game.item(id).get("weapon", {})
		if int(w.get("mag", 0)) > 0:
			ammo[id].reserve += int(w.mag)
	weapon_changed.emit()
