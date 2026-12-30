extends Node3D
## Controlador: entrada, cámara y reproducción de los eventos que produce el motor de reglas.
const B = preload("res://scripts/builder.gd")
const Kit = preload("res://scripts/kit.gd")
const R = preload("res://scripts/rules.gd")
const Rig = preload("res://scripts/rig.gd")
const World = preload("res://scripts/world.gd")
const Hud = preload("res://scripts/hud.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Opts = preload("res://scripts/opts.gd")
const T := World.T
const Camp = preload("res://scripts/camp.gd")
const Story = preload("res://scripts/story.gd")
static var enter := "title"      # title | intro | hub | deploy
static var faces := {}
static var asked := false

var g
var world
var hud
var sfx
var cam := Camera3D.new()
var rigs := {}
var snap: Array = []
var seen: Array = []
var meta := {}
var sel := -1
var act := ""
var tgt := -1
var tile := Vector2i(-1, -1)
var hover := Vector2i(-1, -1)
var busy := true
var started := false
var ranges := {}
var pivot := Vector3(4, 0, 17)
var yaw := deg_to_rad(-90.0)
var yaw_to := deg_to_rad(-90.0)
var dist := 17.0
var dist_to := 17.0
var shoulder: Array = []       # [posición, mirada] mientras se apunta
var cpos := Vector3.ZERO
var clook := Vector3.ZERO
var shake := 0.0
var range_mesh := MeshInstance3D.new()
var path_mesh := MeshInstance3D.new()
var area_mesh := MeshInstance3D.new()
var cursor := MeshInstance3D.new()
var shields: Array[MeshInstance3D] = []
var smoke_nodes := {}
var puffs := MultiMeshInstance3D.new()
var parts: Array = []
var pi := 0
var flash_light := OmniLight3D.new()
var said := {}
var hot := -1
var preview := 0
var ring := MeshInstance3D.new()
var slow := 0.0
var frames := 0

func _ready() -> void:
	Opts.load_all(); fullscreen(Opts.v.completa); get_tree().paused = false; Engine.time_scale = 1.0
	if Camp.d.is_empty() and not Camp.load_game(): Camp.fresh()
	hud = Hud.new(); hud.main = self; add_child(hud); hud.portraits = faces
	for i in 3: await get_tree().process_frame       # deja ver la pantalla de carga
	g = R.new(0, Opts.v.dificultad, Camp.mission(), Camp.cfg())
	sfx = Sfx.new(); add_child(sfx)
	world = World.new(); add_child(world); world.build(g); world.quality(Opts.v.calidad); volume(Opts.v.volumen)
	add_child(cam); cam.fov = 48; cam.far = 400; sfx.ambient(world.look.amb_snd)
	for n in [range_mesh, path_mesh, area_mesh, cursor]: add_child(n); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4: var s := MeshInstance3D.new(); add_child(s); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shields.append(s)
	add_child(flash_light); flash_light.light_color = Color("ffc56b"); flash_light.omni_range = 9; flash_light.light_energy = 0
	_make_puffs()
	hud.cycle.connect(_cycle)
	hud.ability.connect(press); hud.end_turn.connect(finish_turn); hud.pick.connect(select); hud.confirm.connect(confirm); hud.cancel.connect(cancel)
	hud.start.connect(begin)
	var tp := Time.get_ticks_msec(); await _portraits(); if OS.is_stdout_verbose(): print("retratos ", Time.get_ticks_msec() - tp)
	tp = Time.get_ticks_msec(); _spawn(); if OS.is_stdout_verbose(): print("spawn ", Time.get_ticks_msec() - tp)
	world.fog_goal.fill(255); _make_ring()
	var mode := enter; enter = "title"
	match mode:
		"hub":
			hud.unload(); hud.screen = hud.ui; Camp.single = -1
			if Camp.d.choice >= 0: await hud.ui.decide()      # cerró el juego antes de decidir
			hud.ui.hub()
		"deploy": hud.unload(); hud.screen = hud.ui; sfx.music("calma"); await _brief()
		"intro": hud.unload(); hud.screen = hud.ui; sfx.music("duelo"); await hud.ui.cards(Story.INTRO); await _brief()
		_: Camp.single = -1; hud.title_screen(); sfx.music("calma")

func _spawn() -> void:
	for id in rigs: rigs[id].queue_free()
	rigs = {}; said = {}; sel = -1; hud.gsteps = Hud.GUIDES[g.idx] if Camp.single >= 0 or true else []; hud.guide_i = 0
	for u in g.units: _rig(u)
	hud.build_cards(g.units); _live()
	if g.heli: world.heli.visible = true; world.heli.position = world.heli_spot(); world.heli.rotation.y = _heli_yaw()
func _heli_yaw() -> float: return PI / 2 * (1 if g.m.has("yaw") else -1)

# ---------- campaña ----------
func go(mode: String) -> void:
	enter = mode; get_tree().paused = false; Engine.time_scale = 1.0
	if hud: await hud.fade(1.0, 0.25)
	get_tree().reload_current_scene()
func restart(again: bool) -> void: go("deploy" if again else "title")
func new_campaign() -> void: Camp.fresh(); Camp.save(); go("intro")
func deploy() -> void:                               # la escuadra pudo cambiar: se rehacen las reglas, no el escenario
	sfx.hit("ok"); g = R.new(0, Opts.v.dificultad, Camp.mission(), Camp.cfg()); world.g = g; world.sync_mines(); _spawn(); await _brief()
func _brief() -> void:
	await hud.ui.talk(Story.BRIEF[g.m.id], g.m.id); begin(true)
func after_win() -> void:
	sfx.music("duelo"); await hud.ui.talk(Story.OUTRO[g.m.id], g.m.id)
	if Camp.single >= 0: go("title"); return
	if Camp.d.choice >= 0: await hud.ui.decide()
	if Camp.d.done: await hud.ui.ending()
	else: go("hub")

func fullscreen(on: bool) -> void: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
func volume(x: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(x, 0.001)))
func _make_ring() -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.5; t.outer_radius = 0.56; t.ring_segments = 4; ring.mesh = t; ring.scale.y = 0.2
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(2.2, 1.5, 0.35); ring.material_override = m; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ring)

func _rig(u: Dictionary) -> void:
	var r := Rig.new(u.cls, u.id, u.skin, u.look)
	r.position = world.at(u.pos)
	r.face_y = PI / 2 if u.side != "gue" else -PI / 2
	if g.m.tipo == "defensa" and u.side == "gue": r.face_y = atan2(14 - u.pos.x, 12 - u.pos.y)
	r.rotation.y = r.face_y
	add_child(r); rigs[u.id] = r

const SKINS := ["asalto", "explosivos", "enfermera", "tirador", "asalto2", "tirador2", "civil0", "civil1", "combatiente", "explorador", "ametralladorista", "comandante", "patrullero", "sicario", "capataz", "contador"]
static var face_of := {}      # soldado -> apariencia con la que se hizo su retrato
func _portraits() -> void:
	var list := []                                    # [clave, clase, piel, apariencia]
	for k in SKINS: if not faces.has(k): list.append([k, k.trim_suffix("2") if not k.begins_with("civil") else "civil", k, {}])
	for u in Camp.d.roster: var h := hash([u.cls, u.look]); if face_of.get(Camp.face(u)) != h: face_of[Camp.face(u)] = h; list.append([Camp.face(u), u.cls, "", u.look])
	if list.is_empty(): return
	var vp := SubViewport.new(); vp.size = Vector2i(320, 260); vp.own_world_3d = true; vp.transparent_bg = false; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("4a5a48"); env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("c8d2d0"); env.ambient_light_energy = 0.7
	var c := Camera3D.new(); c.environment = env; c.fov = 19; vp.add_child(c); c.look_at_from_position(Vector3(-100 + 0.42, 1.70, 1.5), Vector3(-100, 1.655, 0)); c.current = true
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 0.7, 0); l.light_energy = 2.6; vp.add_child(l)
	for q in list:
		var r := Rig.new(q[1], 0, q[2], q[3]); r.base = 0.0; r.posed = true; r.position.x = -100; vp.add_child(r)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		faces[q[0]] = ImageTexture.create_from_image(vp.get_texture().get_image())
		vp.remove_child(r); r.queue_free()
	faces["francotirador"] = faces["explorador"]
	vp.queue_free()

