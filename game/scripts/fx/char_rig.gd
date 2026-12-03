class_name CharRig
extends Node2D
## Animation procédurale d'un personnage vu de dessus (sprite unique) :
## ombre, marche (balancement, rebond), respiration, recul, éclair d'impact, chute.

var body: Node2D
var sprite: Sprite2D
var shadow: Sprite2D
var walk_phase := 0.0
var breathe := 0.0
var recoil := 0.0
var flash := 0.0
var dust_t := 0.0
var dead := false
var fx_parent: Node

func _init(outline := Color(0, 0, 0, 0)) -> void:
	shadow = Vfx.blob_shadow(20)
	add_child(shadow)
	body = Node2D.new()
	add_child(body)
	sprite = Sprite2D.new()
	sprite.material = Vfx.flash_material(outline)
	body.add_child(sprite)
	breathe = randf() * TAU

## À appeler à chaque image. `facing` en radians (direction du regard).
func animate(dt: float, vel: Vector2, ref_speed: float, facing: float) -> void:
	if dead: return
	var spd := vel.length()
	var k := clampf(spd / maxf(ref_speed, 1.0), 0.0, 1.3)
	breathe += dt * 2.2
	if k > 0.05:
		walk_phase += dt * (7.0 + 7.0 * k)
	else:
		walk_phase = lerpf(walk_phase, roundf(walk_phase / PI) * PI, dt * 8.0)
	var step := sin(walk_phase)
	var bob := absf(step)
	var side := Vector2.from_angle(facing).orthogonal()
	var fwd := Vector2.from_angle(facing)
	recoil = move_toward(recoil, 0.0, dt * 60.0)
	body.position = side * step * 2.2 * k - fwd * recoil + Vector2(0, -bob * 2.0 * k)
	body.rotation = step * 0.07 * k
	var br := sin(breathe) * 0.018 * (1.0 - minf(k, 1.0))
	body.scale = Vector2(1.0 + br + bob * 0.035 * k, 1.0 + br - bob * 0.02 * k)
	shadow.scale = Vector2(0.81, 0.5) * (1.0 - bob * 0.08 * k)
	flash = move_toward(flash, 0.0, dt * 7.0)
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", flash)
	# Poussière soulevée en courant.
	if fx_parent and k > 0.75:
		dust_t -= dt
		if dust_t <= 0:
			dust_t = 0.28
			Vfx.burst(fx_parent, global_position + Vector2(0, 8), Color(0.75, 0.68, 0.55, 0.45), 4, 30, 0.5, -vel.normalized(), 40, 6)

func kick(amount := 5.0) -> void:
	recoil = amount

func hit() -> void:
	flash = 1.0
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector2(1.12, 0.9), 0.05)
	tw.tween_property(body, "scale", Vector2.ONE, 0.12)

## Chute (mort ou assommé).
func fall(dir: Vector2, knockout: bool) -> void:
	dead = true
	flash = 0.0
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", 0.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(body, "position", dir.normalized() * (10.0 if knockout else 22.0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(body, "rotation", body.rotation + (0.6 if randf() < 0.5 else -0.6), 0.35)
	tw.tween_property(body, "scale", Vector2(1.05, 0.92), 0.35)
	tw.tween_property(shadow, "scale", Vector2(1.2, 0.7), 0.35)
	tw.tween_property(sprite, "modulate", Color(0.78, 0.78, 0.85) if knockout else Color(0.62, 0.5, 0.5), 0.5)
