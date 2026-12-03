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
	var gaps_out: Array = []        ## points juste à l'extérieur des brèches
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
			# Emprise au sol : la base du sprite (vue 3/4), là où sont les pieds.
			solid = Rect2(foot.x - sz.x * 0.45, foot.y - sz.y * frac, sz.x * 0.9, sz.y * frac - 4.0)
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
	var r := c.compound
	var roads: Array = []
	var pads: Array = []

	# Bâtiment principal au nord, une cour devant lui.
	var main: Array = pal.main
	var msz := sprite_size(main[0]) * float(main[1])
	var main_foot := Vector2(clampf(r.get_center().x + c.rng.randf_range(-220, 220), r.position.x + msz.x * 0.5 + 60, r.end.x - msz.x * 0.5 - 60),
		r.position.y + msz.y + 30)
	var main_door := main_foot + Vector2(c.rng.randf_range(-msz.x * 0.15, msz.x * 0.15), 44)
	var plaza := Rect2(main_foot.x - 300, main_foot.y + 8, 600, 230)
	pads.append([plaza.position.x, plaza.position.y, plaza.size.x, plaza.size.y])
	c.place(main, main_foot, "main", 0.0, false)
	c.must_reach.append(main_door)
	c.must_reach.append(extract)

	# Enceinte : clôtures avec un portail au sud et des brèches aléatoires.
	var gate_x := _build_fence(c, pal)

	# Route principale : du portail à la cour (en L si besoin).
	var road_w := 110.0
	var bend_y := plaza.end.y - 60
	var road_pts := [[gate_x, r.end.y + 140], [gate_x, bend_y]]
	if absf(gate_x - main_foot.x) > 40: road_pts.append([main_foot.x, bend_y])
	roads.append({"pts": road_pts, "w": road_w, "kind": "road"})
	c.mark(Rect2(gate_x - road_w / 2, bend_y - road_w / 2, road_w, r.end.y - bend_y + road_w / 2), 2)
	c.mark(Rect2(minf(gate_x, main_foot.x) - road_w / 2, bend_y - road_w / 2, absf(gate_x - main_foot.x) + road_w, road_w), 2)
	c.mark(plaza, 2)

	# Rues secondaires vers l'ouest et l'est, bordées de bâtiments (portes sur la rue).
	var fronts: Array = []
	var clusters: Array = []
	var street_ys: Array = []
	var sy := plaza.end.y + 300
	while sy < r.end.y - 150:
		street_ys.append(sy)
		sy += c.rng.randf_range(290, 360)
	var nb_target := c.rng.randi_range(5, 7)
	for st in street_ys:
		for dir in [-1, 1]:
			if c.rng.randf() < 0.2: continue
			var x0: float = gate_x + dir * road_w * 0.5
			var x1: float = r.position.x + 70 if dir < 0 else r.end.x - 70
			if absf(x1 - x0) < 260: continue
			roads.append({"pts": [[x0, st], [x1, st]], "w": 80.0, "kind": "street"})
			c.mark(Rect2(minf(x0, x1), st - 40, absf(x1 - x0), 80), 2)
			# Bâtiments au nord de la rue.
			var x: float = x0 + dir * 60
			while (x1 - x) * dir > 160:
				var e: Array = pal.buildings[c.rng.randi() % pal.buildings.size()]
				var bsz := sprite_size(e[0]) * float(e[1])
				var cx: float = x + dir * bsz.x * 0.5
				if (x1 - cx) * dir < bsz.x * 0.5: break
				var foot := Vector2(cx, st - 52)
				if fronts.size() < nb_target + 3 and not c.place(e, foot, "building").is_empty():
					fronts.append(foot + Vector2(0, 30))
					# Caisses ou barils contre le mur, sur un côté.
					var side := -1.0 if c.rng.randf() < 0.5 else 1.0
					var ce: Array = pal.cover[c.rng.randi() % pal.cover.size()]
					var cp := foot + Vector2(side * (bsz.x * 0.5 + 34), -6)
					if not c.place(ce, cp, "cover").is_empty():
						clusters.append(cp + Vector2(0, 46))
				x += dir * (bsz.x + c.rng.randf_range(60, 130))
			# Véhicule garé au bord de la rue.
			if c.rng.randf() < 0.7:
				var ve: Array = pal.vehicles[c.rng.randi() % pal.vehicles.size()]
				var vx: float = lerpf(x0, x1, c.rng.randf_range(0.3, 0.85))
				c.place(ve, Vector2(vx, st + 108), "vehicle")
	# Bâtiments de part et d'autre du bâtiment principal.
	for dir in [-1, 1]:
		var e: Array = pal.buildings[c.rng.randi() % pal.buildings.size()]
		var bsz := sprite_size(e[0]) * float(e[1])
		var foot := Vector2(main_foot.x + dir * (msz.x * 0.5 + bsz.x * 0.5 + c.rng.randf_range(70, 140)), main_foot.y + c.rng.randf_range(-10, 30))
		if not c.place(e, foot, "building").is_empty():
			fronts.append(foot + Vector2(0, 30))

	# Point de contrôle au portail : sacs de sable de part et d'autre de la route.
	for dir in [-1, 1]:
		var ce: Array = pal.cover[0]
		var cp := Vector2(gate_x + dir * (road_w * 0.5 + 46), r.end.y - 90)
		if not c.place(ce, cp, "cover").is_empty():
			clusters.append(cp + Vector2(0, 40))

	# Miradors dans les coins.
	var towers: Array = []
	var corners := [r.position + Vector2(90, 150), Vector2(r.end.x - 90, r.position.y + 150), r.end + Vector2(-90, -60), Vector2(r.position.x + 90, r.end.y - 60)]
	_shuffle(c, corners)
	for corner in corners:
		if towers.size() >= 1 + difficulty / 2: break
		var p := c.place(pal.towers[0], corner, "tower")
		if not p.is_empty(): towers.append(corner + Vector2(0, 30))

	# Générateurs contre des bâtiments.
	var generators: Array = []
	var gspots := fronts.duplicate()
	_shuffle(c, gspots)
	for f in gspots:
		if generators.size() >= 2: break
		for dx in [-120, 120, -170, 170]:
			var p := c.place(pal.generator, f + Vector2(dx, -40), "generator")
			if not p.is_empty():
				generators.append(Vector2(p.x, p.y + 22))
				break

	# Couverture dans la cour et le long des rues (îlots de 2 ou 3).
	for i in 120:
		if clusters.size() >= 14 + difficulty * 3: break
		var center: Vector2
		var roll := c.rng.randf()
		if roll < 0.25:
			center = Vector2(c.rng.randf_range(plaza.position.x - 60, plaza.end.x + 60), plaza.end.y + c.rng.randf_range(20, 70))
		elif roll < 0.7 and not street_ys.is_empty():
			var st: float = street_ys[c.rng.randi() % street_ys.size()]
			center = Vector2(c.rng.randf_range(r.position.x + 80, r.end.x - 80), st + c.rng.randf_range(70, 130) * (1 if c.rng.randf() < 0.6 else -1))
		else:
			center = c.rand_point(r.grow(-70))
		var placed := 0
		var e: Array = pal.cover[c.rng.randi() % pal.cover.size()]
		for j in c.rng.randi_range(2, 3):
			if c.rng.randf() < 0.35: e = pal.cover[c.rng.randi() % pal.cover.size()]
			if not c.place(e, center + Vector2((j - 1) * c.rng.randf_range(52, 70), c.rng.randf_range(-8, 8)), "cover").is_empty():
				placed += 1
		if placed > 0: clusters.append(center + Vector2(0, 50))

	# Extérieur : bosquets et amas rocheux, chemins vers les brèches.
	roads.append({"pts": [[c.spawn.x, c.spawn.y], [gate_x, r.end.y + 140]], "w": 70.0, "kind": "path"})
	for g in c.gaps_out:
		roads.append({"pts": [[c.spawn.x, c.spawn.y - 40], [g.x, g.y]], "w": 46.0, "kind": "trail"})
	var outer := Rect2(80, 80, c.w - 160, c.h - 160)
	for i in 14:
		var center := c.rand_point(outer)
		if r.grow(30).has_point(center): continue
		for j in c.rng.randi_range(3, 6):
			var e: Array = pal.nature_solid[c.rng.randi() % pal.nature_solid.size()]
			c.place(e, center + Vector2(c.rng.randf_range(-110, 110), c.rng.randf_range(-70, 70)), "nature")
	if not pal.bushes.is_empty():
		# Haies de buissons le long de la clôture (approche discrète) et quelques-uns à l'intérieur.
		for i in 9 + difficulty * 2:
			var side := c.rng.randi() % 4
			var t := c.rng.randf()
			var base: Vector2
			match side:
				0: base = Vector2(lerpf(r.position.x, r.end.x, t), r.position.y - 70)
				1: base = Vector2(lerpf(r.position.x, r.end.x, t), r.end.y + 90)
				2: base = Vector2(r.position.x - 70, lerpf(r.position.y, r.end.y, t))
				_: base = Vector2(r.end.x + 70, lerpf(r.position.y, r.end.y, t))
			for j in c.rng.randi_range(2, 4):
				var e: Array = pal.bushes[c.rng.randi() % pal.bushes.size()]
				var p := base + Vector2(c.rng.randf_range(-90, 90), c.rng.randf_range(-40, 40))
				var sz := sprite_size(e[0]) * float(e[1])
				c.bushes.append({"key": e[0], "x": p.x, "y": p.y, "scale": e[1], "radius": min(sz.x, sz.y) * 0.42})
		for i in 6 + difficulty:
			var e: Array = pal.bushes[c.rng.randi() % min(2, pal.bushes.size())]
			var p := c.free_point_near(c.rand_point(r.grow(-60)), 10)
			if p == Vector2.INF: continue
			var sz := sprite_size(e[0]) * float(e[1])
			c.bushes.append({"key": e[0], "x": p.x, "y": p.y, "scale": e[1], "radius": min(sz.x, sz.y) * 0.42})
	for i in 30:
		var e: Array = pal.decals[c.rng.randi() % pal.decals.size()]
		var near: Vector2 = fronts[c.rng.randi() % fronts.size()] if not fronts.is_empty() and c.rng.randf() < 0.5 else c.rand_point(Rect2(0, 0, c.w, c.h))
		var p := near + Vector2(c.rng.randf_range(-120, 120), c.rng.randf_range(-20, 80))
		c.decals.append({"key": e[0], "x": p.x, "y": p.y, "scale": e[1] * c.rng.randf_range(0.8, 1.3), "flip": c.rng.randf() < 0.5})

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
				var br := Rect2(p.solid[0], p.solid[1], p.solid[2], p.solid[3])
				for corner in [Vector2(br.position.x + 10, br.end.y - 6), Vector2(br.end.x - 10, br.end.y - 6)]:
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
		"roads": roads, "pads": pads,
	}

static func _build_fence(c: Ctx, pal: Dictionary) -> float:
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
		if g[0] != "s":
			var out := {"n": Vector2(0, -90), "w": Vector2(-90, 0), "e": Vector2(90, 0)}
			c.gaps_out.append(p + out[g[0]])
	return gate_x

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