func begin(cinema := false) -> void:
	if started: return
	started = true; yaw = deg_to_rad(-90); yaw_to = yaw; dist = 17.0; dist_to = 17.0
	if hud.screen and hud.screen != hud.ui: var sc = hud.screen; var tw := create_tween(); tw.tween_property(sc, "modulate:a", 0.0, 0.35); tw.tween_callback(sc.queue_free)
	hud.screen = null; hud.close_panel(); hud.ui.clear()
	world.fog_goal = g.fog(); world.sync_mines(); _sync()
	if cinema and Opts.v.cine > 0: await _opening()
	hud.playing(true); shoulder = []
	for q in Story.RADIO[g.m.id]: _say(q[0], q[1])
	busy = false; _mood()
	select(0)

## Apertura: la cámara baja hacia el objetivo y vuelve a la escuadra.
var skipped := false
func _opening() -> void:
	hud.bars(true); hud.title_card(tr(g.m.place) + "  ·  " + tr(g.m.when), g.m.name, g.m.goal); sfx.hit("sting", -8); skipped = false
	var o := Vector3.ZERO; var h: Array = g.m.houses[0]; o = world.at(Vector2i(h[0] + h[2] / 2, h[1] + h[3] / 2)); var s0: Vector3 = rigs[0].position
	world.fog_goal.fill(255); cut = true
	await _path([[o + Vector3(-15, 10, 15), o + Vector3(0, 1, 0)], [o + Vector3(-7, 5.5, 13), o + Vector3(1, 1, 0)]], 3.0)
	if not skipped: cut = true; await _path([[s0 + Vector3(5.5, 1.3, 2.6), s0 + Vector3(0, 1.2, 0)], [s0 + Vector3(4.2, 1.7, -2.4), s0 + Vector3(0, 1.2, 0)]], 2.6)
	world.fog_goal = g.fog(); hud.bars(false)
var cut := false             # salta sin transición a la próxima toma
func _path(k: Array, d: float) -> void:
	var t := 0.0
	while t < d and not skipped: var q := smoothstep(0.0, 1.0, t / d); shoulder = [k[0][0].lerp(k[1][0], q), k[0][1].lerp(k[1][1], q)]; rigid = true; await get_tree().process_frame; t += get_process_delta_time()
	rigid = false
var rigid := false           # la cámara sigue la toma sin suavizado

func _mood() -> void:
	if g.over: return
	sfx.music("combate" if not g.concealed and g.alive("gue").any(func(e): return e.active) else "sigilo", -13)

func _say(cls: String, txt: String) -> void:
	for u in g.units: if u.cls == cls and u.side == "mil" and u.state == "ok": hud.say(u.skin, u.name, txt); return

# ---------- estado ----------
func _live() -> void:
	snap = g.units.map(func(u): return u.duplicate())
	seen = g.seen_enemies()
	meta = {"legit": g.legit, "intel": g.intel, "turn": g.turn, "side": g.side, "hid": g.concealed, "heli": g.heli, "reinf": g.reinf_at}
	_sync()

func shown(u: Dictionary) -> bool: return u.side != "gue" or seen.has(u.id)

func cover_icon(u: Dictionary) -> int:
	# Peor cobertura frente a los enemigos que se conocen: vacío = flanqueado
	var w := 41
	for o in snap:
		if o.state == "ok" and (o.side == "gue") != (u.side == "gue") and o.side != "civ" and shown(o) and g.los(o.pos, u.pos): w = mini(w, g.cover(o.pos, u.pos))
	if w == 41:
		w = 0
		for d in R.DIRS: w = maxi(w, g.cover_side(u.pos, d))
	return w

func _sync() -> void:
	for u in snap:
		if not rigs.has(u.id): _rig(u)
		var r = rigs[u.id]
		r.visible = started and shown(u) and u.state != "evac"
		match u.state:
			"dead", "down": r.mode = "dead"
			"captured": r.mode = "kneel"; r.drop_gun()
			"tied": r.mode = "tied"
			"ok":
				if r.mode in ["run", "tied", "dead", "kneel"]: r.mode = "idle"
		r.weak = 1.0 if u.state == "ok" and u.hp * 5 <= u.max * 2 else 0.0
		r.low = 1.0 if u.npc or u.state == "ok" and (u.hunk or (u.active and not meta.get("hid", false) or u.side == "mil") and _low_cover(u.pos)) else (0.35 if meta.get("hid", false) and u.side == "mil" else 0.0)
	hud.danger = 1.0 if sel >= 0 and started and snap[sel].state == "ok" and snap[sel].hp * 5 <= snap[sel].max * 2 and snap[sel].side == "mil" else 0.0
	hud.refresh(g, snap, meta, sel, not busy)

func _low_cover(p: Vector2i) -> bool:
	for d in R.DIRS:
		if g.cover_side(p, d) == 20: return true
	return false

func select(id: int) -> void:
	if busy or not started: return
	var u: Dictionary = g.units[id]
	if u.side == "gue" or u.state != "ok" or u.npc: return
	cancel()
	sel = id
	pivot = rigs[id].position
	sfx.hit("ui")
	_show_range(); _sync()

func next(step := 1) -> void:
	var n: int = g.units.size()
	for i in range(1, n + 1):
		var u: Dictionary = g.units[posmod(sel + i * step, n)]
		if u.side != "gue" and u.state == "ok" and u.ap > 0: select(u.id); return

func _show_range() -> void:
	range_mesh.mesh = null; ranges = {}
	if sel < 0: return
	var u: Dictionary = g.units[sel]
	if u.ap < 1 or u.state != "ok": return
	ranges = g.reach(u, u.mob * u.ap)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _flat(false))
	for band in range(1, u.ap + 1):
		var c := Color("f2c14b") if band == u.ap and u.ap > 1 else Color("7fd0e8")
		for p in ranges:
			if ranges[p][0] > u.mob * band + 0.01: continue
			var o: Vector3 = world.at(p, 0.05 + band * 0.005)
			for d in R.DIRS:
				var q: Vector2i = p + d
				if ranges.has(q) and ranges[q][0] <= u.mob * band + 0.01: continue
				var m := o + Vector3(d.x, 0, d.y) * T * 0.48
				var s := Vector3(d.y, 0, d.x) * T * 0.5
				_strip(im, m - s, m + s, Vector3(d.x, 0, d.y) * 0.035, c)
			if band == 1: _fill(im, o, T * 0.5, Color(c, 0.028))
	im.surface_end()
	range_mesh.mesh = im

