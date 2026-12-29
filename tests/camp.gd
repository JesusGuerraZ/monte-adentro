extends SceneTree
## Campaña sin gráficos: 200 campañas con resultados y decisiones al azar, más guardado y archivo dañado.
const R = preload("res://scripts/rules.gd")
const Camp = preload("res://scripts/camp.gd")
const Story = preload("res://scripts/story.gd")
var bad := 0
func ok(c: bool, t: String) -> void: if not c: bad += 1; if bad < 8: print("SCRIPT ERROR: prueba: ", t)
func _init() -> void:
	Camp.path = "user://prueba_camp.json"; var ends := {}
	var t0 := Time.get_ticks_msec(); var done := 0
	for s in 200:
		if Time.get_ticks_msec() - t0 > 40000: break
		done += 1
		seed(s); Camp.fresh()
		for k in 6:
			ok(Camp.d.mission == k, "misión %d" % k); ok(Camp.d.picks.size() == 4 and Camp.d.picks.all(func(x): return Camp.by(x) and Camp.by(x).hurt == 0), "escuadra incompleta")
			for u in Camp.d.roster:
				while Camp.pending(u):
					var o: Array = Camp.options(u); ok(o.size() >= 2, "sin opciones %s nivel %d" % [u.cls, u.perks.size() + 1])
					if o.is_empty(): break
					u.perks.append(o.pick_random())
			for q in Camp.UPG: if Camp.d.sup >= Camp.UPG[q][2] and not Camp.d.upg.has(q) and randf() < 0.5: Camp.d.sup -= Camp.UPG[q][2]; Camp.d.upg.append(q)
			for q in R.KITS: if q and Camp.d.sup >= R.KITS[q][2] and not Camp.d.kits.has(q) and randf() < 0.4: Camp.d.sup -= R.KITS[q][2]; Camp.d.kits.append(q)
			for u in Camp.d.roster: u.kit = ([""] + Camp.d.kits).pick_random(); u.look = Camp.Look.roll(RandomNumberGenerator.new(), u.look.sex); ok(Camp.Look.fix(u.look) == u.look, "apariencia fuera de rango")
			var g = R.new(s + 1, 1, k, Camp.cfg()); ok(g.alive("mil").size() == 4, "no salieron 4")
			for u in g.units:
				if u.side == "mil": u.state = ["ok", "ok", "ok", "down", "dead"].pick_random(); u.caps = randi() % 3; u.hp = randi_range(1, u.max)
				elif u.side == "gue": u.state = ["dead", "captured"].pick_random()
				else: u.state = "evac"
			g.over = "win"; Camp.finish(g)
			if Camp.d.choice >= 0: ok(Story.choice(Camp.d).opts.size() == 2, "decisión"); Camp.choose(randi() % 2)
			var a := JSON.stringify(Camp.d); ok(Camp.load_game(), "no cargó"); ok(JSON.stringify(Camp.d) == a, "guardar y cargar cambia datos")
			ok(Camp.d.legit >= 0 and Camp.d.legit <= 100 and Camp.d.sup >= 0, "rango")
		ok(Camp.d.done, "no terminó"); ok(Story.ending(Camp.d).size() >= 4, "final"); var n: String = Story.ending_name(Camp.d); ends[n] = ends.get(n, 0) + 1
	Camp.fresh(); for u in Camp.d.roster: u.erase("look"); u.erase("kit")       # partida de la versión 0.5
	Camp.d.erase("kits"); Camp.save(); ok(Camp.load_game() and Camp.d.kits == [] and Camp.d.roster.all(func(u): return u.look == Camp.Look.of(u.skin) and u.kit == ""), "no migró la partida vieja")
	Camp.d.roster[0].look = {"sex": "x", "face": 99, "hair": "a"}; Camp.save(); ok(Camp.load_game() and Camp.d.roster[0].look.face == 5, "apariencia dañada")
	for t in ["", "{", "[]", "{\"mission\": 2}"]: var f := FileAccess.open(Camp.path, FileAccess.WRITE); f.store_string(t); f.close(); ok(not Camp.load_game(), "aceptó un archivo dañado")
	for m in R.Missions.LIST: ok(Story.BRIEF.has(m.id) and Story.OUTRO.has(m.id) and Story.RADIO.has(m.id), "faltan diálogos " + m.id)
	DirAccess.remove_absolute(Camp.path); print(done, " campañas, finales ", ends, "  fallos ", bad, "  CAMPAÑA ", "OK" if bad == 0 else "MAL"); quit(bad)
