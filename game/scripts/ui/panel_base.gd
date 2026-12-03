class_name PanelBase
extends Control
## Cadre commun des menus du hangar : en-tête, argent, fermeture (Échap).

var hub: Node
var mode := ""
var content: Control
var frame: PanelContainer
var money_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	add_child(UIKit.dimmer(0.7))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 46)
	add_child(margin)
	margin.modulate.a = 0.0
	margin.scale = Vector2(0.97, 0.97)
	margin.pivot_offset = get_viewport_rect().size / 2
	var tw := create_tween().set_parallel()
	tw.tween_property(margin, "modulate:a", 1.0, 0.18)
	tw.tween_property(margin, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.panel_box(accent()))
	margin.add_child(frame)
	var v := UIKit.vbox(14)
	frame.add_child(v)
	var head := UIKit.hbox(16)
	var tv := UIKit.vbox(0)
	tv.add_child(UIKit.caps(kicker(), accent()))
	tv.add_child(UIKit.title(heading(), 38))
	head.add_child(UIKit.expand(tv))
	money_lbl = UIKit.title(UIKit.money(Game.money), 28, UIKit.GOLD)
	head.add_child(money_lbl)
	var close := Button.new()
	UIKit.animate_button(close)
	close.pressed.connect(func(): Sfx.ui("tap", -8.0))
	close.text = "✕  Échap"
	close.pressed.connect(func(): hub.close_panel())
	head.add_child(close)
	v.add_child(head)
	var sep := ColorRect.new()
	sep.color = UIKit.LINE
	sep.custom_minimum_size.y = 1
	v.add_child(sep)
	content = Control.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(content)
	build()

func accent() -> Color: return UIKit.BLUE
func kicker() -> String: return ""
func heading() -> String: return ""
func build() -> void: pass

func rebuild() -> void:
	money_lbl.text = UIKit.money(Game.money)
	for c in content.get_children():
		c.queue_free()
	build()

func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_child(c)
	return c

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hub.close_panel()

static func scroll(inner: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inner)
	return s