func _flat(top := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = top; m.disable_fog = true
	return m

func _tri(im: ImmediateMesh, pts: Array, c: Color) -> void:
	for p in pts: im.surface_set_color(c); im.surface_add_vertex(p)
func _strip(im: ImmediateMesh, a: Vector3, b: Vector3, w: Vector3, c: Color) -> void:
	_tri(im, [a - w, b - w, b + w, a - w, b + w, a + w], c)
func _fill(im: ImmediateMesh, o: Vector3, h: float, c: Color) -> void:
	_tri(im, [o + Vector3(-h, 0, -h), o + Vector3(h, 0, -h), o + Vector3(h, 0, h), o + Vector3(-h, 0, -h), o + Vector3(h, 0, h), o + Vector3(-h, 0, h)], c)

# ---------- entrada ----------
func _tile_under(mp: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(mp); var d := cam.project_ray_normal(mp)
	if d.y >= -0.01: return Vector2i(-1, -1)
	for l in range(3, -1, -1):
		var w := o + d * ((l * World.LH - o.y) / d.y)
		var p := Vector2i(floori(w.x / T), floori(w.z / T))
		if g.inside(p) and g.level(p) == l: return p
	return Vector2i(-1, -1)

func _unhandled_input(e: InputEvent) -> void:
	if not started or g.over: return
	if e.is_pressed() and not e is InputEventMouseMotion: skipped = true
	if not hud.game.visible: return
	if e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE): yaw_to -= e.relative.x * 0.006
		else: _hover(_tile_under(e.position))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: dist_to = maxf(9, dist_to - 1.5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist_to = minf(32, dist_to + 1.5)
		elif e.button_index == MOUSE_BUTTON_LEFT and not busy: click(_tile_under(e.position))
	elif e is InputEventPanGesture: dist_to = clampf(dist_to + e.delta.y * 0.6, 9, 32)
	elif e is InputEventMagnifyGesture: dist_to = clampf(dist_to / e.factor, 9, 32)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_Q: yaw_to += PI / 4
			KEY_E: yaw_to -= PI / 4
			KEY_F11: Opts.save("completa", not Opts.v.completa); fullscreen(Opts.v.completa)
		if busy: return
		match e.keycode:
			KEY_TAB:
				if act != "" and tgt >= 0: _cycle(-1 if e.shift_pressed else 1)
				else: next(-1 if e.shift_pressed else 1)
			KEY_ESCAPE:
				if act != "": cancel()
				else: hud.toggle_pause()
			KEY_SPACE, KEY_ENTER: confirm()
			KEY_BACKSPACE: finish_turn()
		if e.keycode >= KEY_1 and e.keycode <= KEY_9 and sel >= 0:
			var ab: Array = g.abilities(g.units[sel])
			if e.keycode - KEY_1 < ab.size(): press(ab[e.keycode - KEY_1])

func _hover(p: Vector2i) -> void:
	if p == hover: return
	hover = p
	path_mesh.mesh = null; cursor.mesh = null
	for s in shields: s.mesh = null
	if busy or p.x < 0: return
	if act != "" and R.ABIL[act].target == "tile": _area(p); return
	if act != "" or sel < 0: return
	hud.cursor([]); hot = -1
	var on: Dictionary = g.unit_at(p)
	if on and shown(on) and on.side == "gue" and on.state == "ok":
		var me: Dictionary = g.units[sel]; hot = on.id
		if me.side == "mil": hud.cursor([[on.name, Hud.RED], [tr("Clic para apuntar: %d%%") % g.hit(me, on).pct, Hud.PAPER]] if g.los(me.pos, on.pos) else [[on.name, Hud.RED], ["Sin línea de visión", Hud.PAPER]])
		return
	if not ranges.has(p): return
	var u: Dictionary = g.units[sel]
	var dash: bool = ranges[p][0] > u.mob * maxi(1, u.ap - 1) + 0.01 and u.ap > 1
	var c := Color("f2c14b") if dash else Color("7fd0e8")
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _flat())
	var prev: Vector3 = world.at(u.pos, 0.12)
	for q in g.path_to(ranges, p):
		var n: Vector3 = world.at(q, 0.12)
		_strip(im, prev, n, (n - prev).cross(Vector3.UP).normalized() * 0.05, c); prev = n
	_fill(im, world.at(p, 0.1), 0.6, Color(c, 0.35)); im.surface_end(); path_mesh.mesh = im
	for i in 4:
		var d: Vector2i = R.DIRS[i]; var cv: int = g.cover_side(p, d)
		if cv: _shield3d(shields[i], p, d, cv, c)
	if p != u.pos:
		var ts: Array = g.visible_targets(u, p).filter(func(t): return seen.has(t.id))
		var fl := ts.filter(func(t): return g.cover(p, t.pos) == 0).size()
		var ls := [["Correr: gasta todo" if dash else "Mover: 1 acción", c]]
		if ts.size(): ls.append([tr("%d a la vista") % ts.size() + (", " + tr("%d sin cobertura") % fl if fl else ""), Hud.GOLD if fl else Hud.PAPER])
		if not g.concealed and ts.any(func(t): return g.cover(t.pos, p) == 0): ls.append(["Quedas expuesto", Hud.RED])
		if g.concealed and ts.any(func(t): return g.dist(t.pos, p) <= R.DETECT): ls.append(["Te descubrirán aquí", Hud.RED])
		hud.cursor(ls)

func _shield3d(n: MeshInstance3D, p: Vector2i, d: Vector2i, cv: int, c: Color) -> void:
	var o: Vector3 = world.at(p, 0.75) + Vector3(d.x, 0, d.y) * T * 0.46
	var r := Vector3(d.y, 0, d.x) * 0.24; var up := Vector3.UP * 0.32
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _flat())
	var top := up if cv == 40 else Vector3.ZERO
	_tri(im, [o - r - up * 0.3, o + r - up * 0.3, o - up * 1.1], c)
	_tri(im, [o - r + top, o + r + top, o + r - up * 0.3, o - r + top, o + r - up * 0.3, o - r - up * 0.3], c)
	if cv == 20: _tri(im, [o - r + up, o + r + up, o + r, o - r + up, o + r, o - r], Color(c, 0.22))
	im.surface_end(); n.mesh = im

func _area(p: Vector2i) -> void:
	tile = p
	var u: Dictionary = g.units[sel]
	var ok: bool = g.dist(u.pos, p) <= 9 and g.los(u.pos, p)
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _flat())
	var hits := []
	for q in g.blast_tiles(p):
		_fill(im, world.at(q, 0.1), T * 0.47, Color(Color("e8622f") if ok else Color("888888"), 0.42))
		for o in snap:
			if o.pos == q and shown(o) and o.state in ["ok", "tied"]: hits.append(tr(o.name) if o.side != "mil" else o.nick)
	im.surface_end(); area_mesh.mesh = im
	hud.show_aim(R.ABIL[act].name, {}, (tr("En el área: %s") % (", ".join(hits) if hits.size() else tr("nadie"))) if ok else "Fuera de alcance o sin línea de visión")
	hud.aim_btn.disabled = not ok

func click(p: Vector2i) -> void:
	if p.x < 0 or busy: return
	hover = Vector2i(-9, 0); _hover(p)
	if act != "" and R.ABIL[act].target == "tile":
		confirm(); return
	var o: Dictionary = g.unit_at(p)
	if o and shown(o):
		if act != "" and g.targets(g.units[sel], act).has(o): _target(o.id); return
		if o.side == "gue": aim_at(o.id); return
		if o.state == "ok" and act == "": select(o.id); return
	if act != "" or sel < 0 or not ranges.has(p): return
	var cov: bool = g.has_cover(p)
	if g.move(g.units[sel], p):
		hud.guide("move"); if cov: hud.guide("cover")
		await play()

func aim_at(id: int) -> void:
	if busy or sel < 0: return
	press("shoot")
	if act == "shoot" and g.targets(g.units[sel], act).any(func(t): return t.id == id): _target(id)

