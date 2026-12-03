class_name SecCamera
extends Node2D
## Caméra de surveillance : balaye une zone, déclenche l'alarme. Piratable.

var level: Node
var base_angle := 0.0
var sweep := 1.2
var angle := 0.0
var t := 0.0
var meter := 0.0
var disabled_t := 0.0
var cone := PackedVector2Array()
const RANGE := 360.0
const FOV := 0.9

func _process(dt: float) -> void:
	t += dt
	if disabled_t > 0:
		disabled_t -= dt
		cone = PackedVector2Array()
		queue_redraw()
		return
	angle = base_angle + sin(t * 0.55) * sweep * 0.5
	var pl: Player = level.player
	var seen := false
	if pl and not pl.dead:
		var to := pl.global_position - global_position
		if to.length() < RANGE and absf(angle_difference(angle, to.angle())) < FOV * 0.5 and level.los(global_position, pl.global_position, false):
			seen = true
			meter = minf(1.0, meter + 1.4 * pl.visibility() * dt)
			if meter >= 1.0 and not level.alarm:
				level.detections += 1
				level.raise_alarm(pl.global_position, "Caméra")
	if not seen:
		meter = maxf(0.0, meter - 0.4 * dt)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		var a := angle - FOV * 0.5 + FOV * i / 12.0
		pts.append(level.ray_point(global_position, global_position + Vector2.from_angle(a) * RANGE) - global_position)
	cone = pts
	queue_redraw()

func _draw() -> void:
	if cone.size() > 2:
		var col := Color(0.6, 0.8, 1.0, 0.08).lerp(Color(UIKit.RED, 0.25), meter)
		draw_colored_polygon(cone, col)
	draw_rect(Rect2(-9, -7, 18, 14), Color("2a2f36"))
	draw_rect(Rect2(-9, -7, 18, 14), Color("5b6470"), false, 1.5)
	var lens := Vector2.from_angle(angle) * 10
	draw_circle(lens, 4, Color("111418"))
	var led := UIKit.GREEN if disabled_t > 0 else (UIKit.RED if meter > 0.5 else Color("d24a4a", 0.6 + 0.4 * sin(t * 6)))
	if disabled_t > 0: led = Color(0.3, 0.3, 0.3)
	draw_circle(Vector2(-5, -3), 2, led)
