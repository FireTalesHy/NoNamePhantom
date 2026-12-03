extends Node
## État global de la partie : argent, équipement, progression, sauvegarde.

const SAVE_PATH := "user://black_phantom.save"
const MAX_GEAR := 2
const BASE_STATS := {"stealth": 50, "firepower": 0, "range": 0, "speed": 70}

var money := 1500
var owned: Array = ["m4", "p9", "knife"]
var equipped := {"primary": "m4", "secondary": "p9", "melee": "knife", "sil_primary": "", "sil_secondary": "", "gear": []}
var story_done := 0            ## missions d'histoire terminées
var completed := {}            ## id contrat -> meilleure note
var intel: Array = []          ## ids de dossiers trouvés
var read_messages: Array = []
var career := {"missions": 0, "kills": 0, "kos": 0, "detected": 0, "money": 0, "ghost": 0}
var selected_contract := "d1"
var seed_offsets := {}         ## id contrat annexe -> nombre de fois rejoué (nouvelle carte)
var ending := ""               ## "", "oath" ou "betray"

## Résultat de la dernière mission (pour l'écran de débriefing).
var last_result := {}
var persist := true          ## false pendant les tests : pas d'écriture disque

func _ready() -> void:
	_setup_inputs()
	load_game()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			var t = load("res://scripts/autoload/autotest.gd").new()
			add_child(t)
			t.start(a.substr(11))

# ------------------------------------------------------------------ entrées
func _setup_inputs() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sneak": [KEY_SHIFT], "interact": [KEY_E], "takedown": [KEY_F], "hack": [KEY_H],
		"reload": [KEY_R], "grenade": [KEY_G], "slot1": [KEY_1], "slot2": [KEY_2], "slot3": [KEY_3],
		"pause": [KEY_ESCAPE],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			# Touches physiques : ZQSD sur AZERTY = WASD sur QWERTY.
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", mb)

# ------------------------------------------------------------------ équipement
static func item(id: String) -> Dictionary:
	return DB.ITEMS.get(id, {})

func is_unlocked(id: String) -> bool:
	return story_done >= int(item(id).get("unlock", 0))

func buy(id: String) -> String:
	var it := item(id)
	if it.is_empty(): return "Objet inconnu"
	if id in owned: return "Déjà possédé"
	if not is_unlocked(id): return "Pas encore disponible"
	if money < int(it.price): return "Pas assez d'argent"
	money -= int(it.price)
	owned.append(id)
	save_game()
	return ""

func _drop_incompatible_silencers() -> void:
	for w in ["primary", "secondary"]:
		var sil: String = equipped["sil_" + w]
		if sil != "" and not (equipped[w] in item(sil).get("fits", [])):
			equipped["sil_" + w] = ""

func equip(id: String) -> String:
	var it := item(id)
	if it.is_empty(): return "Objet inconnu"
	if not id in owned: return "Non possédé"
	match it.slot:
		"primary", "secondary", "melee":
			equipped[it.slot] = id
			_drop_incompatible_silencers()
		"silencer":
			var target := ""
			for w in ["primary", "secondary"]:
				if equipped[w] in it.fits:
					target = w
					break
			if target == "": return "Aucune arme équipée ne l'accepte"
			for w in ["primary", "secondary"]:
				if equipped["sil_" + w] == id: equipped["sil_" + w] = ""
			equipped["sil_" + target] = id
		"gear":
			if id in equipped.gear: return ""
			if equipped.gear.size() >= MAX_GEAR: return "Maximum %d équipements actifs" % MAX_GEAR
			equipped.gear.append(id)
	save_game()
	return ""

func unequip(id: String) -> void:
	equipped.gear.erase(id)
	for w in ["primary", "secondary"]:
		if equipped["sil_" + w] == id: equipped["sil_" + w] = ""
	save_game()

func is_equipped(id: String) -> bool:
	return id in [equipped.primary, equipped.secondary, equipped.melee, equipped.sil_primary, equipped.sil_secondary] or id in equipped.gear

func has_gear(id: String) -> bool:
	return id in equipped.gear