func press(a: String) -> void:
	if busy or sel < 0: return
	var u: Dictionary = g.units[sel]
	var why: String = g.why_not(u, a)
	if why: hud.floater(rigs[sel].position + Vector3.UP * 2.3, why, Hud.RED); sfx.hit("no", -8); return
	cancel(); act = a; sfx.hit("ui")
	range_mesh.mesh = null; path_mesh.mesh = null
	match R.ABIL[a].target:
		"self": 
			hud.show_aim(R.ABIL[a].name, {}, R.ABIL[a].desc); hud.aim_btn.disabled = false
		"tile":
			hud.show_aim(R.ABIL[a].name, {}, "Señala una casilla y haz clic"); hud.aim_btn.disabled = true
		_:
			var ts: Array = g.targets(u, a)
			ts.sort_custom(func(x, y): return _chance(u, x).pct > _chance(u, y).pct)
			_target(ts[0].id)
	_sync()

func _chance(u: Dictionary, t: Dictionary) -> Dictionary:
	if t.side != "gue": return {"pct": 100 - t.hp * 5, "crit": 0, "parts": []}
	if act == "surrender": return g.surrender_chance(u, t)
	return g.hit(u, t, "deadeye" if act == "deadeye" else "")

func _cycle(d: int) -> void:
	var ts: Array = g.targets(g.units[sel], act).map(func(t): return t.id)
	_target(ts[posmod(ts.find(tgt) + d, ts.size())])

func _target(id: int) -> void:
	tgt = id
	var u: Dictionary = g.units[sel]; var t: Dictionary = g.units[id]
	_face(u.id, t.pos); hud.aim_btn.disabled = false
	if t.side != "gue":
		hud.show_aim(tr("Botiquín: %s") % (t.nick if t.side == "mil" else tr(t.name)), {}, tr("Cura %d puntos") % (7 if g.has(u, "manos") else 4) if t.state == "ok" else "Estabiliza al caído"); return
	if act != "surrender": rigs[u.id].mode = "aim"
	var dm: int = 3 if act == "deadeye" else 0
	var txt := tr("Daño %d-%d") % [u.dmg[0] + dm, u.dmg[1] + dm]
	if act == "surrender": txt = "Probabilidad de que se entregue"
	elif act == "suppress": txt = "No impacta: fija al enemigo (-40 de puntería)"
	hud.show_aim(tr(t.name) + ("  · " + tr("Flanqueado") if g.cover(u.pos, t.pos) == 0 else ""), {} if act == "suppress" else _chance(u, t), txt, g.targets(u, act).size() > 1)
	preview = u.dmg[0] + dm if act in ["shoot", "deadeye"] else 0
	_shoulder(rigs[u.id].position, rigs[id].position)

func _shoulder(a: Vector3, b: Vector3) -> void:
	var d := b - a; d.y = 0; d = d.normalized()
	var r := d.cross(Vector3.UP)
	var look := a.lerp(b, 0.7) + Vector3.UP * 1.1
	shoulder = [a - d * 4.6 + Vector3.UP * 5.2, look]
	for s in [0.95, -0.95]:
		var c: Vector3 = a - d * 2.5 + r * s + Vector3.UP * 2.25
		var ok := true
		for i in 24:                                    # ¿algo alto tapa la toma?
			var w := c.lerp(b + Vector3.UP * 1.3, i / 26.0)
			var p := Vector2i(floori(w.x / T), floori(w.z / T))
			if g.inside(p) and g.level(p) * World.LH + (3.0 if g.obst(p) > 2 else g.obst(p)) > w.y: ok = false; break
		if ok: shoulder = [c, look]; return

func cancel() -> void:
	if act != "" and sel >= 0 and rigs[sel].mode == "aim": rigs[sel].mode = "idle"
	act = ""; tgt = -1; shoulder = []; area_mesh.mesh = null
	hud.aim_box.visible = false; preview = 0; hud.cursor([])
	if not busy: _show_range(); hud.refresh(g, snap, meta, sel, true)

func confirm() -> void:
	if busy or act == "" or hud.aim_btn.disabled: return
	var u: Dictionary = g.units[sel]
	var arg = null
	match R.ABIL[act].target:
		"tile": arg = tile
		"enemy", "ally": arg = g.units[tgt]
	if g.use(u, act, arg):
		hud.aim_box.visible = false; area_mesh.mesh = null; preview = 0
		hud.guide({"overwatch": "watch", "shoot": "shoot", "deadeye": "shoot", "free": "free", "disarm": "disarm", "sabotage": "sabotage", "surrender": "surrender"}.get(act, ""))
		await play()

func finish_turn() -> void:
	if busy: return
	cancel(); hud.guide("turn"); g.end_turn(); await play()

# ---------- reproducción de eventos ----------
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func _face(id: int, p: Vector2i) -> void:
	var d: Vector3 = world.at(p) - rigs[id].position
	if Vector2(d.x, d.z).length() > 0.1: rigs[id].face_y = atan2(d.x, d.z)

func play() -> void:
	busy = true; var sp0 := Engine.time_scale; if sp0 == 1.0: Engine.time_scale = [1.0, 1.25, 1.9][Opts.v.velocidad]
	range_mesh.mesh = null; path_mesh.mesh = null; hover = Vector2i(-9, 0)
	for s in shields: s.mesh = null
	hud.refresh(g, snap, meta, sel, false)
	while g.events.size():
		var e: Dictionary = g.events.pop_front()
		if e.t != "shot": snap = e.s; seen = e.seen
		meta = e.meta
		world.fog_goal = e.fog
		if e.t != "step": _sync()
		await _event(e)
		if e.meta.heli and not world.heli.visible: _call_heli()
		var nx: String = g.events[0].t if g.events.size() else ""
		if e.t == "step" and not (nx == "step" and g.events[0].id == e.id): rigs[e.id].mode = "idle"
	if sp0 == 1.0: Engine.time_scale = 1.0
	act = ""; tgt = -1; shoulder = []
	for id in rigs:
		if rigs[id].mode in ["aim", "throw"]: rigs[id].mode = "idle"
	_live(); world.sync_mines(); _smoke_sync(); _mood()
	if g.over: return
	busy = false
	if g.side == "mil":
		var u: Dictionary = g.units[sel]
		if u.state != "ok" or u.ap < 1: next()
		if g.units[sel].state != "ok": sel = -1
		if not g.units.any(func(o): return o.side != "gue" and o.state == "ok" and o.ap > 0): finish_turn(); return
	_show_range(); _sync()

func _once(k: String, cls: String, txt: String) -> void:
	if said.has(k): return
	said[k] = true; _say(cls, txt)

func _call_heli() -> void:
	_once("heli", "tirador", "Helicóptero en camino a la zona marcada con la H."); var o: Vector3 = world.heli_spot()
	_fly(o + Vector3(46 * (-1 if g.m.has("yaw") else 1), 24, 8), o, 6.0, _heli_yaw())

# ---------- cine ----------
func fast() -> bool: return Engine.time_scale > 3.0
func slowmo(f: float, d: float) -> void:               # cámara lenta: d en segundos reales
	if fast(): return
	var b := Engine.time_scale; Engine.time_scale = b * f; await get_tree().create_timer(d, true, false, true).timeout; Engine.time_scale = b

func _clear_view(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 20):
		var w := a.lerp(b, i / 20.0); var p := Vector2i(floori(w.x / T), floori(w.z / T))
		if g.inside(p) and g.level(p) * World.LH + (4.0 if g.sym(p) in ["T", "P"] else (2.9 if g.obst(p) > 2 else g.obst(p) + 0.2)) > w.y: return false
	return true

