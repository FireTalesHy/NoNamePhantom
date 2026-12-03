class_name Ground
## Textures de sol générées et raccordables (sable, asphalte, terre, béton).

static var _cache := {}

static func texture(kind: String) -> Texture2D:
	if _cache.has(kind): return _cache[kind]
	var size := 256
	var n := FastNoiseLite.new()
	n.seed = hash(kind) % 10000
	n.frequency = 0.02
	n.fractal_octaves = 4
	var big := n.get_seamless_image(size, size)
	var n2 := FastNoiseLite.new()
	n2.seed = hash(kind) % 10000 + 7
	n2.frequency = 0.3
	var fine := n2.get_seamless_image(size, size)
	var a: Color
	var b: Color
	match kind:
		"sand": a = Color("bd9f6c"); b = Color("8a6f45")
		"asphalt": a = Color("4d5056"); b = Color("2c2f33")
		"dirt": a = Color("75714f"); b = Color("4a4832")
		_: a = Color("62666c"); b = Color("44484e")
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := clampf(big.get_pixel(x, y).r * 0.75 + fine.get_pixel(x, y).r * 0.35 - 0.05, 0.0, 1.0)
			img.set_pixel(x, y, a.lerp(b, t))
	if kind == "concrete":
		for i in [0, 128]:
			for k in size:
				img.set_pixel(i, k, img.get_pixel(i, k).darkened(0.3))
				img.set_pixel(k, i, img.get_pixel(k, i).darkened(0.3))
	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex
