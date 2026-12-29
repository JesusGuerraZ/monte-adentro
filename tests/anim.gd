extends SceneTree
## Secuencias de animación en hojas de contacto: godot -s tests/anim.gd -- <carpeta>
const Rig = preload("res://scripts/rig.gd")
const Kit = preload("res://scripts/kit.gd")
var cam := Camera3D.new(); var w := Node3D.new(); var out: String
func _initialize() -> void: out = OS.get_cmdline_user_args()[0]; run()
func seq(n: String, cls: Array, setup: Callable, times: int, step: float, every := Callable()) -> void:
	var rs := []; for i in cls.size(): var r := Rig.new(cls[i], i); r.position = Vector3(i * 1.3 - 0.65, 0, 0) * (1.0 if n != "an_muerte_a" and n != "an_muerte_b" else 1.7); r.face_y = 0.9 if i == 0 else -0.6; r.rotation.y = r.face_y; w.add_child(r); rs.append(r)
	await create_timer(0.4).timeout; setup.call(rs); var sheet := Image.create(500 * 4, 440 * ceili(times / 4.0), false, Image.FORMAT_RGB8)
	for i in times:
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(500, 440, Image.INTERPOLATE_BILINEAR); sheet.blit_rect(im, Rect2i(0, 0, 500, 440), Vector2i(i % 4 * 500, i / 4 * 440))
		await create_timer(step).timeout; if every.is_valid(): every.call(rs)
	sheet.save_png("%s/%s.png" % [out, n]); for r in rs: r.queue_free()
	await process_frame
func run() -> void:
	root.size = Vector2i(1000, 880); await process_frame; Kit.globals(ImageTexture.create_from_image(_white())); root.add_child(w); w.add_child(cam); cam.look_at_from_position(Vector3(0, 1.5, 5.4), Vector3(0, 0.88, 0)); cam.fov = 22; cam.current = true
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("7c8a80"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.6; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.5, 0); l.shadow_enabled = true; l.light_energy = 1.6; w.add_child(l); var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); f.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color("5a6450"); f.material_override = m; w.add_child(f)
	var o := OS.get_cmdline_user_args(); var only: String = o[1] if o.size() > 1 else ""
	if only in ["", "muerte"]:
		cam.fov = 34
		await seq("an_muerte_a", ["combatiente", "asalto"], func(rs): rs[0].struck(Vector3(-0.8, 0, -0.6), 1.0, true); rs[1].struck(Vector3(-0.56, 0, 0.82), 0.6, true), 12, 0.13)
		await seq("an_muerte_b", ["explorador", "enfermera"], func(rs): for r in rs: r.mode = "aim"; r.struck(Vector3(1, 0, 0), 0.9, true), 12, 0.13)
	if only in ["", "vida"]:
		cam.fov = 22
		await seq("an_corre", ["asalto", "combatiente"], func(rs): for r in rs: r.mode = "run"; r.speed = 6.0, 8, 0.07, func(rs): for r in rs: r.speed = 6.0)
		await seq("an_poses", ["tirador", "francotirador"], func(rs): rs[0].low = 1.0; rs[1].mode = "aim", 4, 0.3, func(rs): rs[0].mode = "aim"; rs[1].low = 1.0)
		await seq("an_recarga", ["asalto", "combatiente"], func(rs): rs[0].mode = "aim"; for r in rs: r.reload(), 12, 0.11)
		await seq("an_actos", ["enfermera", "asalto"], func(rs): rs[0].play("cura", 0.0, 5.0); rs[1].play("lanza", 0.0, 1.3), 12, 0.13)
		await seq("an_golpe", ["asalto", "combatiente"], func(rs): rs[0].struck(Vector3(-0.8, 0, -0.6), 0.8, false); rs[1].mode = "kneel"; rs[1].drop_gun(), 8, 0.08)
	print("OK"); quit()
func _white() -> Image: var i := Image.create(4, 4, false, Image.FORMAT_R8); i.fill(Color.WHITE); return i