func stats() -> Dictionary:
	var out := BASE_STATS.duplicate()
	var ids: Array = [equipped.primary, equipped.secondary, equipped.melee, equipped.sil_primary, equipped.sil_secondary]
	ids.append_array(equipped.gear)
	for id in ids:
		if id == "": continue
		var d: Dictionary = item(id).get("delta", {})
		for k in d: out[k] += d[k]
	out.firepower -= int(item(equipped.secondary).get("delta", {}).get("firepower", 0)) / 2
	for k in out: out[k] = clampi(int(out[k]), 0, 100)
	return out

# ------------------------------------------------------------------ contrats
func contract(id: String) -> Dictionary:
	for c in DB.CONTRACTS:
		if c.id == id: return c
	return {}

func available_contracts() -> Array:
	return DB.CONTRACTS.filter(func(c): return story_done >= int(c.requires))

func is_story_next(c: Dictionary) -> bool:
	return int(c.story) == story_done

func final_choice_ready() -> bool:
	return story_done >= 3 and ending == ""

func unread_messages() -> int:
	var n := 0
	for i in DB.MESSAGES.size():
		if DB.MESSAGES[i].after <= story_done and not i in read_messages: n += 1
	return n

## Applique le résultat d'une mission réussie à la partie.
func apply_result(r: Dictionary) -> void:
	last_result = r
	career.missions += 1
	career.kills += int(r.kills)
	career.kos += int(r.kos)
	career.detected += int(r.detections)
	if not r.success:
		save_game()
		return
	money += int(r.total)
	career.money += int(r.total)
	if r.rating == "FANTÔME": career.ghost += 1
	var c := contract(r.contract)
	if int(c.get("story", -1)) == story_done: story_done += 1
	if int(c.get("story", -1)) < 0:
		seed_offsets[r.contract] = int(seed_offsets.get(r.contract, 0)) + 1
	var prev: String = completed.get(r.contract, "")
	if prev == "" or Scoring.rating_rank(r.rating) > Scoring.rating_rank(prev):
		completed[r.contract] = r.rating
	if r.get("intel_found", false) and DB.INTEL.has(r.contract) and not r.contract in intel:
		intel.append(r.contract)
	save_game()

# ------------------------------------------------------------------ sauvegarde
func new_game() -> void:
	money = 1500
	owned = ["m4", "p9", "knife"]
	equipped = {"primary": "m4", "secondary": "p9", "melee": "knife", "sil_primary": "", "sil_secondary": "", "gear": []}
	story_done = 0
	completed = {}
	intel = []
	read_messages = []
	career = {"missions": 0, "kills": 0, "kos": 0, "detected": 0, "money": 0, "ghost": 0}
	selected_contract = "d1"
	seed_offsets = {}
	ending = ""
	save_game()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	if not persist: return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"money": money, "owned": owned, "equipped": equipped, "story_done": story_done,
		"completed": completed, "intel": intel, "read": read_messages, "career": career,
		"selected": selected_contract, "ending": ending, "seeds": seed_offsets}))

func load_game() -> void:
	if not has_save(): return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null: return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY: return
	money = int(d.get("money", money))
	owned = d.get("owned", owned)
	var eq: Dictionary = d.get("equipped", equipped)
	for k in equipped: if eq.has(k): equipped[k] = eq[k]
	story_done = int(d.get("story_done", 0))
	completed = d.get("completed", {})
	intel = d.get("intel", [])
	read_messages = []
	for i in d.get("read", []): read_messages.append(int(i))
	var car: Dictionary = d.get("career", {})
	for k in career: career[k] = int(car.get(k, 0))
	selected_contract = d.get("selected", "d1")
	ending = d.get("ending", "")
	seed_offsets = d.get("seeds", {})

## Changement de scène avec un fondu.
func goto(path: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	get_tree().root.add_child(layer)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.25)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(rect, "color:a", 0.0, 0.3)
	await tw2.finished
	layer.queue_free()

## Statistiques si l'on équipait (ou retirait) cet objet, sans rien modifier.
func preview_stats(id: String) -> Dictionary:
	var e: Dictionary = equipped.duplicate(true)
	var o: Array = owned.duplicate()
	var p := persist
	persist = false
	if not id in owned: owned.append(id)
	if is_equipped(id) and item(id).slot in ["gear", "silencer"]: unequip(id)
	else: equip(id)
	var s := stats()
	equipped = e
	owned = o
	persist = p
	return s
