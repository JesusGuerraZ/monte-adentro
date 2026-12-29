extends SceneTree
## godot --headless -s tests/sim.gd -- <misión 0-5> [semilla]  — valida el mapa y juega partidas completas con un bot.
const R = preload("res://scripts/rules.gd")
const Bot = preload("res://tests/bot.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args(); var mi := int(args[0]) if args.size() else 0; var base := int(args[1]) if args.size() > 1 else 100
	var m: Dictionary = R.Missions.LIST[mi]; var bad := []
	for i in m.map.size(): if m.map[i].length() != R.W: bad.append("fila %d mide %d" % [i, m.map[i].length()])
	if m.map.size() != R.H: bad.append("filas %d" % m.map.size())
	if bad.size(): print("SCRIPT ERROR mapa: ", bad); quit(1); return
	var g = R.new(1, 1, mi); var r: Dictionary = g.reach(g.units[0], 999)
	for u in g.units: if not g.walkable(u.pos): bad.append("%s en %s '%s'" % [u.name, u.pos, g.sym(u.pos)])
	for q in g.mines: if not g.walkable(q): bad.append("mina en %s" % q)
	for f in m.foes: if f.size() > 3: for w in f[3]: if not g.walkable(w): bad.append("ruta %s" % w)
	for h in m.houses: for y in h[3]: for x in h[2]: if not m.map[h[1] + y][h[0] + x] in ["W", "w", "D", "f"]: bad.append("casa %s en %d,%d" % [h, h[0] + x, h[1] + y])
	var want: Array = g.units.map(func(u): return u.pos) + g.points.map(func(q): return q[0])
	for w in m.get("waves", []) + m.get("alarm", []): for q in w[1]: want.append(q[1]); if not g.walkable(q[1]): bad.append("refuerzo %s" % q[1])
	if m.has("heli"): want.append(Bot.zone(g))
	for w in want: if not R.DIRS8.any(func(d): return r.has(w + d)): bad.append("inalcanzable %s" % w)
	for a in g.alive("mil"): for e in g.alive("gue"): assert(g.los(a.pos, e.pos) == g.los(e.pos, a.pos)); if g.concealed and g.los(a.pos, e.pos) and g.dist(a.pos, e.pos) <= 6: bad.append("enemigo muy cerca del inicio")
	if mi == 0:
		assert(g.cover(Vector2i(10, 12), Vector2i(13, 12)) == 20)   # bulto entre ambos
		assert(g.cover(Vector2i(16, 12), Vector2i(13, 12)) == 0)    # flanqueado
		assert(not g.los(Vector2i(16, 9), Vector2i(23, 9)))         # el muro tapa
	if bad.size(): print("SCRIPT ERROR mapa %d: " % mi, "; ".join(bad)); quit(1); return
	var n := 0; var win := 0; var turns := 0; var lost := 0; var cap := 0; var stuck := 0; var legit := 0; var t0 := Time.get_ticks_msec()
	var level := int(args[2]) if args.size() > 2 else 1
	var tiers := {"asalto": ["lanza", "reflejos", "curtido"], "explosivos": ["polvorin", "blindaje", "curtido"], "enfermera": ["morral", "humanitaria", "curtido"], "tirador": ["halcon", "vigia", "ojo"]}
	var cfg := {"squad": [], "upg": [[], [], ["chalecos"], ["chalecos"], ["chalecos", "miras"], ["chalecos", "miras"]][mi]}     # lo que un jugador normal tendría a esta altura
	for q in R.SQUAD: var c: Dictionary = q.duplicate(); c.perks = tiers[q.cls].slice(0, [0, 1, 1, 2, 2, 3][mi]); c.kit = ({"asalto": "placas", "explosivos": "cargador", "enfermera": "botas", "tirador": "megafono"}[q.cls] if args[4] == "acc" else args[4]) if args.size() > 4 and mi else ""; cfg.squad.append(c)
	var games := int(args[3]) if args.size() > 3 else 14
	while n < games and Time.get_ticks_msec() - t0 < 45000:
		g = R.new(base + n, level, mi, cfg); n += 1
		while not g.over and g.turn < 40:
			Bot.bot_turn(g); g.end_turn(); g.events.clear()
		win += int(g.over == "win"); stuck += int(g.over == ""); turns += g.turn; legit += g.legit
		lost += g.units.filter(func(u): return u.side == "mil" and u.state == "dead").size(); cap += g.units.filter(func(u): return u.state == "captured").size()
	print("%-10s victorias %2d/%d  sin terminar %d  turnos %.1f  bajas %.2f  capturas %.2f  legitimidad %d  (%d ms) SIM OK" % [m.id, win, n, stuck, turns / float(n), lost / float(n), cap / float(n), legit / n, Time.get_ticks_msec() - t0])
	quit()
