extends PanelBase
## Menu du hangar (Échap).

func kicker() -> String: return "Black Phantom"
func heading() -> String: return "Menu"

func build() -> void:
	var v := UIKit.vbox(10)
	v.custom_minimum_size.x = 420
	fill(v)
	var r := UIKit.button("Reprendre", func(): hub.close_panel(), 420, "ÉCHAP")
	v.add_child(r)
	v.add_child(UIKit.button("Menu principal", func(): Game.goto("res://scenes/main_menu.tscn"), 420))
	var qb := UIKit.button("Quitter le jeu", func(): get_tree().quit(), 420)
	UIKit.style_button(qb, UIKit.RED)
	v.add_child(qb)
	v.add_child(UIKit.spacer(14))
	v.add_child(UIKit.caps("Commandes"))
	for line in ["ZQSD / WASD — se déplacer", "Maj — marcher discrètement", "Souris — viser · Clic gauche — tirer",
			"1 / 2 / 3 ou molette — changer d'arme · R — recharger", "G — grenade", "E — interagir, ramasser, fouiller",
			"F — neutraliser sans tuer (par surprise)", "H — pirater caméra, générateur ou relais", "Échap — pause"]:
		v.add_child(UIKit.label(line, 17))
	r.grab_focus.call_deferred()