## Mejor toma baja de `b`, vista desde el lado de `dir` (o vacía si todo está tapado).
func _shot_of(b: Vector3, dir: Vector3, r := 3.4) -> Array:
	var tgt_p := b + Vector3.UP * 1.05
	for ang in [0.75, -0.75, 1.25, -1.25, 0.3, -0.3, 2.0, -2.0, 2.7]:
		for h in [1.0, 2.1]:
			var c: Vector3 = b + dir.rotated(Vector3.UP, ang) * r + Vector3.UP * h
			if _clear_view(c, tgt_p): return [c, tgt_p]
	return []

func _hurt_event(e: Dictionary) -> void:
	var r = rigs[e.id]; var u: Dictionary = snap[e.id]; var dead: bool = u.state != "ok" or u.hp <= 0; var from: Vector3 = last_from if last_from != Vector3.INF else r.position + Vector3.FORWARD
	var dir: Vector3 = (r.position - from); dir.y = 0; dir = dir.normalized() if dir.length() > 0.1 else Vector3.BACK
	r.walls = _walls(u.pos) if dead else []; r.struck(dir, clampf(e.dmg / 5.0, 0.3, 1.2), dead)
	if not r.visible: return
	hud.floater(r.position + Vector3.UP * 2.2, "-%d" % e.dmg, Hud.GOLD if u.side == "gue" else Hud.RED)
	burst(r.position + Vector3.UP * 1.25 - dir * 0.15, 9, Color("8d7a5a"), 2.4, 0.16); burst(r.position + Vector3.UP * 0.05, 5, Color("9a8562"), 1.2, 0.4); sfx.hit("hit", -3)
	if u.side == "gue": shake = maxf(shake, 0.12 if not dead else 0.2); await slowmo(0.06, 0.07 if not dead else 0.11)     # golpe seco
	else:
		shake = maxf(shake, 0.4); hud.pain(0.55 + e.dmg * 0.09); sfx.hit("hurt", -1); if e.dmg >= 4 or dead: sfx.muffle(1.6); sfx.hit("ring", -20)
		await slowmo(0.12, 0.16)
		if u.state == "ok" and u.hp * 5 <= u.max * 2: sfx.hit("heart", -2); _say_hurt(u)
	await wait(0.4)
const PAINS := ["¡Me dieron! Sigo aquí.", "Duele, pero puedo caminar.", "Necesito un botiquín, rápido.", "No me dejen aquí."]
func _say_hurt(u: Dictionary) -> void:
	if u.side == "mil" and not said.has("h%d" % u.id): said["h%d" % u.id] = true; hud.say(u.skin, u.name, PAINS[u.id % 4])
var last_from := Vector3.INF

## Cajas de los obstáculos vecinos, para que el cuerpo caiga contra ellos y no los atraviese.
func _walls(p: Vector2i) -> Array:
	var r := []
	for y in range(-1, 2): for x in range(-1, 2):
		var q := p + Vector2i(x, y); if q == p or not g.inside(q): continue
		var h: float = R.OBST[g.sym(q)][0] if R.OBST.has(g.sym(q)) else 0.0; if h > 0.0: r.append([world.at(q) + Vector3.UP * h / 2.0, Vector3(T * 0.6, h, T * 0.6)])
	return r
func _down(e: Dictionary) -> void:                    # cae uno de los nuestros
	var u: Dictionary = snap[e.id]; var r = rigs[e.id]; var c: Array = [] if fast() or Opts.v.cine == 0 else _shot_of(r.position, Vector3(sin(r.face_y), 0, cos(r.face_y)), 3.0)
	sfx.hit("sad", -7)
	if c.size():
		hud.bars(true); shoulder = c; cut = true; var tw := create_tween().set_ignore_time_scale(true); tw.tween_property(world.env, "adjustment_saturation", 0.25, 0.4)
		hud.title_card(tr("Caído. %d turnos para atenderlo") % u.bleed if e.t == "down" else "Murió en combate", u.name); await slowmo(0.4, 1.9)
		var t2 := create_tween(); t2.tween_property(world.env, "adjustment_saturation", 1.22, 0.8); hud.clear_card(); hud.bars(false); shoulder = []; pivot = r.position
	else: hud.floater(r.position + Vector3.UP * 1.5, "¡Caído!", Hud.RED); await wait(0.9)

