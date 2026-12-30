extends SceneTree
## Capturas de cine y de pantallas de campaña: -s tests/cine.gd -- <carpeta> <cine|cine2|ui> [idioma 0-2]
const Camp = preload("res://scripts/camp.gd")
const Opts = preload("res://scripts/opts.gd")
var m; var dir: String
func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]; Camp.path = "user://prueba_%s.json" % OS.get_cmdline_user_args()[1]; Opts.path = "user://prueba.cfg"; Opts.save("idioma", int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else -1); Camp.fresh(); Camp.save()
	m = load("res://main.tscn").instantiate(); root.add_child(m); run()
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image(); i.resize(1000, 562, Image.INTERPOLATE_BILINEAR); i.save_png("%s/%s.png" % [dir, n])
func burst(n: String, times: Array) -> void:              # varias capturas en segundos reales
	var t := 0.0
	for x in times: await create_timer(x - t, true, false, true).timeout; t = x; await shot("%s_%02d" % [n, int(x * 10)])
func run() -> void:
	while m.hud == null or m.hud.screen == null: await process_frame
	if OS.get_cmdline_user_args()[1] == "ui": await ui()
	else: await cine()
	print("OK"); quit()
func foe(cls: String) -> Dictionary: return m.g.units.filter(func(u): return u.cls == cls)[0]
func put(u: Dictionary, p: Vector2i) -> void: u.pos = p; m._live(); m.rigs[u.id].position = m.world.at(p)
func cine() -> void:
	m.begin(true); await burst("c0_apertura", [1.5, 4.2]); while m.busy: await process_frame
	var g = m.g; var u = g.units[0]; g.concealed = false; g.rng.seed = 5
	if OS.get_cmdline_user_args()[1] == "cine2": await hurt(); return
	var e := foe("combatiente"); put(e, u.pos + Vector2i(5, 0)); e.hp = 1; e.active = true; m.seen.append(e.id)
	u.aim = 300; g.use(u, "shoot", e); m.play(); await burst("c1_muerte", [0.5, 1.1, 1.5, 1.9, 2.6, 3.4]); while m.busy: await process_frame
	var s = g.units[3]; var x := foe("explorador"); put(x, s.pos + Vector2i(7, 0)); x.hp = 1; x.active = true; m.seen.append(x.id); s.aim = 300
	g.use(s, "shoot", x); m.play(); await burst("c2_bala", [1.1, 1.4, 1.7, 2.2]); while m.busy: await process_frame
func hurt() -> void:
	var g = m.g; var u = g.units[0]
	var t := foe("comandante"); put(t, u.pos + Vector2i(3, 1)); t.active = true; m.seen.append(t.id); u.hp = 5; t.aim = 300; g._fire(t, u); m.play(); await burst("c3_herida", [1.1, 1.5, 2.0]); while m.busy: await process_frame
	u.hp = 1; g._fire(t, u); m.play(); await burst("c4_caida", [1.6, 2.2, 3.0]); while m.busy: await process_frame
func ui() -> void:
	var U = m.hud.ui; m.hud.screen.queue_free(); m.hud.screen = U
	U.talk(m.Story.BRIEF.esperanza, "esperanza"); await create_timer(2.0).timeout; await shot("u0_dialogo"); U.set_meta("skip", true); U.next.emit(); await create_timer(0.3).timeout
	U.hub(0); await create_timer(0.8).timeout; await shot("u1_mision")
	Camp.d.mission = 3; Camp.d.sup = 38; Camp.d.roster[0].xp = 5; Camp.d.roster[2].xp = 2; Camp.d.roster[2].perks = [Camp.options(Camp.d.roster[2])[0]]; Camp.d.roster[3].hurt = 1; Camp.d.upg = ["detector"]; Camp.d.kits = ["placas", "megafono"]; Camp.d.roster[0].kit = "placas"
	for i in [0, 1, 2, 3]: U.hub(i); await create_timer(0.5).timeout; await shot("u%d_hub" % (i + 2))
	U.custom(Camp.d.roster[1]); await create_timer(2.5).timeout; await shot("e0_editor"); var ed = U.editor
	for q in ["Al azar", "Al azar"]: for b in ed.find_children("*", "Button", true, false): if b.text == q: b.pressed.emit(); break
	ed._tab(1); await create_timer(2.5).timeout; await shot("e1_azar"); await ed._close(1); await create_timer(0.9).timeout; U.editor._tab(2); U.editor._pick("vest", 1); await create_timer(2.0).timeout; await shot("e2_otro"); await U.editor._close(0); await create_timer(0.4).timeout; await shot("e3_escuadra")
	Camp.d.choice = 2; U.decide(); await create_timer(0.8).timeout; await shot("u6_decision"); Camp.d.choice = -1; U.clear()
	for q in m.g.units: if q.side == "civ": q.state = "evac"
	m.g.over = "win"; U.results(true, m.g, [["+%s suministros", 45], ["%s asciende a %s", "Jaguar", "Dragoneante"], ["%s queda en la enfermería una misión", "Cóndor"]]); await create_timer(2.0).timeout; await shot("u7_resultado")
	m.hud.show_panel("opciones"); await create_timer(0.4).timeout; await shot("u8_opciones"); m.hud.show_panel("sueltas"); await create_timer(0.4).timeout; await shot("u9_sueltas"); m.hud.show_panel("creditos"); await create_timer(0.4).timeout; await shot("ua_creditos")
