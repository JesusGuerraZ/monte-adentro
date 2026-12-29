extends RefCounted
## Jugador automático usado por las pruebas. Entiende los seis tipos de misión.
static func zone(g) -> Vector2i:
	var best := Vector2i(-1, -1)
	for y in g.H: for x in g.W: if g.sym(Vector2i(x, y)) == "l" and g.unit_at(Vector2i(x, y)).is_empty(): best = Vector2i(x, y)
	return best
static func goal(g, u: Dictionary) -> Vector2i:
	var by := func(l: Array) -> Vector2i:
		if l.is_empty(): return Vector2i(-1, -1)
		l.sort_custom(func(a, b): return g.dist(a, u.pos) < g.dist(b, u.pos)); return l[0]
	if u.side == "civ": return zone(g)
	var tied: Vector2i = by.call(g.units.filter(func(c): return c.state == "tied").map(func(c): return c.pos))
	if tied.x >= 0: return tied
	var pt: Vector2i = by.call(g.points.filter(func(q): return not q[2]).map(func(q): return q[0]))
	if pt.x >= 0: return pt
	if g.m.tipo == "captura" and not g.heli: return by.call(g.units.filter(func(c): return c.cls == "contador").map(func(c): return c.pos))
	return zone(g)
static func bot_turn(g) -> void:
	for u in g.units:
		if g.over: return
		if u.side == "gue" or u.state != "ok" or u.npc: continue
		var guard := 0
		while u.ap > 0 and u.state == "ok" and not g.over and guard < 6:
			guard += 1
			if g.heli and g.sym(u.pos) == "l" and (u.side == "civ" or g.m.tipo in ["sabotaje", "captura"] or g.alive("civ").is_empty() and not g.units.any(func(c): return c.state == "tied")):
				g.use(u, "evac"); break
			if u.side == "civ":
				u.ap -= 1; var z := zone(g)
				if g.turn < 18 and g.alive("mil").size() and g.dist(u.pos, z) > 4 and (g.visible_targets(u).size() or not g.alive("mil").any(func(o): return g.dist(o.pos, z) < g.dist(u.pos, z) - 4)): break
				g._advance(u, zone(g), u.mob); continue
			if g.use(u, "free") or g.use(u, "sabotage"): continue
			if u.ammo == 0: g.use(u, "reload"); continue
			var hurt: Array = g.targets(u, "heal") if u.medkit > 0 else []
			if hurt.size() and g.use(u, "heal", hurt[0]): continue
			var sur: Array = g.targets(u, "surrender").filter(func(t): return g.surrender_chance(u, t).pct >= 60)
			if sur.size() and g.use(u, "surrender", sur[0]): continue
			if g.m.tipo == "desminado" and g.adjacent_mine(u).x >= 0 and g.why_not(u, "disarm") == "": g.use(u, "disarm"); continue
			var vis: Array = g.visible_targets(u).filter(func(t): return t.cls != "contador")
			if vis.size() and not (g.heli and g.m.tipo in ["sabotaje", "captura"] and guard == 1 and u.ap == 2): g.ai(u); break
			if g.m.tipo == "defensa": g.use(u, "overwatch"); break
			if u.ap == 1 and not g.heli and not g.m.has("limit"): g.use(u, "overwatch"); break
			if g.heli and g.sym(u.pos) == "l" and g.alive("civ").size(): g.use(u, "overwatch"); break      # ya en la H: no estorbar a los civiles
			u.ap -= 1; g._advance(u, goal(g, u), u.mob)