func _event(e: Dictionary) -> void:
	match e.t:
		"step":
			var r = rigs[e.id]; var vis: bool = shown(snap[e.id])
			r.visible = vis
			var to: Vector3 = world.at(e.to)
			if not vis: r.position = to; return
			_face(e.id, e.to); r.mode = "run"; shoulder = []
			pivot = to; sfx.hit("step", -10)
			var tw := create_tween(); tw.tween_property(r, "position", to, r.position.distance_to(to) / 6.2)
			await tw.finished
		"turn":
			for id in rigs: if rigs[id].mode == "aim": rigs[id].mode = "idle"
			shoulder = []; _smoke_sync()
			hud.flash("Turno enemigo" if e.side == "gue" else "Tu turno", Hud.RED if e.side == "gue" else Hud.GOLD)
			sfx.hit("alert" if e.side == "gue" else "good", -10); await wait(0.9)
		"revealed":
			hud.flash("¡Nos descubrieron!", Hud.RED); sfx.hit("alert", -4); _mood(); await wait(0.6)
		"activate":
			var v: Array = e.ids.filter(func(i): return seen.has(i))
			for i in e.ids: rigs[i].face_y += 0.6
			if v.size():
				pivot = rigs[v[0]].position; shoulder = []; sfx.hit("alert", -4)
				for i in v: hud.floater(rigs[i].position + Vector3.UP * 2.4, "¡Contacto!", Hud.RED)
				var boss := v.filter(func(i): return snap[i].cls in ["comandante", "capataz", "contador"] and not said.has("boss%d" % i))
				if boss.size(): await _reveal(boss[0])
				else: await wait(0.9)
		"shot": await _shot(e)
		"hurt":
			await _hurt_event(e)
		"down": await _down(e); _once("down%d" % e.id, "enfermera", tr("%s cayó. Tengo %d turnos para llegar.") % [snap[e.id].nick, snap[e.id].bleed])
		"die":
			sfx.hit("fall", -4)
			if snap[e.id].side == "gue": burst(rigs[e.id].position + Vector3.UP * 0.1, 12, Color("9a8562"), 1.6, 0.5); await wait(0.55)
			else: await _down(e)
		"boom":
			var at: Vector3 = world.at(e.at, 0.3)
			if e.has("by"):
				_face(e.by, e.at); var r = rigs[e.by]; r.play("lanza", 0.0, 1.25); shoulder = []; pivot = at; await wait(0.42)
				await _lob(r.position + Vector3.UP * 1.7, at)
			shake = 0.75; sfx.hit("boom", 2); sfx.muffle(0.9); _light_at(at + Vector3.UP, 22); last_from = at
			burst(at, 34, Color("ff9a3c"), 8, 0.9, true); burst(at, 44, Color("5b5146"), 5.5, 1.15); burst(at, 26, Color("4a3a28"), 9, 0.16); await slowmo(0.15, 0.14)
			if e.has("broken"): world.smash(e.broken)
			world.sync_mines(); await wait(0.5)
		"smoke":
			_face(e.id, e.at); rigs[e.id].play("lanza", 0.0, 1.25); await wait(0.42); await _lob(rigs[e.id].position + Vector3.UP * 1.7, world.at(e.at, 0.3)); sfx.hit("reload"); _smoke_sync(); await wait(0.5)
		"status": hud.floater(rigs[e.id].position + Vector3.UP * 2.3, e.txt) if rigs[e.id].visible else null; sfx.hit("ui"); await wait(0.35)
		"reload": sfx.hit("reload"); rigs[e.id].reload(); hud.floater(rigs[e.id].position + Vector3.UP * 2.3, "Recarga") if rigs[e.id].visible else null; await wait(0.45)
		"suppress":
			_face(e.a, snap[e.b].pos); rigs[e.a].mode = "aim"; await wait(0.3); await _burst_fire(e.a, rigs[e.b].position + Vector3.UP * 1.2, 9, true)
			hud.floater(rigs[e.b].position + Vector3.UP * 2.3, "Suprimido", Hud.GOLD); await wait(0.4)
		"surrender": await _surrender(e)
		"sabotage":
			_face(e.id, e.at); rigs[e.id].play("usa", 0.2, 1.7); shoulder = []; pivot = world.at(e.at); sfx.hit("reload"); await wait(1.1); sfx.hit("boom", -4, 1.2); shake = 0.4; _light_at(world.at(e.at, 1.5), 16); burst(world.at(e.at, 1.0), 26, Color("ff9a3c"), 5, 0.8, true); burst(world.at(e.at, 1.0), 26, Color("3c3832"), 3, 1.0); world.burn(e.at)
			hud.floater(world.at(e.at, 1.9), "Inutilizada", Hud.GREEN); _once("sab", "tirador", "Eso se oyó hasta la carretera. Vienen por el oriente."); await wait(0.8)
		"heli": sfx.hit("good"); _once("fin", "asalto", "Era la última. Todos a la H."); await wait(0.4)
		"heal": sfx.hit("good"); _face(e.by, snap[e.id].pos); rigs[e.by].play("cura", 0.0, 1.7); hud.floater(rigs[e.id].position + Vector3.UP * 2.2, "Atendido", Hud.GREEN); await wait(1.3)
		"free":
			_face(e.by, snap[e.id].pos); sfx.hit("good")
			hud.say(snap[e.id].skin, snap[e.id].name, "Pensé que nadie iba a venir. ¿Por dónde salimos?" if e.id % 2 == 0 else "Gracias. Mis alumnos deben estar asustados.")
			await wait(0.8)
		"mine_found":
			world.sync_mines(); hud.floater(world.at(e.at, 1.0), "Mina", Hud.RED); sfx.hit("ui")
			_once("mine", "explosivos", "Mina detectada. La marqué; no pasen por ahí. Puedo desactivarla si me acerco.")
		"disarm": world.sync_mines(); _face(e.id, e.at); rigs[e.id].play("cura", 0.0, 1.7); sfx.hit("reload"); hud.floater(world.at(e.at, 1.0), "Desactivada", Hud.GREEN); await wait(1.3)
		"evac": sfx.hit("good"); hud.floater(world.at(snap[e.id].pos, 1.6), "Evacuado", Hud.GREEN); await wait(0.5)
		"reinf":
			_once("reinf", "tirador", "¡Más gente armada en el camino!"); hud.flash("Refuerzos enemigos", Hud.RED); sfx.hit("alert"); if e.ids.size(): shoulder = []; pivot = rigs[e.ids[0]].position if rigs.has(e.ids[0]) else pivot
			await wait(1.0)
		"end":
			hud.playing(false); sfx.music("final" if e.win else "duelo"); shoulder = []
			if e.win and world.heli.visible and g.m.tipo != "defensa": hud.bars(true); pivot = world.heli.position; _fly(world.heli.position, world.heli.position + Vector3(-19, 30, -90), 5.0); await wait(3.2); hud.bars(false)
			else: await wait(1.4)
			if not e.win: create_tween().tween_property(world.env, "adjustment_saturation", 0.15, 1.0)
			hud.end_screen(e.win, g)

func _reveal(i: int) -> void:                         # presentación de un personaje clave
	said["boss%d" % i] = true; var r = rigs[i]; var u: Dictionary = snap[i]; var c: Array = [] if fast() or Opts.v.cine == 0 else _shot_of(r.position, Vector3(sin(r.face_y), 0, cos(r.face_y)), 2.7)
	if c.size(): hud.bars(true); shoulder = c; cut = true; sfx.hit("sting", -3); hud.title_card(g.m.foe, u.name); r.glow = 0.8; await wait(2.3); hud.bars(false); hud.clear_card(); shoulder = []
	_say("asalto", {"comandante": "Ese es Tizón. Vivo nos sirve más: sabe dónde están los otros.", "capataz": "El Capataz en persona. Aguanta mucho: concentren el fuego.", "contador": "Ese es el contador. Nadie le dispare."}[u.cls])

func _surrender(e: Dictionary) -> void:
	if e.a >= 0 and not e.has("grave"): _face(e.a, snap[e.b].pos); hud.floater(rigs[e.a].position + Vector3.UP * 2.4, "¡Entréguese!", Hud.PAPER); sfx.hit("shout", -6); await wait(0.9)
	var r = rigs[e.b]; var c: Array = []
	if e.ok:
		if not fast() and Opts.v.cine > 0: c = _shot_of(r.position, (rigs[e.a].position - r.position).normalized() if e.a >= 0 else Vector3.BACK, 2.9)
		if c.size(): hud.bars(true); shoulder = c; cut = true
		r.mode = "kneel"; r.drop_gun(); sfx.hit("fall", -8); sfx.hit("good", -5)
	else: sfx.hit("no")
	hud.floater(r.position + Vector3.UP * (1.7 if e.ok else 2.3), ("Herido. No podrá hablar" if e.has("grave") else "Se entrega") if e.ok else "¡Nunca!", Hud.GREEN if e.ok else Hud.RED); await wait(1.7 if c.size() else 0.9)
	if c.size(): hud.bars(false); shoulder = []
	if e.ok: _once("cap", "asalto", "Baje el arma. Se le van a respetar los derechos. Enfermera, revíselo.")

func _shot(e: Dictionary) -> void:
	var a = rigs[e.a]; var b = rigs[e.b]
	_face(e.a, snap[e.b].pos); a.mode = "aim"
	if e.mode == "react": hud.floater(a.position + Vector3.UP * 2.4, "¡Fuego de reacción!", Hud.GOLD)
	if snap[e.a].side == "gue" or e.mode == "react":
		shoulder = []; pivot = a.position.lerp(b.position, 0.5)
		if snap[e.a].side == "mil": _shoulder(a.position, b.position)
	last_from = a.position
	var nx: Dictionary = g.events[0] if g.events.size() and g.events[0].t == "hurt" else {}; var lethal: bool = e.hit and nx.size() > 0 and nx.s[e.b].hp <= 0
	var gun: String = snap[e.a].gun; var show: bool = not fast() and a.visible and b.visible and (Opts.v.cine == 2 or Opts.v.cine == 1 and (lethal or e.crit)) and snap[e.a].side == "mil"
	var dir: Vector3 = b.position - a.position; dir.y = 0; dir = dir.normalized()
	await wait(0.5)
	var aim: Vector3 = b.position + Vector3.UP * 1.2
	if not e.hit: aim += dir.cross(Vector3.UP) * (0.9 if randf() < 0.5 else -0.9) + Vector3.UP * randf_range(-0.2, 0.7) + dir * 3
	var n: int = {"sniper": 1, "mg": 6}.get(gun, 3)
	if show:
		hud.bars(true); a.recoil = 0.0
		var ca := _shot_of(a.position, dir, 2.3)
		if ca.size(): shoulder = ca; cut = true; await wait(0.55)       # rostro del tirador
		if gun == "sniper" or e.crit and g.dist(snap[e.a].pos, snap[e.b].pos) > 4: await _bullet(e.a, aim)
		var cb := _shot_of(b.position, -dir, 3.2)
		if cb.size(): shoulder = cb; cut = true
		if gun != "sniper": await _burst_fire(e.a, aim, n, false)
	else: await _burst_fire(e.a, aim, n, not e.hit)
	if not e.hit: hud.floater(b.position + Vector3.UP * 2.3, "Falló"); sfx.hit("whiz" if randf() < 0.5 else "ric", -8)
	elif e.crit: hud.floater(b.position + Vector3.UP * 2.7, "¡Crítico!", Hud.GOLD); sfx.hit("crit", -4)
	if show:                                         # la caída, en cámara lenta y sin cortar
		snap = nx.s if nx else snap
		if nx: g.events.pop_front(); meta = nx.meta; await _hurt_event(nx)
		if lethal: rigs[e.b].mode = "dead" if snap[e.b].state != "captured" else "kneel"; await slowmo(0.35, 1.15)
		hud.bars(false); shoulder = []
	else: await wait(0.1 if e.hit else 0.5)

