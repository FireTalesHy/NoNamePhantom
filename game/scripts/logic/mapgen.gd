class_name MapGen
## Générateur procédural de cartes à partir de la palette de décor d'un gang.
## Déterministe : même gang + même graine = même carte.

const CELL := 32
const AGENT := 14.0

static var _sizes: Dictionary = {}

static func sprite_size(key: String) -> Vector2:
	if _sizes.is_empty():
		var f := FileAccess.open("res://assets/sprites/sizes.json", FileAccess.READ)
		_sizes = JSON.parse_string(f.get_as_text())
	var s = _sizes.get(key, [64, 64])
	return Vector2(s[0], s[1])

# ---------------------------------------------------------------- état interne
class Ctx:
	var rng := RandomNumberGenerator.new()
	var w := 0
	var h := 0
	var cols := 0
	var rows := 0
	var grid := PackedByteArray()   ## 0 libre, 1 bloqué, 2 réservé (passage à garder libre)
	var props: Array = []
	var bushes: Array = []
	var decals: Array = []
	var must_reach: Array = []      ## points qui doivent rester accessibles
	var spawn := Vector2.ZERO
	var compound := Rect2()

	func cell_of(p: Vector2) -> Vector2i:
		return Vector2i(clampi(int(p.x / CELL), 0, cols - 1), clampi(int(p.y / CELL), 0, rows - 1))

	func idx(c: Vector2i) -> int:
		return c.y * cols + c.x

	func cells_in(r: Rect2) -> Array:
		var out := []
		var a := cell_of(r.position)
		var b := cell_of(r.end)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				out.append(Vector2i(x, y))
		return out

	func area_free(r: Rect2, allow_reserved := false) -> bool:
		if r.position.x < 40 or r.position.y < 40 or r.end.x > w - 40 or r.end.y > h - 40:
			return false
		for c in cells_in(r):
			var v := grid[idx(c)]
			if v == 1 or (v == 2 and not allow_reserved):
				return false
		return true

	func mark(r: Rect2, value: int) -> Array:
		var changed := []
		for c in cells_in(r):
			var i := idx(c)
			if grid[i] != 1:
				changed.append([i, grid[i]])
				grid[i] = value
		return changed

	func unmark(changed: Array) -> void:
		for ch in changed:
			grid[ch[0]] = ch[1]

	func flood(from: Vector2) -> PackedByteArray:
		var seen := PackedByteArray()
		seen.resize(cols * rows)
		var start := cell_of(from)
		var q := [start]
		seen[idx(start)] = 1
		var head := 0
		while head < q.size():
			var c: Vector2i = q[head]
			head += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
					continue
				var i := idx(n)
				if seen[i] == 0 and grid[i] != 1:
					seen[i] = 1
					q.append(n)
		return seen

	func all_reachable() -> bool:
		var seen := flood(spawn)
		for p in must_reach:
			if seen[idx(cell_of(p))] == 0:
				return false
		return true

	## Ajoute un élément de décor. Renvoie le dictionnaire, ou {} si refusé.
	func place(entry: Array, foot: Vector2, kind: String, rot := 0.0, check := true) -> Dictionary:
		var key: String = entry[0]
		var sc: float = entry[1]
		var frac: float = entry[2]
		var sz := MapGen.sprite_size(key) * sc
		var solid: Rect2
		if is_zero_approx(rot):
			solid = Rect2(foot.x - sz.x * 0.46, foot.y - sz.y, sz.x * 0.92, sz.y * frac)
		else:
			# Élément tourné de 90° (clôture verticale) : centré sur foot.
			solid = Rect2(foot.x - sz.y * frac * 0.5, foot.y - sz.x * 0.5, sz.y * frac, sz.x)
		var inflated := solid.grow(MapGen.AGENT)
		if check and not area_free(inflated):
			return {}
		var changed := mark(inflated, 1)
		if check and not all_reachable():
			unmark(changed)
			return {}
		var p := {"key": key, "x": foot.x, "y": foot.y, "scale": sc, "rot": rot, "kind": kind,
			"solid": [solid.position.x, solid.position.y, solid.size.x, solid.size.y], "blocks_view": entry[3]}
		props.append(p)
		return p

	func rand_point(r: Rect2) -> Vector2:
		return Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))

	func free_point_near(p: Vector2, radius: float, tries := 40) -> Vector2:
		for i in tries:
			var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, radius)
			if q.x < 60 or q.y < 60 or q.x > w - 60 or q.y > h - 60:
				continue
			var c := cell_of(q)
			if grid[idx(c)] != 1 and area_free(Rect2(q - Vector2(18, 18), Vector2(36, 36)), true):
				return q
		return Vector2.INF

