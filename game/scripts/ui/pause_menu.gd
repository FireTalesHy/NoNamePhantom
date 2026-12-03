extends Control
## Menu pause de mission.

var mission: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	add_child(UIKit.dimmer(0.65))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(420, 0)
	var v := UIKit.vbox(10)
	v.add_child(UIKit.title("PAUSE", 40))
	v.add_child(UIKit.caps("%s · %s" % [mission.gang.name, mission.contract.name]))
	v.add_child(UIKit.spacer(8))
	var resume := UIKit.button("Reprendre", func(): mission.toggle_pause(), 0, "ÉCHAP")
	v.add_child(resume)
	v.add_child(UIKit.button("Recommencer la mission", func():
		get_tree().paused = false
		Game.goto("res://scenes/mission.tscn")))
	var ab := UIKit.button("Abandonner et rentrer au hangar", func():
		get_tree().paused = false
		Game.goto("res://scenes/hub.tscn"))
	UIKit.style_button(ab, UIKit.RED)
	v.add_child(ab)
	v.add_child(UIKit.spacer(6))
	v.add_child(UIKit.para("Conseil : la discrétion paie. Ne pas être repéré rapporte un bonus, et chaque mort coûte %d $." % Scoring.KILL_PENALTY, 15, UIKit.MUTED))
	p.add_child(v)
	center.add_child(p)
	resume.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		mission.toggle_pause()