## La cámara persigue la bala.
func _bullet(id: int, aim: Vector3) -> void:
	var m: Vector3 = rigs[id].muzzle_pos(); var d := (aim - m).normalized(); var side := d.cross(Vector3.UP).normalized() * 0.35
	rigs[id].recoil = 1.0; sfx.hit("big", -2, 0.8); _light_at(m, 8); burst(m, 5, Color("ffd27a"), 2, 0.35, true)
	var n := MeshInstance3D.new(); n.mesh = _slug(); var mt := StandardMaterial3D.new(); mt.metallic = 0.6; mt.roughness = 0.3; mt.albedo_color = Color("966848"); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; n.material_override = mt; add_child(n); var wake := _streak({"col": Color(0.75, 0.8, 0.85), "power": 0.22, "width": 0.011}); var spin := 0.0
	var hid := []                                    # quien se cruce con la cámara se aparta de la toma
	for q in rigs.values(): if q != rigs[id] and q.visible and q.position.distance_to(aim) > 1.6 and Geometry3D.get_closest_point_to_segment(q.position + Vector3.UP, m - d, aim).distance_to(q.position + Vector3.UP) < 1.5: hid.append(q); q.visible = false
	cut = true; rigid = true; var t := 0.0; var du := 0.75
	while t < du:
		var k := t / du; var p := m.lerp(aim, k * k * 0.4 + k * 0.6); spin += get_process_delta_time() * 40.0; n.global_transform = Transform3D(Basis.looking_at(d).rotated(d, spin), p); _stretch(wake, p - d * minf(2.5, p.distance_to(m)), p - d * 0.04); shoulder = [p - d * 0.24 + side * 0.4 + Vector3.UP * 0.055, p + d * 0.6]; await get_tree().process_frame; t += get_process_delta_time()
	for q in hid: q.visible = true
	rigid = false; n.queue_free(); wake.queue_free(); burst(aim, 6, Color("ffd27a"), 3, 0.12, true)

func _burst_fire(id: int, aim: Vector3, n: int, spread: bool) -> void:
	var a = rigs[id]; var gun: String = snap[id].gun; var snd: String = {"sniper": "big", "mg": "mg", "ak": "ak"}.get(gun, "shot")
	for i in n:
		var m: Vector3 = a.muzzle_pos() if a.visible else a.position + Vector3.UP * 1.3; var d := (aim - m).normalized()
		a.recoil = 1.0; sfx.hit(snd, -4); _light_at(m, 7); burst(m + d * 0.1, 2, Color("ffcf7a"), 0.8, 0.42, true); burst(m, 2, Color("9a958a"), 0.7, 0.3); burst(m - d * 0.4, 1, Color("c99a3a"), 1.6, 0.035)
		shake = maxf(shake, 0.09)
		_tracer(m, aim + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.45 if spread else 0.13)); await wait(0.09)
	burst(aim, 6, Color("a08a66"), 2.6, 0.3)

