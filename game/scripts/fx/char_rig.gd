class_name CharRig
extends Node2D
## Animation procédurale d'un personnage dessiné en vue 3/4 (sprite unique, debout).
## Les pieds sont à l'origine du nœud (tri par profondeur correct).
## Marche : jambes qui se lèvent en alternance (shader), rebond, balancement des bras.
## Respiration à l'arrêt, recul au tir, éclair d'impact, chute à la mort.

const HEIGHT := 74.0

var body: Node2D
var sprite: Sprite2D
var shadow: Sprite2D
var walk_phase := 0.0
var walk_amt := 0.0
var breathe := 0.0
var recoil := 0.0
var flash := 0.0
var dust_t := 0.0
var dead := false
var fx_parent: Node
var face_right := true
var _mat: ShaderMaterial

func _init(outline := Color(0, 0, 0, 0)) -> void:
	shadow = Vfx.blob_shadow(22)
	add_child(shadow)
	body = Node2D.new()
	add_child(body)
	sprite = Sprite2D.new()
	_mat = Vfx.flash_material(outline)
	sprite.material = _mat
	body.add_child(sprite)
	breathe = randf() * TAU

## Choisit la texture et la met à l'échelle, pieds à l'origine.
func set_texture(tex: Texture2D, height := HEIGHT) -> void:
	sprite.texture = tex
	var s := height / tex.get_height()
	sprite.scale = Vector2(s, s)
	sprite.offset = Vector2(0, -tex.get_height() * 0.47)

## À appeler à chaque image. `facing` : direction du regard (radians).
func animate(dt: float, vel: Vector2, ref_speed: float, facing: float) -> void:
	if dead: return
	var spd := vel.length()
	var k := clampf(spd / maxf(ref_speed, 1.0), 0.0, 1.3)
	walk_amt = lerpf(walk_amt, 1.0 if k > 0.05 else 0.0, dt * 10.0)
	breathe += dt * 2.2
	if k > 0.05:
		walk_phase += dt * (8.0 + 6.0 * k)
	var fx := cos(facing)
	if absf(fx) > 0.2: face_right = fx > 0
	sprite.flip_h = not face_right
	var step := sin(walk_phase)
	var bob := absf(step) * walk_amt
	recoil = move_toward(recoil, 0.0, dt * 60.0)
	var fwd := Vector2.from_angle(facing)
	body.position = Vector2(0, -bob * 3.0) - fwd * recoil
	body.rotation = step * 0.05 * walk_amt + (0.06 if face_right else -0.06) * clampf(k, 0, 1) * 0.5
	var br := sin(breathe) * 0.015 * (1.0 - walk_amt)
	body.scale = Vector2(1.0 - br * 0.5, 1.0 + br)
	shadow.scale = Vector2(0.95, 0.42) * (1.0 - bob * 0.1)
	flash = move_toward(flash, 0.0, dt * 7.0)
	_mat.set_shader_parameter("flash", flash)
	_mat.set_shader_parameter("walk_phase", walk_phase)
	_mat.set_shader_parameter("walk_amt", walk_amt)
	# Poussière soulevée en courant.
	if fx_parent and k > 0.75:
		dust_t -= dt
		if dust_t <= 0:
			dust_t = 0.28
			Vfx.burst(fx_parent, global_position, Color(0.75, 0.68, 0.55, 0.45), 4, 30, 0.5, -vel.normalized(), 40, 6)

func kick(amount := 5.0) -> void:
	recoil = amount

func hit() -> void:
	flash = 1.0
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector2(1.1, 0.92), 0.05)
	tw.tween_property(body, "scale", Vector2.ONE, 0.12)

## Chute (mort ou assommé) : le personnage bascule et se couche.
func fall(dir: Vector2, knockout: bool) -> void:
	dead = true
	flash = 0.0
	_mat.set_shader_parameter("flash", 0.0)
	_mat.set_shader_parameter("walk_amt", 0.0)
	var side := 1.0 if dir.x >= 0 else -1.0
	var tw := create_tween().set_parallel()
	tw.tween_property(body, "rotation", side * PI * 0.5, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position", Vector2(side * 18.0, -6.0), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(shadow, "scale", Vector2(1.6, 0.5), 0.4)
	tw.tween_property(sprite, "modulate", Color(0.8, 0.8, 0.88) if knockout else Color(0.66, 0.54, 0.54), 0.5)
	if knockout:
		# Petites étoiles d'étourdissement.
		var stars := Node2D.new()
		stars.position = Vector2(side * 30.0, -22.0)
		var tt := [0.0]
		stars.draw.connect(func():
			for i in 3:
				var a: float = tt[0] * 3.0 + i * TAU / 3.0
				stars.draw_circle(Vector2(cos(a) * 12.0, sin(a) * 4.0), 2.5, Color(1, 0.9, 0.4, 0.9)))
		add_child(stars)
		var ts := create_tween().set_loops(8)
		ts.tween_method(func(v): tt[0] = v; stars.queue_redraw(), 0.0, TAU / 3.0, 0.6)
		create_tween().tween_interval(4.8)
		get_tree().create_timer(4.8).timeout.connect(stars.queue_free)
