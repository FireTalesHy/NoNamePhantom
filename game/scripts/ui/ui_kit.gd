class_name UIKit
## Thème et briques d'interface communes (menus de jeu, style tactique).

const BG := Color("0d1014")
const PANEL := Color("151a20")
const PANEL2 := Color("1c232b")
const LINE := Color("2d3640")
const INK := Color("e6e0d2")
const MUTED := Color("8b939c")
const BLUE := Color("4f86c6")      ## joueur
const RED := Color("c8453b")       ## ennemis / danger
const GOLD := Color("d4a640")      ## argent / objectifs
const GREEN := Color("6cb86a")

static var _theme: Theme
static var title_font: Font
static var body_font: Font
static var bold_font: Font

static func theme() -> Theme:
	if _theme: return _theme
	title_font = load("res://assets/fonts/BlackOpsOne-Regular.ttf")
	body_font = load("res://assets/fonts/ChakraPetch-Regular.ttf")
	bold_font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		t.set_stylebox(state, "Button", _button_box(state))
	t.set_font("font", "Button", bold_font)
	t.set_font_size("font_size", "Button", 18)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.6))
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(LINE, 0.6)
	t.set_stylebox("scroll", "VScrollBar", sb)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(MUTED, 0.6)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	_theme = t
	return t

## Bouton tactique biseauté (maquette « Interface ») : barre d'accent à gauche
## qui s'élargit au survol, texte qui glisse, coins coupés.
static func _button_box(state: String, accent := BLUE) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.content_margin_left = 18
	b.content_margin_right = 44
	b.content_margin_top = 9
	b.content_margin_bottom = 9
	b.bg_color = Color("1a2129")
	b.border_color = Color(LINE, 0.9)
	b.set_border_width_all(1)
	b.border_width_left = 3
	b.corner_detail = 1
	b.corner_radius_top_right = 12
	b.corner_radius_bottom_left = 12
	b.shadow_color = Color(0, 0, 0, 0.35)
	b.shadow_size = 4
	b.shadow_offset = Vector2(0, 3)
	match state:
		"normal":
			b.border_color = Color(LINE, 0.9)
			b.border_width_left = 3
		"hover", "focus", "hover_pressed":
			b.bg_color = Color("232d38")
			b.border_color = accent
			b.border_width_left = 8
			b.content_margin_left = 26
			b.shadow_color = Color(accent, 0.25)
			b.shadow_size = 10
			b.shadow_offset = Vector2.ZERO
		"pressed":
			b.bg_color = Color(accent.darkened(0.55), 1.0)
			b.border_color = accent.lightened(0.2)
			b.border_width_left = 8
			b.content_margin_left = 26
			b.shadow_size = 0
		"disabled":
			b.bg_color = Color("151a20", 0.7)
			b.border_color = Color(LINE, 0.45)
			b.shadow_size = 0
	if state == "normal":
		b.border_color = Color(LINE, 0.9)
	return b

## Habille un bouton existant avec la couleur d'accent voulue (ex. danger).
static func style_button(b: Button, accent: Color) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var box := _button_box(st, accent)
		if st == "normal": box.border_width_left = 3; box.border_color = Color(accent, 0.55)
		b.add_theme_stylebox_override(st, box)

static func panel_box(accent := BLUE, alpha := 0.97) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(PANEL, alpha)
	b.border_color = LINE
	b.set_border_width_all(1)
	b.border_width_top = 3
	b.border_color = LINE
	b.set_content_margin_all(18)
	var top := StyleBoxFlat.new()
	b.border_color = accent
	b.border_width_left = 1
	b.border_width_right = 1
	b.border_width_bottom = 1
	b.shadow_color = Color(0, 0, 0, 0.5)
	b.shadow_size = 12
	return b