## Trazadora: una raya fina que cruza en un instante, con el centro casi blanco y la cola apagándose, y un hilo de humo que se deshace.
const STREAK := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.62, 0.25, 1.0); uniform float power = 3.0; uniform float fade = 1.0; uniform float width = 0.02;
void vertex() { vec3 ax = normalize(MODEL_MATRIX[2].xyz); vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz; vec3 s = normalize(cross(ax, CAMERA_POSITION_WORLD - c)); float w = max(width, 0.0011 * distance(c, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + s * VERTEX.x * w, 1.0); }
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0); float l = pow(UV.y, 1.6) * smoothstep(1.0, 0.96, UV.y); ALBEDO = mix(col.rgb, vec3(1.0, 0.93, 0.8), e * e * UV.y) * power * e * l * fade; }"""
func _streak(p: Dictionary) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2, 1); n.mesh = q; n.material_override = Kit.plain("streak", STREAK); for k in p: n.material_override.set_shader_parameter(k, p[k])
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 4.0; add_child(n); return n
func _stretch(n: MeshInstance3D, a: Vector3, b: Vector3) -> void:          # de la cola a la punta
	var z := b - a; var l := z.length(); n.visible = l > 0.02; if not n.visible: return
	z /= l; var x := z.cross(Vector3.UP if absf(z.y) < 0.98 else Vector3.RIGHT).normalized(); n.global_transform = Transform3D(Basis(x, z.cross(x), z * l), (a + b) / 2.0)
func _tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b); if l < 0.3: return
	var d := (b - a) / l; var n := _streak({}); var long := minf(3.2, l * 0.6)
	var sm := _streak({"col": Color(0.55, 0.56, 0.55), "power": 0.16, "width": 0.014}); _stretch(sm, a, b); var t2 := create_tween(); t2.tween_method(func(k: float): sm.material_override.set_shader_parameter("fade", k), 1.0, 0.0, 0.45); t2.tween_callback(sm.queue_free)
	var go := func(x: float): _stretch(n, a + d * clampf(x - long, 0, l), a + d * minf(x, l))
	go.call(0.6); var tw := create_tween(); tw.tween_method(go, 0.6, l + long, (l + long) / 170.0); tw.tween_callback(n.queue_free)
## Bala de cobre torneada: culote, cuerpo y ojiva; punta hacia -Z.
func _slug() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [[0.0, 0.0], [0.0068, 0.0], [0.0078, 0.005], [0.0078, 0.026], [0.0072, 0.034], [0.0058, 0.043], [0.0036, 0.051], [0.0014, 0.0555], [0.0, 0.0562]]; var m := 28
	for i in pr.size() - 1:
		for j in m:
			var p := func(u: int, v: int) -> Vector3: var w := TAU * v / m; return Vector3(cos(w) * pr[u][0], sin(w) * pr[u][0], 0.028 - pr[u][1])
			st.set_smooth_group(0 if i > 1 else i + 1); for q in [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j), p.call(i + 1, j + 1), p.call(i, j + 1)]: st.add_vertex(q)
	st.generate_normals(); return st.commit()

func _lob(a: Vector3, b: Vector3) -> void:
	var n := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.2; n.mesh = sm
	var m := StandardMaterial3D.new(); m.albedo_color = Color("3c4527"); n.material_override = m; add_child(n)
	var tw := create_tween(); tw.tween_method(func(k: float): n.position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * 2.6, 0.0, 1.0, 0.7)
	await tw.finished
	n.queue_free()

func _light_at(p: Vector3, energy: float) -> void: flash_light.position = p; flash_light.light_energy = energy

func _fly(a: Vector3, b: Vector3, d: float, end_yaw := INF) -> void:
	var h: Node3D = world.heli
	h.position = a; h.visible = true
	h.rotation.y = atan2(b.x - a.x, b.z - a.z)
	if not sfx.chop.playing: sfx.chop.volume_db = -9; sfx.chop.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(h, "position:x", b.x, d * 0.8).set_trans(Tween.TRANS_SINE); tw.tween_property(h, "position:z", b.z, d * 0.8).set_trans(Tween.TRANS_SINE)
	if end_yaw != INF: tw.tween_property(h, "rotation:y", end_yaw, d * 0.8)
	tw.tween_property(h, "position:y", b.y, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ---------- partículas ----------
var fire := MultiMeshInstance3D.new()                # partículas aditivas: fogonazos y fuego
var pj := 0
func _make_puffs() -> void:
	for q in [[puffs, false], [fire, true]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var qm := QuadMesh.new(); qm.size = Vector2.ONE; mm.mesh = qm; mm.instance_count = 260
		var m := World.soft(q[1]); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; if q[1]: m.albedo_color = Color(2.2, 2.0, 1.8)
		q[0].multimesh = mm; q[0].material_override = m; q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q[0].custom_aabb = AABB(Vector3(-50, -10, -50), Vector3(150, 60, 150)); add_child(q[0])
		for i in 260: parts.append({"l": 0.0}); mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))

func burst(p: Vector3, n: int, c: Color, v: float, s: float, hot := false) -> void:
	for i in n:
		var d := Vector3(randfn(0, 1), absf(randfn(0, 1)), randfn(0, 1)).normalized(); var k := pj if hot else pi; var mm: MultiMesh = fire.multimesh if hot else puffs.multimesh
		parts[k + (260 if hot else 0)] = {"l": 1.0, "p": p, "v": d * v * randf_range(0.3, 1.0), "s": s * randf_range(0.6, 1.3), "r": randf_range(1.0, 2.0) * (2.4 if hot else 1.0), "g": s < 0.2}
		mm.set_instance_color(k, Color(c.lightened(randf() * 0.2), 0.8))
		if hot: pj = (pj + 1) % 260
		else: pi = (pi + 1) % 260

func _smoke_sync() -> void:
	for p in g.smokes:
		if smoke_nodes.has(p): continue
		var b := B.new(); b.rng.seed = p.x * 7 + p.y
		for i in 3: b.ball(Vector3.ONE * b.rng.randf_range(0.9, 1.5), Color("d9dcd6"), Vector3(b.rng.randf_range(-0.5, 0.5), b.rng.randf_range(0.4, 1.7), b.rng.randf_range(-0.5, 0.5)), Vector3.ZERO, 8, 0.1)
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.86, 0.88, 0.85, 0.34); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 1
		var n := b.node(m); n.position = world.at(p); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); smoke_nodes[p] = n
	for p in smoke_nodes.keys():
		if not g.smokes.has(p): smoke_nodes[p].queue_free(); smoke_nodes.erase(p)

# ---------- cámara ----------
func _process(dt: float) -> void:
	if hud == null or world == null or not world.heli.is_inside_tree() or hud.loading or puffs.multimesh == null: return
	if Opts.v.auto and not started and frames < 90:   # ajuste automático la primera vez
		frames += 1; if frames > 30: slow += dt
		if frames == 90 and slow / 60.0 > 0.045 and Opts.v.calidad > 0: Opts.save("calidad", 0); world.quality(0)
	ring.visible = started and sel >= 0 and not busy and shoulder.is_empty()
	if ring.visible and rigs.has(sel): ring.position = rigs[sel].position + Vector3.UP * 0.06; ring.scale = Vector3(1, 0.2, 1) * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.005))
	for q in [hot, tgt]: if q >= 0 and rigs.has(q): rigs[q].glow = 0.55
	for i in parts.size():
		var q: Dictionary = parts[i]
		if q.l <= 0: continue
		q.l -= dt * q.r; q.v = q.v * (1 - minf(1, dt * 2.5)) + Vector3.DOWN * dt * (7.0 if q.g else -0.4); q.p += q.v * dt
		(puffs if i < 260 else fire).multimesh.set_instance_transform(i % 260, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, q.s * minf(1, q.l * 1.6) * (1.0 if q.g else 1.7 - q.l * 0.7))), q.p))
	flash_light.light_energy = move_toward(flash_light.light_energy, 0, dt * 70)
	shake = move_toward(shake, 0, dt * 1.1)
	if not started:
		yaw_to = deg_to_rad(-62) + sin(Time.get_ticks_msec() * 0.00006) * 0.35; pivot = title_at(); dist_to = 21
	elif act == "" or tgt < 0:
		var mv := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		pivot += Basis(Vector3.UP, yaw) * Vector3(mv.x, 0, mv.y) * dt * dist * 0.8
		pivot = pivot.clamp(Vector3(0, 0, 0), Vector3(R.W * T, 4, R.H * T))
	yaw = lerp_angle(yaw, yaw_to, 1 - exp(-dt * 8)); dist = lerpf(dist, dist_to, 1 - exp(-dt * 8))
	var pitch := 0.3 if not started else lerpf(0.72, 1.0, clampf((dist - 9) / 20, 0, 1))
	var want := pivot + Basis(Vector3.UP, yaw) * Vector3(0, sin(pitch), cos(pitch)) * dist
	var look := pivot + Vector3.UP * 0.8
	if shoulder.size(): want = shoulder[0]; look = shoulder[1]
	var k := 1 - exp(-dt * 6.5)
	if cpos == Vector3.ZERO or cut or rigid and shoulder.size(): k = 1.0; cut = false
	cpos = cpos.lerp(want, k); clook = clook.lerp(look, k)
	cam.fov = lerpf(cam.fov, 38.0 if hud.bar_t.offset_bottom > 20 and shoulder.size() else 48.0, 1 - exp(-dt * 5)); cam.look_at_from_position(cpos + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake, clook)
	RenderingServer.global_shader_parameter_set("g_cam", cpos)
	var f1: Vector3 = rigs[sel].position + Vector3.UP if sel >= 0 and rigs.has(sel) else Vector3(0, -99, 0)
	var f2: Vector3 = clook
	RenderingServer.global_shader_parameter_set("g_near", 0.6 if shoulder.size() or not started else dist * 0.62)
	if tgt >= 0: f2 = rigs[tgt].position + Vector3.UP
	elif hover.x >= 0 and not busy: f2 = world.at(hover, 0.5)
	RenderingServer.global_shader_parameter_set("g_f1", f1 if started else Vector3(0, -99, 0)); RenderingServer.global_shader_parameter_set("g_f2", f2 if started else Vector3(0, -99, 0))
	RenderingServer.global_shader_parameter_set("g_piv", Vector4(clook.x, pivot.y, clook.z, dist * 0.72 if started and shoulder.is_empty() else 0.0))
	for h in world.roofs:                            # el tejado se oculta si estorba
		var on := true
		if started and hud.game.visible:
			for p in [f1, f2, pivot]: if h[1].has_point(Vector2(p.x, p.z)): on = false
			for i in 8: var w := f1.lerp(cpos, i / 14.0); if on and f1.y > -9 and w.y < 6.5 and h[1].has_point(Vector2(w.x, w.z)): on = false
			for u in snap: if on and u.side == "gue" and u.state == "ok" and seen.has(u.id) and h[1].has_point(Vector2(rigs[u.id].position.x, rigs[u.id].position.z)): on = false
		h[0].visible = on

func title_at() -> Vector3: var h: Array = g.m.houses[0]; return Vector3((h[0] + h[2] / 2.0 + (2 if h[0] > 12 else 5)) * T, 1.5, (h[1] + h[3] / 2.0) * T)
