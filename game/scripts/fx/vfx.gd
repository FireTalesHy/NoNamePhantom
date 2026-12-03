class_name Vfx
extends RefCounted
## Effets visuels réutilisables : lumières, éclairs de tir, particules, ombres, balancement au vent.

static var _light_tex: Texture2D
static var _soft_tex: Texture2D
static var _dot_tex: Texture2D
static var _shaders := {}

static func grad(offs: Array, cols: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	return g

## Dégradé radial doux (lumières, halos).
static func light_tex() -> Texture2D:
	if _light_tex: return _light_tex
	var g := grad([0.0, 0.35, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	_light_tex = t
	return t

static func soft_tex() -> Texture2D:
	if _soft_tex: return _soft_tex
	var g := grad([0.0, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_soft_tex = t
	return t

static func dot_tex() -> Texture2D:
	if _dot_tex: return _dot_tex
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex

static func shader(name: String) -> Shader:
	if _shaders.has(name): return _shaders[name]
	var s := Shader.new()
	match name:
		"flash":
			# Personnage : jambes animées (marche), éclair blanc d'impact, contour.
			s.code = """shader_type canvas_item;
uniform float flash = 0.0;
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float walk_phase = 0.0;
uniform float walk_amt = 0.0;
uniform float leg_start = 0.62;
uniform float split = 0.5;
vec2 warp(vec2 uv) {
	float k = smoothstep(leg_start, 1.0, uv.y);
	float side = uv.x < split ? 1.0 : -1.0;
	uv.y += side * sin(walk_phase) * walk_amt * 0.07 * k;
	uv.x += side * cos(walk_phase) * walk_amt * 0.015 * k;
	float arm = smoothstep(0.3, 0.55, uv.y) * (1.0 - smoothstep(0.55, 0.7, uv.y));
	uv.y -= side * sin(walk_phase) * walk_amt * 0.02 * arm;
	return uv;
}
void fragment() {
	vec2 uv = warp(UV);
	vec4 c = texture(TEXTURE, uv);
	if (outline_color.a > 0.0 && c.a < 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE * 2.5;
		float a = texture(TEXTURE, uv + vec2(px.x, 0)).a + texture(TEXTURE, uv - vec2(px.x, 0)).a
			+ texture(TEXTURE, uv + vec2(0, px.y)).a + texture(TEXTURE, uv - vec2(0, px.y)).a;
		if (a > 0.5) c = vec4(outline_color.rgb, outline_color.a);
	}
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c * COLOR;
}"""
		"sway":
			# Balancement au vent : le haut bouge, la base reste fixe.
			s.code = """shader_type canvas_item;
uniform float strength = 3.0;
uniform float speed = 1.4;
uniform float phase = 0.0;
void vertex() {
	float h = 1.0 - UV.y;
	VERTEX.x += sin(TIME * speed + phase + VERTEX.y * 0.02) * strength * h * h;
}"""
		"shadow":
			# Ombre portée : silhouette noire étirée et inclinée.
			s.code = """shader_type canvas_item;
uniform float skew = 0.55;
uniform float squash = 0.45;
void vertex() {
	float h = 1.0 - UV.y;
	VERTEX.x += h * skew * 60.0;
}
void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(0.0, 0.0, 0.02, a * 0.38);
}"""
		"heat":
			s.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 0.0015;
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 90.0 + TIME * 3.0) * amount;
	uv.y += cos(uv.x * 70.0 + TIME * 2.3) * amount * 0.6;
	COLOR = texture(screen_tex, uv);
}"""
		"vignette":
			s.code = """shader_type canvas_item;
uniform float strength = 0.55;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float grain = 0.035;
uniform float scan = 0.0;
float rand(vec2 co) { return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(d * vec2(1.25, 1.0)));
	float n = (rand(UV * 900.0 + fract(TIME * 7.0)) - 0.5) * grain;
	float s = scan * (0.5 + 0.5 * sin(UV.y * 900.0)) * 0.05;
	COLOR = vec4(tint.rgb + n, v * strength + abs(n) + s);
}"""
	_shaders[name] = s
	return s

static func flash_material(outline := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("flash")
	m.set_shader_parameter("outline_color", outline)
	return m

static func sway_material(strength: float, phase: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("sway")
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("phase", phase)
	return m

## Ombre portée d'un sprite (même texture, silhouette noire inclinée).
static func drop_shadow(src: Sprite2D, skew := 0.5) -> Sprite2D:
	var sh := Sprite2D.new()
	sh.texture = src.texture
	sh.offset = src.offset
	sh.scale = Vector2(src.scale.x, src.scale.y * 0.5)
	sh.flip_h = src.flip_h
	sh.position = src.position + Vector2(0, 2)
	sh.rotation = src.rotation
	var m := ShaderMaterial.new()
	m.shader = shader("shadow")
	m.set_shader_parameter("skew", skew)
	sh.material = m
	sh.z_index = -12
	sh.z_as_relative = false
	return sh

## Ellipse d'ombre sous un personnage.
static func blob_shadow(radius: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = soft_tex()
	s.modulate = Color(0, 0, 0, 0.45)
	s.scale = Vector2(radius / 32.0 * 1.3, radius / 32.0 * 0.8)
	s.z_index = -1
	return s

static func point_light(color: Color, energy: float, size: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex()
	l.color = color
	l.energy = energy
	l.texture_scale = size / 256.0
	l.blend_mode = Light2D.BLEND_MODE_ADD
	return l

## Éclair de tir : halo + lumière brève.
static func muzzle(parent: Node, pos: Vector2, dir: Vector2, silenced: bool) -> void:
	var n := Node2D.new()
	n.position = pos
	n.rotation = dir.angle()
	n.z_index = 45
	var core := Sprite2D.new()
	core.texture = soft_tex()
	core.modulate = Color(1, 0.85, 0.45, 0.9) if not silenced else Color(1, 0.9, 0.7, 0.35)
	core.scale = Vector2(0.9, 0.45) * (0.5 if silenced else 1.0)
	core.position = Vector2(10, 0)
	n.add_child(core)
	if not silenced:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0, -5), Vector2(30, 0), Vector2(0, 5), Vector2(8, 0)])
		star.color = Color(1, 0.95, 0.7, 0.95)
		n.add_child(star)
		var l := point_light(Color(1, 0.75, 0.4), 1.4, 420)
		n.add_child(l)
	parent.add_child(n)
	var tw := n.create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.07 if not silenced else 0.05)
	tw.tween_callback(n.queue_free)

## Particules ponctuelles (étincelles, sang, poussière).
static func burst(parent: Node, pos: Vector2, color: Color, amount: int, speed: float, life: float, dir := Vector2.ZERO, spread := 180.0, size := 3.0, gravity := 0.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.texture = dot_tex()
	p.direction = dir if dir != Vector2.ZERO else Vector2.RIGHT
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.6
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = size * 0.5 / 4.0
	p.scale_amount_max = size / 4.0
	p.color = color
	var ramp := grad([0.0, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	p.z_index = 44
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Fumée qui monte et se dissipe.
static func smoke(parent: Node, pos: Vector2, amount := 10, size := 40.0, life := 1.4, color := Color(0.55, 0.52, 0.48, 0.5)) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = life
	p.texture = soft_tex()
	p.direction = Vector2(0, -1)
	p.spread = 180
	p.initial_velocity_min = 10
	p.initial_velocity_max = size * 1.5
	p.damping_min = 20
	p.damping_max = 40
	p.gravity = Vector2(6, -14)
	p.scale_amount_min = size / 64.0
	p.scale_amount_max = size / 32.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.4))
	p.scale_amount_curve = curve
	p.color = color
	var ramp := grad([0.0, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	p.z_index = 46
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Tache persistante au sol (sang, brûlure).
static func decal(parent: Node, pos: Vector2, color: Color, radius: float) -> void:
	var n := Node2D.new()
	n.position = pos
	n.z_index = -14
	n.z_as_relative = false
	var pts := []
	var blobs := 3 + randi() % 4
	for i in blobs:
		pts.append([Vector2.from_angle(randf() * TAU) * randf() * radius * 0.6, radius * randf_range(0.3, 0.7)])
	n.draw.connect(func():
		for b in pts: n.draw_circle(b[0], b[1], color))
	parent.add_child(n)
	n.scale = Vector2(0.2, 0.2)
	n.create_tween().tween_property(n, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

## Douille éjectée qui rebondit.
static func casing(parent: Node, pos: Vector2, dir: Vector2) -> void:
	var c := Polygon2D.new()
	c.polygon = PackedVector2Array([Vector2(-3, -1.2), Vector2(3, -1.2), Vector2(3, 1.2), Vector2(-3, 1.2)])
	c.color = Color(0.95, 0.75, 0.3)
	c.position = pos
	c.z_index = -13
	c.z_as_relative = false
	parent.add_child(c)
	var side := dir.orthogonal() * randf_range(26, 40) + dir * randf_range(-6, 6)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position", pos + side, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(c, "rotation", randf_range(4, 9), 0.25)
	tw.chain().tween_interval(6.0)
	tw.chain().tween_property(c, "modulate:a", 0.0, 1.0)
	tw.chain().tween_callback(c.queue_free)

## Particules d'ambiance qui suivent la caméra (poussière, pluie, cendres).
static func ambient(kind: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = dot_tex() if kind == "rain" else soft_tex()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1100, 700)
	p.z_index = 60
	p.local_coords = false
	match kind:
		"dust":
			p.amount = 90
			p.lifetime = 8.0
			p.direction = Vector2(1, 0.15)
			p.spread = 25
			p.initial_velocity_min = 25
			p.initial_velocity_max = 70
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.14
			p.color = Color(1, 0.88, 0.65, 0.35)
		"rain":
			p.amount = 380
			p.lifetime = 0.9
			p.direction = Vector2(-0.25, 1)
			p.spread = 3
			p.initial_velocity_min = 700
			p.initial_velocity_max = 900
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.6
			p.color = Color(0.7, 0.8, 1.0, 0.35)
			p.particle_flag_align_y = true
			var curve := Curve.new()
			curve.add_point(Vector2(0, 1))
			curve.add_point(Vector2(1, 1))
			p.scale_amount_curve = curve
		"ash":
			p.amount = 70
			p.lifetime = 10.0
			p.direction = Vector2(0.4, 1)
			p.spread = 40
			p.initial_velocity_min = 15
			p.initial_velocity_max = 40
			p.scale_amount_min = 0.04
			p.scale_amount_max = 0.1
			p.color = Color(0.85, 0.82, 0.78, 0.45)
		"motes":
			p.amount = 60
			p.lifetime = 9.0
			p.emission_rect_extents = Vector2(900, 600)
			p.direction = Vector2(0.2, -1)
			p.spread = 60
			p.initial_velocity_min = 4
			p.initial_velocity_max = 14
			p.scale_amount_min = 0.03
			p.scale_amount_max = 0.08
			p.color = Color(1, 0.95, 0.8, 0.5)
	var ramp := grad([0.0, 0.2, 0.8, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	p.preprocess = p.lifetime
	return p
