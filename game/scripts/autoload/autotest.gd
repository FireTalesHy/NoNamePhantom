extends Node
## Pilote de test (développement) : joue une séquence d'actions et prend des captures.
## Lancement : godot --path game -- --autotest=plan.json

var steps: Array = []
var i := 0
var wait := 0.0

func start(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	steps = JSON.parse_string(f.get_as_text())
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	if wait > 0:
		wait -= dt
		return
	if i >= steps.size():
		get_tree().quit()
		return
	var s: Dictionary = steps[i]
	i += 1
	print("autotest: ", s)
	match s.do:
		"scene": get_tree().change_scene_to_file(s.path); wait = 0.5
		"wait": wait = float(s.t)
		"press":
			Input.action_press(s.action)
			await get_tree().create_timer(float(s.t)).timeout
			Input.action_release(s.action)
		"tap":
			var ev := InputEventAction.new()
			ev.action = s.action
			ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().process_frame
			ev = InputEventAction.new()
			ev.action = s.action
			ev.pressed = false
			Input.parse_input_event(ev)
			wait = 0.2
		"mouse": get_viewport().warp_mouse(Vector2(s.x, s.y))
		"teleport":
			var sc = get_tree().current_scene
			sc.player.global_position = Vector2(s.x, s.y)
			wait = 0.3
		"call":
			var sc = get_tree().current_scene
			sc.callv(s.method, s.get("args", []))
		"set":
			Game.set(s.key, s.value)
		"shot":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(s.path)
		"quit": get_tree().quit()
