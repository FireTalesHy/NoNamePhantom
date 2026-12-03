extends SceneTree
## Exporte une carte générée en JSON : godot --headless --path game -s tools/dump_map.gd -- <gang> <graine> <objectif> <difficulté> <sortie>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var m: Dictionary = MapGen.generate(a[0], int(a[1]), a[2], int(a[3]))
	var f := FileAccess.open(a[4], FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	quit()
