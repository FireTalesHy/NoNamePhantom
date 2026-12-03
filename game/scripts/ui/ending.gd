extends Control
## Le choix final : mourir pour le monde, ou faire mourir le monde pour soi.

var stage := "choice"
var text_lbl: Label
var full_text := ""
var shown := 0.0

const OATH := "Vous livrez les échantillons.\n\nLa Fondation tient parole : votre compte déborde, votre nom disparaît des fichiers. Trois semaines plus tard, Aube-7 apparaît dans les deux blocs à la fois. Les gouvernements supplient. Lumen vend le remède, et le monde s'agenouille.\n\nIl n'y aura pas de guerre. Il n'y aura plus grand monde pour la faire.\n\nVous avez respecté votre serment."
const BETRAY := "Vous détruisez les échantillons et transmettez les registres, la note du laboratoire et le bordereau de San Isidro à toutes les radios libres.\n\nLa Fondation Lumen s'effondre en une nuit. Ses hommes, eux, vous retrouvent avant l'aube. Le hangar brûle.\n\nLe monde est sauvé. Il se souviendra de Black Phantom comme du mercenaire qui a trahi la Fondation la plus généreuse de son temps.\n\nPersonne ne saura jamais pourquoi."

func _ready() -> void:
	Sfx.play_ambience("")
	Sfx.play_music("music_tension")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	var bg := ColorRect.new()
	bg.color = Color("08090b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_show_choice()

func _show_choice() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := UIKit.vbox(18)
	v.custom_minimum_size.x = 1100
	var a := UIKit.caps("Le serment", UIKit.RED, 18)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var t := UIKit.title("Mourir pour le monde, ou faire mourir le monde pour vous ?", 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(UIKit.spacer(20))
	var h := UIKit.hbox(30)
	h.add_child(UIKit.expand(_card("Honorer le serment", "Livrer les échantillons Aube-7 à la Fondation.",
		["Vous survivez, riche et protégé.", "Lumen répand Aube-7 et soumet le monde.", "Des millions de morts."], UIKit.GOLD, "oath")))
	h.add_child(UIKit.expand(_card("Trahir la Fondation", "Détruire les échantillons et révéler la vérité.",
		["Le monde est sauvé.", "La Fondation vous fera tuer : vous ne survivrez pas.", "On se souviendra de vous comme d'un traître."], UIKit.BLUE, "betray")))
	v.add_child(h)
	center.add_child(v)

func _card(title: String, sub: String, lines: Array, col: Color, id: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.panel_box(col))
	var v := UIKit.vbox(10)
	v.add_child(UIKit.title(title, 32, col))
	v.add_child(UIKit.para(sub, 18))
	for l in lines:
		v.add_child(UIKit.label("—  " + l, 17, UIKit.MUTED))
	v.add_child(UIKit.spacer(8))
	var b := UIKit.button("Choisir", func(): _choose(id), 0)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	p.add_child(v)
	return p

func _choose(id: String) -> void:
	Game.ending = id
	Game.save_game()
	UIKit.clear(self)
	var bg := ColorRect.new()
	bg.color = Color("08090b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := UIKit.vbox(24)
	v.custom_minimum_size.x = 900
	v.add_child(UIKit.title("Épilogue — " + ("Le serment" if id == "oath" else "Le traître"), 44, UIKit.GOLD if id == "oath" else UIKit.BLUE))
	text_lbl = UIKit.para("", 22)
	text_lbl.custom_minimum_size.x = 900
	v.add_child(text_lbl)
	full_text = OATH if id == "oath" else BETRAY
	var end := UIKit.button("Fin — retour au menu", func(): Game.goto("res://scenes/main_menu.tscn"), 320)
	end.name = "End"
	end.modulate.a = 0
	v.add_child(end)
	v.add_child(UIKit.label("Black Phantom — un jeu de Lùca & Cédric", 15, UIKit.MUTED))
	center.add_child(v)
	stage = "text"

func _process(dt: float) -> void:
	if stage != "text": return
	shown = minf(full_text.length(), shown + dt * 45.0)
	text_lbl.text = full_text.substr(0, int(shown))
	if int(shown) >= full_text.length():
		stage = "done"
		var b: Button = find_child("End", true, false)
		create_tween().tween_property(b, "modulate:a", 1.0, 0.8)
		b.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if stage == "text" and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		shown = full_text.length()
