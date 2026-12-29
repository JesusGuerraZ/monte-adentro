extends SceneTree
## Fila de personajes para revisar modelos: godot -s tests/viewer.gd -- <carpeta>
const Kit = preload("res://scripts/kit.gd")
const Rig = preload("res://scripts/rig.gd")
func _initialize() -> void: run()
func run() -> void:
	var i := Image.create(4, 4, false, Image.FORMAT_R8); i.fill(Color.WHITE); Kit.globals(ImageTexture.create_from_image(i))
	print("texturas ", Time.get_ticks_msec())
	var out := OS.get_cmdline_user_args()[0]; var w := Node3D.new(); root.add_child(w)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d968c"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c2ccd4"); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.75, 0.6, 0); l.light_energy = 2.2; l.light_color = Color("ffe6c4"); l.shadow_enabled = true; w.add_child(l)
	var c := Camera3D.new(); c.fov = 30; w.add_child(c)
	var cls := ["asalto", "explosivos", "enfermera", "tirador", "civil", "civil", "combatiente", "explorador", "ametralladorista", "comandante"]; var rs := []
	for k in cls.size():
		var r := Rig.new(cls[k], k); r.position = Vector3(-(k % 5) * 1.1, 0, 20 - (k / 5) * 20); r.face_y = 0.35 if k < 6 else -0.2; w.add_child(r); rs.append(r)
		if k in [1, 7]: r.mode = "aim"
		if k in [2, 8]: r.low = 1.0
		if k == 3: r.mode = "run"
	print("cargado ", Time.get_ticks_msec())
	for s in [["a_fila1", Vector3(-2.2, 1.4, 26), Vector3(-2.2, 0.95, 20)], ["b_fila2", Vector3(-2.2, 1.4, 6), Vector3(-2.2, 0.95, 0)], ["c_cara", Vector3(0.42, 1.74, 21.15), Vector3(0, 1.66, 20)], ["d_espalda", Vector3(-1.0, 2.0, 17.4), Vector3(-0.8, 1.1, 20)], ["e_cara2", Vector3(-1.0, 1.74, 21.0), Vector3(-1.1, 1.62, 20)], ["f_cara3", Vector3(-4.0, 1.74, 1.2), Vector3(-4.4, 1.6, 0)]]:
		c.look_at_from_position(s[1], s[2]); await create_timer(0.15).timeout; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "/" + s[0] + ".png")
	print("fin ", Time.get_ticks_msec()); quit()