# ---------------------------------------------------------------- génération
static func generate(gang_id: String, seed: int, objective := "crates", difficulty := 1) -> Dictionary:
	var pal: Dictionary = DB.GANGS[gang_id]
	var c := Ctx.new()
	c.rng.seed = seed
	c.w = 2300 + c.rng.randi_range(0, 4) * 100
	c.h = 1700 + c.rng.randi_range(0, 4) * 100
	c.cols = int(ceil(c.w / float(CELL)))
	c.rows = int(ceil(c.h / float(CELL)))
	c.grid.resize(c.cols * c.rows)
	c.compound = Rect2(260, 240, c.w - 520, c.h - 580)

	# Point d'insertion (au sud, hors de l'enceinte) et véhicule d'extraction.
	c.spawn = Vector2(c.rng.randf_range(c.w * 0.3, c.w * 0.7), c.h - 150)
	var extract := c.spawn + Vector2(150 if c.rng.randf() < 0.5 else -150, 10)
	c.mark(Rect2(c.spawn - Vector2(260, 110), Vector2(520, 220)), 2)
	var van := c.place(["s_van", 0.85, 0.6, true], extract + Vector2(0, -40), "van", 0.0, false)
	van["extract"] = true

	# Bâtiment principal (au nord de l'enceinte).
	var main: Array = pal.main
	var msz := sprite_size(main[0]) * float(main[1])
	var main_foot := Vector2.ZERO
	for i in 60:
		main_foot = Vector2(c.rng.randf_range(c.compound.position.x + msz.x * 0.5 + 40, c.compound.end.x - msz.x * 0.5 - 40),
			c.rng.randf_range(c.compound.position.y + msz.y + 40, c.compound.position.y + c.compound.size.y * 0.5))
		if c.area_free(Rect2(main_foot.x - msz.x * 0.5, main_foot.y - msz.y, msz.x, msz.y)):
			break
	var main_door := Vector2(main_foot.x + c.rng.randf_range(-msz.x * 0.2, msz.x * 0.2), main_foot.y - msz.y * (1.0 - float(main[2])) + 46)
	c.must_reach.append(main_door)
	c.must_reach.append(extract)
	c.mark(Rect2(main_door - Vector2(70, 40), Vector2(140, 90)), 2)
	c.place(main, main_foot, "main", 0.0, false)

	# Enceinte : clôtures avec un portail au sud et des brèches aléatoires.
	_build_fence(c, pal)

	# Bâtiments secondaires et leurs « portes » (points d'intérêt).
	var fronts: Array = []
	var nb := c.rng.randi_range(4, 6)
	for i in nb * 8:
		if fronts.size() >= nb: break
		var e: Array = pal.buildings[c.rng.randi() % pal.buildings.size()]
		var foot := c.rand_point(c.compound.grow(-80))
		var p := c.place(e, foot, "building")
		if not p.is_empty():
			var sz := sprite_size(e[0]) * float(e[1])
			fronts.append(Vector2(foot.x, foot.y - sz.y * (1.0 - float(e[2])) + 40))

	# Miradors près des coins.
	var towers: Array = []
	for corner in [c.compound.position, Vector2(c.compound.end.x, c.compound.position.y), c.compound.end, Vector2(c.compound.position.x, c.compound.end.y)]:
		if towers.size() >= 1 + difficulty / 2 or c.rng.randf() < 0.35: continue
		var foot: Vector2 = corner.lerp(c.compound.get_center(), 0.12)
		var p := c.place(pal.towers[0], foot, "tower")
		if not p.is_empty(): towers.append(foot + Vector2(0, 24))

	# Véhicules et générateurs.
	for i in c.rng.randi_range(2, 4) * 6:
		var e: Array = pal.vehicles[c.rng.randi() % pal.vehicles.size()]
		c.place(e, c.rand_point(c.compound.grow(-60)), "vehicle")
		if c.props.filter(func(q): return q.kind == "vehicle").size() >= 4: break
	var generators: Array = []
	for i in 20:
		if generators.size() >= 2: break
		var p := c.place(pal.generator, c.rand_point(c.compound.grow(-80)), "generator")
		if not p.is_empty(): generators.append(Vector2(p.x, p.y + 20))

	# Îlots de couverture : 1 à 3 éléments groupés.
	var clusters: Array = []
	for i in 70:
		if clusters.size() >= 16 + difficulty * 3: break
		var center := c.rand_point(c.compound.grow(-40))
		var placed := 0
		for j in c.rng.randi_range(1, 3):
			var e: Array = pal.cover[c.rng.randi() % pal.cover.size()]
			if not c.place(e, center + Vector2(c.rng.randf_range(-70, 70), c.rng.randf_range(-40, 40)), "cover").is_empty():
				placed += 1
		if placed > 0: clusters.append(center + Vector2(0, 50))

	# Nature : obstacles hors de l'enceinte surtout, buissons pour se cacher.
	var outer := Rect2(80, 80, c.w - 160, c.h - 160)
	for i in 70:
		var e: Array = pal.nature_solid[c.rng.randi() % pal.nature_solid.size()]
		var p := c.rand_point(outer)
		if c.compound.grow(-40).has_point(p) and c.rng.randf() < 0.75: continue
		c.place(e, p, "nature")
	if not pal.bushes.is_empty():
		for i in 26 + difficulty * 4:
			var e: Array = pal.bushes[c.rng.randi() % pal.bushes.size()]
			var p := c.rand_point(outer)
			var sz := sprite_size(e[0]) * float(e[1])
			c.bushes.append({"key": e[0], "x": p.x, "y": p.y, "scale": e[1], "radius": min(sz.x, sz.y) * 0.42})
	for i in 24:
		var e: Array = pal.decals[c.rng.randi() % pal.decals.size()]
		var p := c.rand_point(Rect2(0, 0, c.w, c.h))
		c.decals.append({"key": e[0], "x": p.x, "y": p.y, "scale": e[1] * c.rng.randf_range(0.8, 1.4), "flip": c.rng.randf() < 0.5})

	# Objectifs, butin, renseignements.
	var seen := c.flood(c.spawn)
	var reachable := func(p: Vector2) -> bool: return p != Vector2.INF and seen[c.idx(c.cell_of(p))] == 1
	var pois: Array = [main_door]
	pois.append_array(fronts)
	pois.append_array(clusters)
	var objectives: Array = []
	var odef: Dictionary = DB.OBJECTIVES[objective]
	var spots: Array = [main_door]
	var shuffled := fronts.duplicate()
	_shuffle(c, shuffled)
	spots.append_array(shuffled)
	spots.append_array(clusters)
	for s in spots:
		if objectives.size() >= int(odef.count): break
		var p := c.free_point_near(s, 60)
		if reachable.call(p): objectives.append({"x": p.x, "y": p.y, "kind": objective})
	var used: Array = objectives.map(func(o): return Vector2(o.x, o.y))
	var loot: Array = []
	var cand := pois.duplicate()
	_shuffle(c, cand)
	for s in cand:
		if loot.size() >= 3 + difficulty: break
		var p := c.free_point_near(s, 90)
		if not reachable.call(p) or _too_close(p, used, 160): continue
		used.append(p)
		loot.append({"x": p.x, "y": p.y, "kind": "cash", "value": c.rng.randi_range(6, 16) * 10 * (1 + difficulty)})
	for s in cand:
		if loot.filter(func(l): return l.kind == "ammo").size() >= 2: break
		var p := c.free_point_near(s, 90)
		if not reachable.call(p) or _too_close(p, used, 160): continue
		used.append(p)
		loot.append({"x": p.x, "y": p.y, "kind": "ammo", "value": 0})
	var intel_pos := Vector2.INF
	for s in shuffled:
		var p := c.free_point_near(s, 70)
		if reachable.call(p) and not _too_close(p, used, 120):
			intel_pos = p
			break

	# Appareils piratables : générateurs (leurre), relais (scan), caméras.
	var hackables: Array = []
	for g in generators:
		hackables.append({"x": g.x, "y": g.y, "kind": "generator"})
	var relay := c.free_point_near(c.compound.get_center(), 400)
	if reachable.call(relay): hackables.append({"x": relay.x, "y": relay.y, "kind": "relay"})
	var cameras: Array = []
	if pal.cameras:
		for p in c.props:
			if p.kind in ["main", "building"] and cameras.size() < 3 + difficulty:
				var r := Rect2(p.solid[0], p.solid[1], p.solid[2], p.solid[3])
				for corner in [Vector2(r.position.x + 10, r.end.y - 6), Vector2(r.end.x - 10, r.end.y - 6)]:
					if c.rng.randf() < 0.6:
						var facing: float = (c.compound.get_center() - corner).angle()
						cameras.append({"x": corner.x, "y": corner.y, "angle": facing, "sweep": deg_to_rad(c.rng.randf_range(50, 90))})

	# Ennemis : boss au bâtiment principal, tireurs aux miradors, gardes et patrouilles.
	var enemies: Array = []
	var roster: Array = pal.roster
	var count := 6 + difficulty * 3 + c.rng.randi_range(0, 2)
	var boss_pos := c.free_point_near(main_door + Vector2(0, 40), 80)
	if reachable.call(boss_pos):
		enemies.append({"type": pal.boss, "x": boss_pos.x, "y": boss_pos.y, "route": [], "facing": PI / 2})
	var sniper_type := "eclaireur" if gang_id == "desperados" else ("tireur" if gang_id == "syndicat" else "gangster")
	for t in towers:
		if enemies.size() >= count: break
		var p := c.free_point_near(t, 40)
		if reachable.call(p):
			enemies.append({"type": sniper_type, "x": p.x, "y": p.y, "route": [], "facing": (c.spawn - p).angle()})
	var tries := 0
	while enemies.size() < count and tries < 400:
		tries += 1
		var start: Vector2 = pois[c.rng.randi() % pois.size()]
		var p := c.free_point_near(start, 120)
		if not reachable.call(p) or p.distance_to(c.spawn) < 650: continue
		if _too_close(p, enemies.map(func(e): return Vector2(e.x, e.y)), 110): continue
		var type: String = roster[c.rng.randi() % roster.size()]
		var route: Array = []
		if c.rng.randf() < 0.6:
			for k in c.rng.randi_range(2, 3):
				var wp := c.free_point_near(pois[c.rng.randi() % pois.size()], 120)
				if reachable.call(wp) and wp.distance_to(c.spawn) > 450:
					route.append([wp.x, wp.y])
		var facing: float = (c.compound.get_center() - p).angle() + c.rng.randf_range(-1.2, 1.2)
		enemies.append({"type": type, "x": p.x, "y": p.y, "route": route, "facing": facing})

	return {
		"gang": gang_id, "seed": seed, "w": c.w, "h": c.h, "ground": pal.ground,
		"spawn": [c.spawn.x, c.spawn.y], "extract": [extract.x, extract.y],
		"props": c.props, "bushes": c.bushes, "decals": c.decals,
		"objectives": objectives, "loot": loot, "intel": [] if intel_pos == Vector2.INF else [intel_pos.x, intel_pos.y],
		"hackables": hackables, "cameras": cameras, "enemies": enemies,
		"compound": [c.compound.position.x, c.compound.position.y, c.compound.size.x, c.compound.size.y],
	}

