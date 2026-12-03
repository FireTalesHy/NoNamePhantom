class_name Marker
extends Node2D
## Objet interactif au sol : objectif, butin, dossier, munitions, relais.

var kind := ""
var label := ""
var value := 0
var taken := false
var highlight := false
var t := 0.0
var tex: Texture2D
var tex_scale := 1.0
var tint := Color.WHITE
var light: PointLight2D

const TEX := {"crates": ["d_crate", 0.75], "samples": ["g_crate2", 0.9], "cash_obj": ["d_icebox", 0.7]}

func setup(k: String) -> void:
	kind = k
	if TEX.has(k):
		tex = load("res://assets/sprites/%s.png" % TEX[k][0])
		tex_scale = TEX[k][1]
	if k == "samples": tint = Color(0.75, 1.0, 1.0)
	if is_objective() or k == "intel":
		light = Vfx.point_light(UIKit.GOLD if k != "intel" else UIKit.BLUE, 0.7, 240)
		add_child(light)

func _process(dt: float) -> void:
	t += dt
	if light:
		light.visible = not taken
		light.energy = 0.55 + 0.25 * sin(t * 3.0)
	queue_redraw()

func is_objective() -> bool:
	return kind in ["crates", "samples", "documents", "cash_obj", "sabotage"]

func _draw() -> void:
	if taken: return
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	var col := UIKit.GOLD if is_objective() else (UIKit.GREEN if kind == "cash" else (UIKit.BLUE if kind in ["ammo", "intel"] else UIKit.INK))
	draw_circle(Vector2.ZERO, 26 + pulse * 4, Color(col, 0.10 + (0.12 if highlight else 0.0)))
	draw_arc(Vector2.ZERO, 26 + pulse * 4, 0, TAU, 40, Color(col, 0.55 if highlight else 0.3), 2)
	if tex:
		var sz := tex.get_size() * tex_scale
		var fl := -absf(sin(t * 2.0)) * 4.0 if is_objective() else 0.0
		draw_texture_rect(tex, Rect2(-sz.x / 2, -sz.y + 12 + fl, sz.x, sz.y), false, tint)
		return
	match kind:
		"documents", "intel":
			draw_rect(Rect2(-14, -18, 28, 22), Color("c9b98f"))
			draw_rect(Rect2(-14, -18, 28, 22), Color("6b5d3d"), false, 2)
			for i in 3: draw_line(Vector2(-9, -12 + i * 5), Vector2(9, -12 + i * 5), Color("6b5d3d"), 1.5)
			if kind == "documents": draw_rect(Rect2(-6, -22, 12, 6), UIKit.RED)
		"cash":
			for i in 3:
				draw_rect(Rect2(-13 + i * 3, -10 - i * 4, 22, 10), Color("3e7a45"))
				draw_rect(Rect2(-13 + i * 3, -10 - i * 4, 22, 10), Color("1e3d22"), false, 1.5)
		"ammo":
			draw_rect(Rect2(-14, -14, 28, 16), Color("4b5a3a"))
			draw_rect(Rect2(-14, -14, 28, 16), Color("222a1a"), false, 2)
			draw_string(UIKit.bold_font, Vector2(-11, -2), "MUN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UIKit.GOLD)
		"sabotage", "relay":
			draw_rect(Rect2(-12, -16, 24, 18), Color("2c3138"))
			draw_rect(Rect2(-12, -16, 24, 18), Color("6c7682"), false, 1.5)
			draw_line(Vector2(0, -16), Vector2(0, -44), Color("8a939d"), 2)
			draw_line(Vector2(-8, -38), Vector2(8, -38), Color("8a939d"), 2)
			draw_circle(Vector2(0, -46), 3, Color(UIKit.RED, 0.5 + pulse * 0.5))
