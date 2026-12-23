extends SceneTree
## Juega una misión completa en la vista real (acelerada): -s tests/full.gd -- <carpeta> <misión> <semilla>
## En la misión 0 empieza con clics de verdad. Luego recorre resultados, diálogo, decisión y vuelta al campamento.
const Bot = preload("res://tests/bot.gd")
const Camp = preload("res://scripts/camp.gd")
const Opts = preload("res://scripts/opts.gd")
var m; var k := 0
func ok(c: bool, t: String) -> void: if not c: push_error("FALLA: " + t); print("SCRIPT ERROR: prueba: ", t)
func _initialize() -> void:
	k = int(OS.get_cmdline_user_args()[1]); Camp.path = "user://prueba_full%d.json" % k; Opts.path = "user://prueba.cfg"
	Camp.fresh(); Camp.d.mission = k; for u in Camp.d.roster: u.xp = k * 2
	Camp.save(); run()
func idle() -> void:
	while m.busy and not m.g.over: await process_frame
func mouse(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p
		root.push_input(e, true); await process_frame
func scene() -> void:
	while current_scene == null or not "hud" in current_scene or current_scene.hud == null or current_scene.hud.screen == null: await process_frame
	m = current_scene
func run() -> void:
	change_scene_to_file("res://main.tscn"); await scene(); m.g.rng.seed = int(OS.get_cmdline_user_args()[2]); m.begin(); await create_timer(0.8).timeout; await idle()
	if OS.get_cmdline_user_args().size() > 3: for u in m.g.units: if u.side != "gue": u.max += 25; u.hp += 25      # para ver el camino de la victoria
	if k == 0:
		var u = m.g.units[0]; var goal := Vector2i(4, 10)
		await mouse(m.cam.unproject_position(m.world.at(goal))); await idle(); ok(u.pos == goal and u.ap == 1, "el clic no movió al soldado"); await create_timer(0.3).timeout
		await mouse(m.hud.bar.get_children().filter(func(b): return b.id == "overwatch")[-1].get_global_rect().get_center()); ok(m.act == "overwatch", "botón de habilidad")
		await mouse(m.hud.aim_btn.get_global_rect().get_center()); await idle(); ok(u.ow, "confirmar vigilancia"); print("clics OK")
	Engine.time_scale = 20
	while not m.g.over and m.g.turn < 40:
		Bot.bot_turn(m.g)
		if not m.g.over: m.g.end_turn()
		await m.play()
	Engine.time_scale = 1; print("fin ", k, ": ", m.g.over, " turno ", m.g.turn, " ", m.g.why, " ", m.g.units.filter(func(q): return q.side != "gue").map(func(q): return "%s %s %s" % [q.cls, q.state, q.pos]) if m.g.over == "lose" else "")
	var won: bool = m.g.over == "win"; ok(m.g.over != "", "la misión no terminó"); await create_timer(1.6).timeout; ok(m.hud.screen == m.hud.ui, "sin pantalla final")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/final_%d.png" % [OS.get_cmdline_user_args()[0], k])
	if won:                                          # diálogo → decisión → campamento o final
		ok(Camp.d.mission == mini(k + 1, 5), "la campaña no avanzó"); var old = m; m.after_win()
		for i in 400:
			await create_timer(0.03).timeout
			if not is_instance_valid(old) or current_scene != old or old.hud.ui.get_child_count() and k == 5 and Camp.d.done and i > 200: break
			var ui = old.hud.ui
			if ui.has_meta("wait"): ui.set_meta("skip", true); ui.next.emit()
			elif Camp.d.choice >= 0: for b in ui.find_children("*", "Button", true, false): if b.text.contains("legitimidad"): b.pressed.emit(); break
		ok(Camp.d.choice == -1, "decisión sin resolver")
		if k < 5: await scene(); ok(m.g.idx == k + 1, "no cargó la misión siguiente"); print("campamento OK")
		else: ok(Camp.d.done, "sin final"); await create_timer(1.0).timeout; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/final_acto.png")
	print("FULL OK"); quit()