static func flat_box(color: Color, border := Color.TRANSPARENT, margin := 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	if border.a > 0:
		b.border_color = border
		b.set_border_width_all(1)
	b.set_content_margin_all(margin)
	return b

static func title(text: String, size := 40, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	theme()
	l.add_theme_font_override("font", title_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func label(text: String, size := 18, color := INK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	theme()
	if bold: l.add_theme_font_override("font", bold_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func para(text: String, size := 17, color := INK) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	return l

static func caps(text: String, color := MUTED, size := 14) -> Label:
	var l := label(text.to_upper(), size, color, true)
	l.add_theme_constant_override("outline_size", 0)
	return l

static func button(text: String, cb: Callable, min_w := 0, key := "") -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(min_w, 48)
	b.add_theme_constant_override("h_separation", 10)
	_decorate(b, key)
	b.pressed.connect(func(): Sfx.ui("click", -9.0))
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_ALL
	animate_button(b)
	return b

## Chevron à droite (apparaît au survol) et badge de touche optionnel.
static func _decorate(b: Button, key: String) -> void:
	var chev := Label.new()
	chev.text = "›"
	theme()
	chev.add_theme_font_override("font", bold_font)
	chev.add_theme_font_size_override("font_size", 26)
	chev.add_theme_color_override("font_color", BLUE)
	chev.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	chev.position.x -= 28
	chev.position.y -= 18
	chev.modulate.a = 0.0
	chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(chev)
	b.set_meta("chev", chev)
	if key != "":
		var badge := PanelContainer.new()
		var sb := flat_box(Color(0, 0, 0, 0.35), Color(MUTED, 0.6), 3)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		badge.add_theme_stylebox_override("panel", sb)
		var kl := label(key, 13, MUTED, true)
		badge.add_child(kl)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		badge.position.x -= 62
		badge.position.y -= 13
		b.add_child(badge)

## Survol animé : léger grossissement, éclaircissement et petit son.
static func animate_button(b: BaseButton) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2)
	b.focus_entered.connect(func():
		var ch = b.get_meta("chev", null)
		if ch: b.create_tween().tween_property(ch, "modulate:a", 1.0, 0.12))
	b.focus_exited.connect(func():
		var ch = b.get_meta("chev", null)
		if ch and not b.is_hovered(): b.create_tween().tween_property(ch, "modulate:a", 0.0, 0.12))
	b.mouse_entered.connect(func():
		if b.disabled: return
		Sfx.ui("hover", -20.0)
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "scale", Vector2(1.025, 1.025), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate", Color(1.15, 1.15, 1.2), 0.09)
		var ch = b.get_meta("chev", null)
		if ch: tw.tween_property(ch, "modulate:a", 1.0, 0.12))
	b.mouse_exited.connect(func():
		var tw := b.create_tween().set_parallel()
		var ch = b.get_meta("chev", null)
		if ch: tw.tween_property(ch, "modulate:a", 0.0, 0.12)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
		tw.tween_property(b, "modulate", Color.WHITE, 0.12))
	b.button_down.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(0.97, 0.97), 0.05))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(1.025, 1.025), 0.08))

static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func spacer(h := 0, w := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	return c

static func expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func icon(path: String, max_size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	if path != "" and ResourceLoader.exists(path):
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = max_size
	return t

static func sprite_path(key: String) -> String:
	return "res://assets/sprites/%s.png" % key

## Barre de statistique avec comparaison (valeur projetée).
static func stat_bar(name: String, value: int, preview := -1, color := BLUE) -> Control:
	var row := hbox(8)
	var n := label(name, 15, MUTED)
	n.custom_minimum_size.x = 110
	row.add_child(n)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(160, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(func():
		var w := bar.size.x
		bar.draw_rect(Rect2(0, 0, w, 10), Color(LINE, 0.8))
		var cur := w * value / 100.0
		if preview >= 0 and preview != value:
			var p := w * preview / 100.0
			if preview > value:
				bar.draw_rect(Rect2(0, 0, p, 10), Color(GREEN, 0.9))
				bar.draw_rect(Rect2(0, 0, cur, 10), color)
			else:
				bar.draw_rect(Rect2(0, 0, cur, 10), Color(RED, 0.9))
				bar.draw_rect(Rect2(0, 0, p, 10), color)
		else:
			bar.draw_rect(Rect2(0, 0, cur, 10), color)
	)
	row.add_child(bar)
	var v := label(str(value if preview < 0 else preview), 15, INK, true)
	v.custom_minimum_size.x = 34
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if preview >= 0 and preview != value:
		v.add_theme_color_override("font_color", GREEN if preview > value else RED)
	row.add_child(v)
	return row

static func money(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out + " $"

## Fond plein écran semi-opaque pour les menus superposés.
static func dimmer(alpha := 0.72) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r

static func clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()
