extends SceneTree
## Capturas de una misión: godot -s tests/look.gd -- <carpeta> <misión> [idioma 0-2]
const Camp = preload("res://scripts/camp.gd")
const Opts = preload("res://scripts/opts.gd")
var m
func _initialize() -> void:
	Camp.path = "user://prueba_look%s.json" % OS.get_cmdline_user_args()[1]; Opts.path = "user://prueba.cfg"; Opts.save("idioma", int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else -1); Camp.fresh(); Camp.d.mission = int(OS.get_cmdline_user_args()[1]); Camp.save()
	m = load("res://main.tscn").instantiate(); root.add_child(m); run()
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image(); i.resize(1300, 731, Image.INTERPOLATE_BILINEAR); i.save_png("%s/m%s_%s.png" % [OS.get_cmdline_user_args()[0], OS.get_cmdline_user_args()[1], n])
func run() -> void:
	while m.hud == null or m.hud.screen == null: await process_frame
	var t0 := Time.get_ticks_msec(); await create_timer(1.3).timeout; await shot("a_titulo")
	m.begin(); await create_timer(1.6).timeout; await shot("b_inicio")
	m.hud.visible = false; m.world.fog_goal.fill(255); m.pivot = m.title_at(); m.dist_to = 30; m.yaw_to = deg_to_rad(-35); await create_timer(1.3).timeout; await shot("c_mapa")
	var t := Time.get_ticks_msec(); for i in 30: await process_frame
	print("mision %s  carga %d ms  %.1f ms por cuadro" % [OS.get_cmdline_user_args()[1], t0, (Time.get_ticks_msec() - t) / 30.0]); quit()
