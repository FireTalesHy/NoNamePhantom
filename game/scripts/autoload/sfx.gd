extends Node
## Sons du jeu : effets d'interface, effets positionnés, ambiance et musique en boucle.

const UI := {
	"hover": "ui/hover-soft", "click": "ui/click-crisp-primary", "tap": "ui/click-soft-tap",
	"back": "ui/nav-back", "open": "ui/modal-open-rise", "close": "ui/modal-close-fall",
	"buy": "ui/coin-collect", "equip": "ui/confirm-unlock", "error": "ui/error-soft-thud",
	"success": "ui/success-warm-chime", "notify": "ui/notification-gentle-bell", "tab": "ui/tab-switch",
	"achievement": "ui/achievement", "warning": "ui/warning-buzz",
}
const LOOPS := ["amb_desert", "amb_city", "amb_wild", "amb_hangar", "music_tension", "music_menu", "alarm_loop"]

var volume := 0.8
var cache := {}
var ui_pool: Array = []
var world_pool: Array = []
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var alarm: AudioStreamPlayer
var _ui_i := 0
var _w_i := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		ui_pool.append(p)
	for i in 24:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 2200
		p.attenuation = 1.6
		p.bus = "Master"
		add_child(p)
		world_pool.append(p)
	ambience = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	alarm = AudioStreamPlayer.new()
	for p in [ambience, music, alarm]: add_child(p)

func stream(name: String) -> AudioStream:
	if cache.has(name): return cache[name]
	var path := "res://assets/sfx/%s.wav" % name
	if not ResourceLoader.exists(path): path = "res://assets/sfx/%s.mp3" % name
	if not ResourceLoader.exists(path): return null
	var s: AudioStream = load(path)
	if s is AudioStreamWAV and name in LOOPS:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.data.size() / 2)
	elif s is AudioStreamMP3 and name in LOOPS:
		s.loop = true
	cache[name] = s
	return s

func ui(name: String, vol_db := -6.0) -> void:
	var s := stream(UI.get(name, name))
	if s == null: return
	var p: AudioStreamPlayer = ui_pool[_ui_i]
	_ui_i = (_ui_i + 1) % ui_pool.size()
	p.stream = s
	p.volume_db = vol_db + linear_to_db(volume)
	p.pitch_scale = 1.0
	p.play()

## Effet positionné dans le monde.
func at(name: String, pos: Vector2, vol_db := 0.0, pitch_var := 0.08) -> void:
	var s := stream(name)
	if s == null: return
	var p: AudioStreamPlayer2D = world_pool[_w_i]
	_w_i = (_w_i + 1) % world_pool.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = vol_db + linear_to_db(volume)
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()

func _set_loop(p: AudioStreamPlayer, name: String, vol_db: float) -> void:
	if name == "":
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, 0.8)
			tw.tween_callback(p.stop)
		p.set_meta("name", "")
		return
	if p.get_meta("name", "") == name and p.playing: return
	p.set_meta("name", name)
	p.stream = stream(name)
	p.volume_db = -40.0
	p.play()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", vol_db + linear_to_db(volume), 1.2)

func play_ambience(name: String) -> void: _set_loop(ambience, name, -8.0)
func play_music(name: String) -> void: _set_loop(music, name, -10.0)
func set_alarm(on: bool) -> void: _set_loop(alarm, "alarm_loop" if on else "", -16.0)
