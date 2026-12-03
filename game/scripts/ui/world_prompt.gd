class_name WorldPrompt
extends Control
## Invite d'interaction flottant au-dessus d'un objet du monde (maquette « Interface ») :
## pastille de touche colorée (E or, F rouge, H bleu), libellé sur bandeau biseauté,
## anneau de progression quand l'action doit être maintenue.

const KEY_COLORS := {"E": Color("d4a640"), "F": Color("c8453b"), "H": Color("4fb0d6")}

var key := ""
var text := ""
var progress := -1.0   ## < 0 : pas de maintien
var hold_hint := false
var _font: Font
var _bold: Font
var _t := 0.0
var _shown := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.theme()
	_font = UIKit.body_font
	_bold = UIKit.bold_font

## `raw` au format « [E] Libellé ».
func show_prompt(raw: String, screen_pos: Vector2, prog: float, needs_hold: bool) -> void:
	if raw == "":
		key = ""
	else:
		var m := raw.find("]")
		if raw.begins_with("[") and m > 0:
			key = raw.substr(1, m - 1)
			text = raw.substr(m + 1).strip_edges()
		else:
			key = "E"
			text = raw
	position = screen_pos
	progress = prog
	hold_hint = needs_hold
	queue_redraw()

func _process(dt: float) -> void:
	_t += dt
	_shown = move_toward(_shown, 1.0 if key != "" else 0.0, dt * 8.0)
	if _shown > 0.0: queue_redraw()

func _draw() -> void:
	if _shown <= 0.01: return
	var col: Color = KEY_COLORS.get(key, UIKit.BLUE)
	var a := _shown
	var lift := (1.0 - _shown) * 10.0 + sin(_t * 3.0) * 2.0
	var origin := Vector2(0, -lift)
	var fs := 17
	var label := text.to_upper()
	var tw := _bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var sub := "MAINTENIR" if hold_hint else ""
	var sw := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x if sub != "" else 0.0
	var r := 19.0
	var bw := maxf(tw, sw) + 34.0
	var total := r * 2 + 8 + bw
	var left := origin + Vector2(-total / 2, 0)
	# Bandeau biseauté.
	var bx := left.x + r * 2 + 4
	var bh := 42.0 if sub != "" else 34.0
	var by := left.y - bh / 2
	var c := 10.0
	var poly := PackedVector2Array([Vector2(bx, by), Vector2(bx + bw - c, by), Vector2(bx + bw, by + c), Vector2(bx + bw, by + bh), Vector2(bx + c, by + bh), Vector2(bx, by + bh - c)])
	draw_colored_polygon(poly, Color(0.05, 0.06, 0.08, 0.86 * a))
	poly.append(poly[0])
	draw_polyline(poly, Color(col, 0.55 * a), 1.2, true)
	draw_rect(Rect2(bx, by, 3, bh - c), Color(col, a))
	var ty := by + (23.0 if sub == "" else 19.0)
	draw_string(_bold, Vector2(bx + 14, ty), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.92, 0.9, 0.84, a))
	if sub != "":
		draw_string(_font, Vector2(bx + 14, by + 35), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.85 * a))
	# Pastille de touche avec anneau.
	var kc := left + Vector2(r, 0)
	draw_circle(kc, r + 3, Color(0, 0, 0, 0.45 * a))
	draw_circle(kc, r - 3, Color(col.darkened(0.55), 0.95 * a))
	draw_arc(kc, r, 0, TAU, 40, Color(col, 0.3 * a), 3.0, true)
	if progress >= 0.0:
		draw_arc(kc, r, -PI / 2, -PI / 2 + TAU * clampf(progress, 0, 1), 40, Color(col.lightened(0.2), a), 4.0, true)
	else:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		draw_arc(kc, r + 4 + pulse * 3, 0, TAU, 40, Color(col, 0.25 * (1.0 - pulse) * a), 2.0, true)
	var ks := _bold.get_string_size(key, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
	draw_string(_bold, kc + Vector2(-ks.x / 2, 6.5), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, a))
	# Petite flèche vers l'objet.
	draw_colored_polygon(PackedVector2Array([origin + Vector2(-6, 24), origin + Vector2(6, 24), origin + Vector2(0, 31)]), Color(col, 0.8 * a))