static func _build_fence(c: Ctx, pal: Dictionary) -> void:
	var fences: Array = pal.fences
	var r := c.compound
	var gate_x := clampf(c.spawn.x, r.position.x + 200, r.end.x - 200)
	var gaps: Array = [["s", gate_x]]
	# Brèches supplémentaires : plusieurs façons d'entrer.
	var sides := ["n", "w", "e"]
	_shuffle(c, sides)
	var extra := c.rng.randi_range(1, 2)
	for i in extra:
		match sides[i]:
			"n": gaps.append(["n", c.rng.randf_range(r.position.x + 200, r.end.x - 200)])
			"w": gaps.append(["w", c.rng.randf_range(r.position.y + 200, r.end.y - 200)])
			"e": gaps.append(["e", c.rng.randf_range(r.position.y + 200, r.end.y - 200)])
	var gap_w := 190.0
	for side in ["n", "s", "w", "e"]:
		var horizontal: bool = side in ["n", "s"]
		var length: float = r.size.x if horizontal else r.size.y
		var pos := 0.0
		while pos < length - 20:
			var e: Array = fences[c.rng.randi() % fences.size()]
			var seg := sprite_size(e[0]).x * float(e[1])
			var mid := pos + seg * 0.5
			var in_gap := false
			for g in gaps:
				var gpos: float = g[1]
				var s_match: bool = g[0] == side
				var along: float = (gpos - r.position.x) if horizontal else (gpos - r.position.y)
				if s_match and absf(mid - along) < (gap_w + seg) * 0.5:
					in_gap = true
			if not in_gap:
				var foot: Vector2
				match side:
					"n": foot = Vector2(r.position.x + mid, r.position.y)
					"s": foot = Vector2(r.position.x + mid, r.end.y)
					"w": foot = Vector2(r.position.x, r.position.y + mid)
					"e": foot = Vector2(r.end.x, r.position.y + mid)
				c.place(e, foot, "fence", 0.0 if horizontal else PI / 2, false)
			pos += seg
	# Les brèches doivent rester libres.
	for g in gaps:
		var p: Vector2
		match g[0]:
			"n": p = Vector2(g[1], r.position.y)
			"w": p = Vector2(r.position.x, g[1])
			"e": p = Vector2(r.end.x, g[1])
			_: p = Vector2(g[1], r.end.y + 40)
		c.mark(Rect2(p - Vector2(80, 80), Vector2(160, 160)), 2)

static func _shuffle(c: Ctx, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := c.rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

static func _too_close(p: Vector2, others: Array, d: float) -> bool:
	for o in others:
		if p.distance_to(o) < d: return true
	return false

## Grille de navigation (cellules bloquées) à partir des emprises solides.
static func solid_rects(layout: Dictionary) -> Array:
	var out := []
	for p in layout.props:
		out.append(Rect2(p.solid[0], p.solid[1], p.solid[2], p.solid[3]))
	return out
