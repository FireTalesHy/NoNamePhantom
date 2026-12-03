class_name Ground
## Textures de sol générées et raccordables : sable, asphalte, terre, béton,
## et revêtements de route (piste, gravier, bitume, dalles).

static var _cache := {}
const SIZE := 384

static func _noise(seed: int, freq: float, octaves := 4, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = type
	return n.get_seamless_image(SIZE, SIZE)

static func _put(img: Image, x: int, y: int, col: Color, a: float) -> void:
	x = posmod(x, SIZE)
	y = posmod(y, SIZE)
	img.set_pixel(x, y, img.get_pixel(x, y).lerp(col, a))

## Petit caillou avec reflet.
static func _pebble(img: Image, rng: RandomNumberGenerator, base: Color) -> void:
	var cx := rng.randi() % SIZE
	var cy := rng.randi() % SIZE
	var r := rng.randf_range(1.0, 2.6)
	var col := base.darkened(rng.randf_range(0.15, 0.4)) if rng.randf() < 0.6 else base.lightened(rng.randf_range(0.1, 0.3))
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var d := Vector2(dx, dy * 1.3).length()
			if d <= r:
				_put(img, cx + dx, cy + dy, col, 0.85)
	_put(img, cx - 1, cy - 1, base.lightened(0.45), 0.6)
	_put(img, cx + 1, cy + 2, Color(0, 0, 0), 0.25)

## Fissure : marche aléatoire.
static func _crack(img: Image, rng: RandomNumberGenerator, len: int) -> void:
	var p := Vector2(rng.randi() % SIZE, rng.randi() % SIZE)
	var a := rng.randf() * TAU
	for i in len:
		a += rng.randf_range(-0.5, 0.5)
		p += Vector2.from_angle(a)
		_put(img, int(p.x), int(p.y), Color(0, 0, 0), 0.45)
		_put(img, int(p.x) + 1, int(p.y), Color(1, 1, 1), 0.06)
		if rng.randf() < 0.02:
			a += rng.randf_range(-1.2, 1.2)

## Touffe d'herbe sèche.
static func _tuft(img: Image, rng: RandomNumberGenerator, col: Color) -> void:
	var cx := rng.randi() % SIZE
	var cy := rng.randi() % SIZE
	for k in rng.randi_range(4, 8):
		var a := -PI / 2 + rng.randf_range(-0.9, 0.9)
		var l := rng.randf_range(3, 7)
		for t in int(l):
			var q := Vector2(cx, cy) + Vector2.from_angle(a) * t
			_put(img, int(q.x), int(q.y), col.lightened(t / l * 0.3), 0.8)

static func texture(kind: String) -> Texture2D:
	if _cache.has(kind): return _cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var big := _noise(rng.randi() % 9999, 0.008, 3)
	var mid := _noise(rng.randi() % 9999, 0.04, 3)
	var fine := _noise(rng.randi() % 9999, 0.35, 1, FastNoiseLite.TYPE_VALUE)
	var a: Color
	var b: Color
	var c2: Color
	match kind:
		"sand": a = Color("c8aa74"); b = Color("a5865a"); c2 = Color("d9bf8c")
		"asphalt": a = Color("4a4d53"); b = Color("33363b"); c2 = Color("5a5d63")
		"dirt": a = Color("6f6a49"); b = Color("524d34"); c2 = Color("7f7a56")
		"track": a = Color("a08260"); b = Color("86684a"); c2 = Color("b29672")
		"gravel": a = Color("8a8274"); b = Color("6b6458"); c2 = Color("9e978a")
		"road": a = Color("3a3d42"); b = Color("2a2c30"); c2 = Color("45484e")
		"pad": a = Color("7d8085"); b = Color("676a6f"); c2 = Color("8d9095")
		_: a = Color("6a6e74"); b = Color("50545a"); c2 = Color("787c82")
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var t := big.get_pixel(x, y).r
			var m := mid.get_pixel(x, y).r
			var f := fine.get_pixel(x, y).r
			var col := a.lerp(b, clampf(t * 0.9 + (m - 0.5) * 0.5, 0.0, 1.0))
			if kind == "sand":
				# Rides de sable.
				var rip := sin((y + m * 40.0) * 0.18 + x * 0.03) * 0.5 + 0.5
				col = col.lerp(c2, rip * 0.18)
			col = col.lerp(c2 if f > 0.5 else b, absf(f - 0.5) * 0.35)
			img.set_pixel(x, y, col)
	match kind:
		"sand":
			for i in 260: _pebble(img, rng, a)
			for i in 14: _tuft(img, rng, Color("8a7a45"))
		"dirt":
			for i in 320: _pebble(img, rng, a)
			for i in 70: _tuft(img, rng, Color("5f6a34"))
		"track":
			for i in 200: _pebble(img, rng, a)
		"gravel":
			for i in 1400: _pebble(img, rng, a)
		"asphalt", "road":
			for i in 600: _pebble(img, rng, a)
			for i in 6: _crack(img, rng, rng.randi_range(60, 160))
		"pad", "concrete":
			for i in 5: _crack(img, rng, rng.randi_range(40, 110))
			for i in [0, SIZE / 2]:
				for k in SIZE:
					_put(img, i, k, Color(0, 0, 0), 0.35)
					_put(img, k, i, Color(0, 0, 0), 0.35)
					_put(img, i + 1, k, Color(1, 1, 1), 0.08)
					_put(img, k, i + 1, Color(1, 1, 1), 0.08)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex
