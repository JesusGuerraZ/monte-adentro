extends Control
## Campaña en pantalla: diálogos, decisiones, campamento, resultados y final.
const Camp = preload("res://scripts/camp.gd")
const Story = preload("res://scripts/story.gd")
const R = preload("res://scripts/rules.gd")
const W = preload("res://scripts/widgets.gd")
const Opts = preload("res://scripts/opts.gd")
const NAMES := {"asalto": "Sgto. Rojas", "explosivos": "Slp. Cuero", "enfermera": "Cabo Mosquera", "tirador": "Cabo Ipia", "civil0": "Amparo Lucumí", "civil1": "Hermides Toro", "contador": "Contador"}
var hud
var body: Control
var tab := 0
signal next

func _init(h) -> void: hud = h; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = Node.PROCESS_MODE_ALWAYS

func clear() -> void: for c in get_children(): remove_child(c); c.queue_free()
func dim(a: float) -> void:
	var r := ColorRect.new(); r.color = Color(W.INK, a); r.set_anchors_preset(PRESET_FULL_RECT); add_child(r); r.modulate.a = 0; create_tween().tween_property(r, "modulate:a", 1.0, 0.35)
func label(t: String, size: int, c := W.PAPER, wrap := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); if size > 22: l.add_theme_font_override("font", hud.bold)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wrap
	return l
func box(c := Color(W.INK, 0.9), border := W.GOLD, pad := 18) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", hud.style(c, border, 4, pad)); return p
func who(k: String, id: String) -> String:
	if k == "civil1" and id in ["esperanza", "escuela"]: return "Prof. Anselmo Díaz"
	if k == "civil0" and id == "esperanza": return "Rosalba Quintero"
	# si el soldado murió, habla otro de su clase
	if Camp.d and Camp.single < 0 and k in ["asalto", "explosivos", "enfermera", "tirador"]:
		for u in Camp.d.roster: if u.cls == k: return u.name
	return NAMES.get(k, k)

func _face(k: String) -> Texture2D:                 # retrato de quien habla: el soldado real si está en la campaña
	if Camp.d and Camp.single < 0 and k in ["asalto", "explosivos", "enfermera", "tirador"]:
		for u in Camp.d.roster: if u.cls == k: return hud.portraits.get(Camp.face(u))
	return hud.portraits.get(k)

# ---------- avance por clic o tecla ----------
func _input(e: InputEvent) -> void:
	if not has_meta("wait") or hud.panel: return
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]):
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.keycode == KEY_ESCAPE: set_meta("skip", true)
		next.emit()
func _advance() -> void: set_meta("wait", true); await next; remove_meta("wait")

func cards(lines: Array) -> void:                   # textos grandes sobre la escena
	remove_meta("skip"); clear(); hud.bars(true); var l := label("", 34, W.PAPER, 900); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.set_anchors_preset(PRESET_CENTER); l.offset_left = -450; l.offset_right = 450; l.offset_top = 120; l.add_theme_constant_override("outline_size", 10); l.add_theme_color_override("font_outline_color", W.INK); add_child(l); _hint()
	for t in lines:
		l.text = t; l.modulate.a = 0; var tw := create_tween(); tw.tween_property(l, "modulate:a", 1.0, 0.8); tw.tween_interval(3.2); tw.tween_callback(func(): next.emit()); await _advance(); tw.kill()
		if has_meta("skip"): break
		var o := create_tween(); o.tween_property(l, "modulate:a", 0.0, 0.25); await o.finished
	clear(); hud.bars(false)
func _hint() -> void: var h := label("Clic para seguir   ·   Esc para saltar", 14, Color(W.PAPER, 0.6)); h.set_anchors_preset(PRESET_BOTTOM_RIGHT); h.offset_left = -280; h.offset_top = -44; add_child(h)

func talk(lines: Array, id: String) -> void:
	if lines.is_empty(): return
	remove_meta("skip"); clear(); hud.bars(true)
	var p := box(Color(W.INK, 0.93), W.GOLD, 0); p.set_anchors_preset(PRESET_CENTER_BOTTOM); p.offset_left = -470; p.offset_right = 470; p.offset_top = -286; p.offset_bottom = -106; add_child(p); _hint()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); p.add_child(h); var pic := TextureRect.new(); pic.custom_minimum_size = Vector2(210, 176); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; h.add_child(pic)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 8); h.add_child(v); var n := label("", 24, W.GOLD); v.add_child(n); var t := label("", 23, W.PAPER, 650); t.add_theme_font_override("font", hud.font); v.add_child(t)
	for q in lines:
		pic.texture = _face(q[0]); n.text = who(q[0], id); t.text = q[1]; t.visible_ratio = 0; h.modulate.a = 0.2; hud.main.sfx.hit("ui", -12, 0.7)
		var tw := create_tween(); tw.tween_property(h, "modulate:a", 1.0, 0.15); tw.parallel().tween_property(t, "visible_ratio", 1.0, q[1].length() * 0.018)
		await _advance()
		if tw.is_running() and not has_meta("skip"): tw.kill(); h.modulate.a = 1; t.visible_ratio = 1; await _advance()
		if has_meta("skip"): break
	clear(); hud.bars(false)

func decide() -> void:
	var c := Story.choice(Camp.d); clear(); hud.bars(true); dim(0.55); var v := VBoxContainer.new(); v.set_anchors_preset(PRESET_CENTER); v.offset_left = -400; v.offset_right = 400; v.offset_top = -230; v.offset_bottom = 230; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 16); add_child(v)
	v.add_child(label(c.who, 20, W.GOLD)); v.add_child(label(c.txt, 30, W.PAPER, 800)); var sp := Control.new(); sp.custom_minimum_size.y = 14; v.add_child(sp); var got := [-1]
	for i in c.opts.size():
		var b: Button = hud.btn(Button.new(), "%s\n%s" % [tr(c.opts[i].t), tr(c.opts[i].note)], 20); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 84; b.pressed.connect(func(): got[0] = i; next.emit()); v.add_child(b)
	while got[0] < 0: await next
	Camp.choose(got[0]); hud.main.sfx.hit("sting" if c.opts[got[0]].get("legit", 0) < -10 else "ok"); clear(); hud.bars(false)

# ---------- resultados ----------
func results(win: bool, g, notes: Array) -> void:
	clear(); dim(0.8); var v := VBoxContainer.new(); v.set_anchors_preset(PRESET_CENTER); v.offset_left = -380; v.offset_right = 380; v.offset_top = -350; v.offset_bottom = 350; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 9); add_child(v)
	v.add_child(label(g.m.name, 21, W.GOLD)); v.add_child(label("Misión cumplida" if win else "Misión fallida", 60, W.PAPER if win else W.RED))
	if not win: v.add_child(label(g.why, 22, W.PAPER, 700))
	var n := func(f: Callable) -> int: return g.units.filter(f).size()
	var civ: int = n.call(func(u): return u.side == "civ"); var safe: int = n.call(func(u): return u.side == "civ" and (u.state == "evac" or u.npc and u.state == "ok")); var lost: int = n.call(func(u): return u.side == "mil" and u.state == "dead"); var cap: int = n.call(func(u): return u.state == "captured")
	var rows := [["Se entregaron", str(cap), W.GREEN if cap else W.PAPER], ["Bajas propias", str(lost), W.RED if lost else W.GREEN], ["Turnos", str(g.turn), W.PAPER], ["Legitimidad", str(g.legit), W.GREEN if g.legit >= 50 else W.RED]]
	if civ: rows.push_front(["Civiles a salvo", tr("%d de %d") % [safe, civ], W.GREEN if safe == civ else W.GOLD])
	for i in rows.size():
		var h := HBoxContainer.new(); var a := label(rows[i][0], 22); a.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(a); h.add_child(label(rows[i][1], 26, rows[i][2])); v.add_child(h); _pop(h, 0.4 + i * 0.13)
	for i in notes.size(): var q: String = notes[i][0]; var l := label(tr(q) % notes[i].slice(1).map(func(x): return tr(str(x))), 18, W.RED if "murió" in q else (W.GREEN if "asciende" in q or "+" in q else W.GOLD)); v.add_child(l); _pop(l, 1.1 + i * 0.16)
	var sp := Control.new(); sp.custom_minimum_size.y = 10; v.add_child(sp); var m = hud.main
	if win: hud._menu(v, [["Continuar", func(): m.after_win()]])
	else: hud._menu(v, [["Reintentar misión", func(): m.go("deploy")], ["Volver al campamento" if Camp.single < 0 else "Menú principal", func(): m.go("hub" if Camp.single < 0 else "title")]])
func _pop(c: Control, d: float) -> void: c.modulate.a = 0; var tw := create_tween(); tw.tween_interval(d); tw.tween_property(c, "modulate:a", 1.0, 0.25)

func ending() -> void:
	clear(); hud.main.sfx.music("final"); await cards(Story.ending(Camp.d)); clear(); dim(0.85); var v := VBoxContainer.new(); v.set_anchors_preset(PRESET_CENTER); v.offset_left = -360; v.offset_right = 360; v.offset_top = -260; v.offset_bottom = 260; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); add_child(v)
	v.add_child(label("Fin del Acto I", 21, W.GOLD)); v.add_child(label(Story.ending_name(Camp.d), 60)); v.add_child(label(tr("Civiles a salvo: %d. Enemigos que se entregaron: %d. %s\n\nLa legitimidad terminó en %d. Otras decisiones llevan a otros finales.") % [Camp.d.saved, Camp.d.captured, tr("Toda la escuadra volvió.") if Camp.d.lost.is_empty() else tr("Soldados que no volvieron: %d.") % Camp.d.lost.size(), Camp.d.legit], 21, W.PAPER, 700))
	hud._menu(v, [["Leer el archivo histórico", func(): hub(3)], ["Menú principal", func(): hud.main.go("title")]])

# ---------- campamento ----------
func hub(t := 0) -> void:
	tab = t; clear(); dim(0.78); var d := Camp.d; hud.main.sfx.music("calma")
	var top := HBoxContainer.new(); top.set_anchors_preset(PRESET_TOP_WIDE); top.offset_left = 60; top.offset_right = -60; top.offset_top = 34; top.offset_bottom = 96; top.add_theme_constant_override("separation", 10); add_child(top)
	var names := ["Misión", "Escuadra", "Taller", "Archivo"]
	for i in 4:
		var b: Button = hud.btn(Button.new(), tr(names[i]) + ("  •" if i == 1 and d.roster.any(Camp.pending) else ""), 22); hud.btn_style(b, i == t); b.custom_minimum_size = Vector2(150, 52); b.pressed.connect(func(): hud.main.sfx.hit("ui"); hub(i)); top.add_child(b)
	var sp := Control.new(); sp.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(sp); top.add_child(_meter("Legitimidad", d.legit, "La confianza de la gente. Con 70 o más te avisan de las minas; con menos de 30, el enemigo te espera con más hombres.")); top.add_child(_meter("Suministros", d.sup, "Pagan las mejoras del taller. Se ganan al cumplir misiones y al capturar en vez de matar."))
	var x: Button = hud.btn(Button.new(), "Menú", 18); x.pressed.connect(func(): hud.main.go("title")); top.add_child(x)
	body = Control.new(); body.set_anchors_preset(PRESET_FULL_RECT); body.offset_left = 60; body.offset_right = -60; body.offset_top = 124; body.offset_bottom = -50; body.mouse_filter = MOUSE_FILTER_IGNORE; add_child(body)
	[_mission, _squad, _shop, _memory][t].call(); body.modulate.a = 0; create_tween().tween_property(body, "modulate:a", 1.0, 0.2)
func _meter(n: String, v: int, tip: String) -> Control:
	var h := HBoxContainer.new(); h.tooltip_text = tip; h.mouse_filter = MOUSE_FILTER_STOP; h.add_theme_constant_override("separation", 8); h.custom_minimum_size.x = 170; h.add_child(label(n, 18, Color(W.PAPER, 0.75))); h.add_child(label(str(v), 30, (W.GREEN if v >= 50 else W.RED) if n == "Legitimidad" else W.GOLD)); return h
func _at(c: Control, r: Rect2) -> Control: body.add_child(c); c.position = r.position; c.custom_minimum_size = r.size; c.size = r.size; return c

func _mission() -> void:
	var d := Camp.d; var m: Dictionary = R.Missions.LIST[d.mission]
	_at(MapView.new(hud.bold, d.mission, d.done), Rect2(0, 0, 780, 706))
	var p := box(); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v); _at(p, Rect2(810, 0, 670, 706))
	if d.done: v.add_child(label("El Acto I terminó", 40)); v.add_child(label("Gracias por jugar la beta. Puedes repetir cualquier misión desde el menú principal.", 21, W.PAPER, 620)); hud._menu(v, [["Ver el final otra vez", func(): ending()]]); return
	v.add_child(label("%s · %s" % [tr(m.place), tr(m.when)], 17, W.GOLD, 620)); v.add_child(label(m.name, 46)); v.add_child(label(m.goal, 22, W.PAPER, 620)); v.add_child(label(tr("Enemigo: %s.   Pone a prueba: %s.") % [tr(m.foe), tr(m.learn).to_lower()], 17, Color(W.PAPER, 0.7), 620))
	if d.legit >= 70: v.add_child(label("La comunidad marcó algunas minas en el terreno.", 17, W.GREEN))
	elif d.legit < 30: v.add_child(label("Nadie quiso hablar. El enemigo sabe que vienen.", 17, W.RED))
	v.add_child(label(tr("Quiénes van  ·  %d de 4") % d.picks.size(), 24)); var gr := GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); v.add_child(gr)
	for u in d.roster:
		var on: bool = d.picks.has(u.uid); var b := Pick.new(hud, u, on); b.pressed.connect(func():
			if u.hurt > 0: hud.main.sfx.hit("no"); return
			if on: d.picks.erase(u.uid)
			elif d.picks.size() < 4: d.picks.append(u.uid)
			else: hud.main.sfx.hit("no"); return
			Camp.save(); hud.main.sfx.hit("ui"); hub(0)); gr.add_child(b)
	var sp := Control.new(); sp.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(sp)
	var go: Button = hud.btn(Button.new(), "Iniciar misión" if d.picks.size() else "Elige al menos un soldado", 26, true); go.custom_minimum_size.y = 64; go.disabled = d.picks.is_empty(); go.pressed.connect(func(): hud.main.deploy()); v.add_child(go)

func _squad() -> void:
	var sc := ScrollContainer.new(); _at(sc, Rect2(0, 0, 1480, 706)); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 14); gr.add_theme_constant_override("v_separation", 14); sc.add_child(gr)
	var order: Array = Camp.d.roster.duplicate(); order.sort_custom(func(a, b): return Camp.pending(a) and not Camp.pending(b))
	for u in order:
		var pe := Camp.pending(u); var p := box(Color(W.INK, 0.9), W.GOLD if pe else Color(W.PAPER, 0.25), 14); p.custom_minimum_size = Vector2(726, 226); gr.add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); p.add_child(h)
		var pic := TextureRect.new(); pic.texture = hud.portraits.get(Camp.face(u)); pic.custom_minimum_size = Vector2(150, 160); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; h.add_child(pic)
		var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 5); h.add_child(v); v.add_child(label(tr("%s  «%s»") % [tr(u.name), u.nick], 25)); var t := Camp.tier(u)
		var nx := "" if t > 2 else "  ·  " + tr("siguiente ascenso: %d de %d de experiencia") % [u.xp, Camp.XP[t]]; v.add_child(label("%s, %s%s" % [tr(Camp.RANKS[t]), tr(hud.CLASS_NAMES[u.cls]).to_lower(), nx], 18, W.GOLD))
		if u.hurt: v.add_child(label("En la enfermería. Vuelve después de la próxima misión.", 18, W.RED))
		for k in u.perks: v.add_child(label("%s: %s" % [tr(R.PERKS[k][2]), tr(R.PERKS[k][3])], 18, W.GREEN, 520))
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); var ed: Button = hud.btn(Button.new(), "Personalizar", 17); ed.pressed.connect(func(): hud.main.sfx.hit("ui"); custom(u)); row.add_child(ed); row.add_child(label(tr("Accesorio: %s") % tr(R.KITS[u.kit][0]), 17, W.BLUE if u.kit else Color(W.PAPER, 0.65)))
		if pe:
			v.add_child(label("Elige una mejora:", 17)); var o := HBoxContainer.new(); o.add_theme_constant_override("separation", 8); v.add_child(o)
			for k in Camp.options(u): var b: Button = hud.btn(Button.new(), "%s\n%s" % [tr(R.PERKS[k][2]), tr(R.PERKS[k][3])], 17, true); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size = Vector2(240, 74); b.pressed.connect(func(): u.perks.append(k); Camp.save(); hud.main.sfx.hit("good"); hub(1)); o.add_child(b)
		elif u.perks.is_empty(): v.add_child(label("La experiencia se gana cumpliendo misiones y capturando enemigos. Matar no da nada.", 17, Color(W.PAPER, 0.65), 520))
		var fill := Control.new(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill); v.add_child(row)

# ---------- personalización ----------
var editor: Control
func custom(u: Dictionary) -> void:
	clear(); dim(0.86); editor = Editor.new(self, u); add_child(editor)

class Editor extends Control:
	## Soldado en grande a la izquierda; a la derecha, miniaturas y colores por pestaña. Todo cambio se ve al instante.
	const Look = preload("res://scripts/look.gd")
	const Rig = preload("res://scripts/rig.gd")
	const TABS := [["Rostro", ["face", "tone", "beard", "paint"]], ["Cabeza", ["hair", "hcol", "head", "specs"]], ["Equipo", ["camo", "vest", "gun", "kit"]]]
	const SW := {"tone": 0, "hcol": 0, "vest": 0, "gun": 0}      # rasgos que se eligen por color
	var ui; var u: Dictionary; var rig; var vp := SubViewport.new(); var cam := Camera3D.new(); var spin := 0.35; var near := 1.0; var near_to := 1.0; var drag := false; var before: Dictionary; var ow: Array
	var tab := 0; var tabs := []; var opts := {}; var panel := VBoxContainer.new(); var tv := SubViewport.new(); var tcam := Camera3D.new(); var job := 0
	func _init(p, who: Dictionary) -> void: ui = p; u = who; before = u.look.duplicate(); set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	func _ready() -> void:
		var hud = ui.hud; var svc := SubViewportContainer.new(); svc.stretch = true; svc.position = Vector2(0, 0); svc.size = Vector2(770, 900); add_child(svc); svc.add_child(vp); svc.gui_input.connect(_drag)
		_stage(vp, cam, true); _stage(tv, tcam, false); tv.size = Vector2i(208, 208); tv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(tv)
		var t: Label = ui.label("%s, %s" % [tr(Camp.RANKS[Camp.tier(u)]), tr(hud.CLASS_NAMES[u.cls]).to_lower()], 22, W.GOLD); t.position = Vector2(48, 34); add_child(t)
		var tip: Label = ui.label("Arrastra para girar  ·  rueda para acercar", 16, Color(W.PAPER, 0.7)); tip.position = Vector2(48, 850); add_child(tip)
		var v := VBoxContainer.new(); v.position = Vector2(800, 30); v.size = Vector2(752, 840); v.add_theme_constant_override("separation", 12); add_child(v)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); _edit(h, "Nombre", "name", 26, 440); _edit(h, "Apodo", "nick", 12, 300)
		var tb := HBoxContainer.new(); tb.add_theme_constant_override("separation", 8); v.add_child(tb)
		for i in TABS.size(): var x: Button = hud.btn(Button.new(), TABS[i][0], 22); x.custom_minimum_size = Vector2(245, 48); x.pressed.connect(func(): hud.main.sfx.hit("ui"); _tab(i)); tb.add_child(x); tabs.append(x)
		panel.custom_minimum_size.y = 602; panel.add_theme_constant_override("separation", 6); v.add_child(panel)
		ow = [""] + Camp.d.kits.filter(func(k): return not Camp.d.roster.any(func(o): return o.uid != u.uid and o.kit == k))
		var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 9); v.add_child(b)
		for q in [["Listo", func(): _close(0), true], ["Al azar", _random, false], ["Deshacer", func(): u.look = before.duplicate(); _build(); _tab(tab), false], ["Anterior", func(): _close(-1), false], ["Siguiente", func(): _close(1), false]]:
			var x: Button = hud.btn(Button.new(), q[0], 19, q[2]); x.custom_minimum_size = Vector2(143, 50); x.pressed.connect(q[1]); b.add_child(x)
		_build(); _tab(0)
	func _stage(v: SubViewport, c: Camera3D, big: bool) -> void:
		v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("1c231e") if big else Color("333d35"); env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.15
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("b9c6cf"); env.ambient_light_energy = 0.55; env.ssao_enabled = big; env.adjustment_enabled = true; env.adjustment_contrast = 1.12; c.environment = env; v.add_child(c)
		for q in [[Vector3(-0.55, 0.75, 0), 2.5, "ffe8cc"], [Vector3(-0.35, 2.75, 0), 2.2, "a9cdf0"], [Vector3(-0.2, -1.0, 0), 0.5, "cfe0d0"]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_energy = q[1]; l.light_color = Color(q[2]); l.shadow_enabled = q[1] > 1.0; l.light_specular = 0.6; v.add_child(l)
		if big:
			var bg := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(14, 9); bg.mesh = qm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color("56655a"), Color("161c18")]); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.42); gt.fill_to = Vector2(0.5, 0.95); m.albedo_texture = gt; bg.material_override = m; bg.position = Vector3(0, 1.4, -3.2); v.add_child(bg)
			var fl := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.75; cy.bottom_radius = 0.8; cy.height = 0.08; cy.radial_segments = 96; fl.mesh = cy; fl.position.y = -0.04; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("171c17"); fm.roughness = 0.5; fl.material_override = fm; v.add_child(fl)
	func _edit(h: Control, t: String, k: String, n: int, w: float) -> void:
		var v := VBoxContainer.new(); v.add_child(ui.label(t, 15, Color(W.PAPER, 0.65))); var e := LineEdit.new(); e.text = tr(u[k]); e.max_length = n; e.custom_minimum_size = Vector2(w, 42); e.add_theme_font_size_override("font_size", 21); e.add_theme_stylebox_override("normal", ui.hud.style(Color("262d21"), W.GOLD, 3, 8)); v.add_child(e); h.add_child(v)
		e.text_changed.connect(func(s: String): if s.strip_edges(): u[k] = s.strip_edges())
		e.text_submitted.connect(func(_s): e.release_focus())
	func _box(on: bool, c := Color("20271f")) -> StyleBoxFlat:
		var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(5); b.set_border_width_all(4 if on else 1); b.border_color = W.GOLD if on else Color(W.PAPER, 0.18); b.set_content_margin_all(3); return b
	func _paint() -> void:
		for k in opts:
			for i in opts[k].size():
				var on: bool = (ow[i] == u.kit) if k == "kit" else u.look[k] == i; var c: Color = _color(k, i) if SW.has(k) else Color("20271f")
				for q in ["normal", "hover", "pressed", "focus"]: opts[k][i].add_theme_stylebox_override(q, _box(on, c.lightened(0.08) if q == "hover" else c))
	func _color(k: String, i: int) -> Color:
		if k == "tone": return Color("d9a383").lerp(Color("4a2a1c"), Look.TONES[i])
		return Color(Look.HCOL[i]).lightened(0.06) if k == "hcol" else Color(Look.VEST[i] if k == "vest" else (Look.GUN[i] if Look.GUN[i] else "24262a"))
	func _tab(i: int) -> void:
		tab = i; near_to = 0.0 if i == 2 else 1.0; opts = {}; for c in panel.get_children(): c.queue_free()
		for j in tabs.size(): tabs[j].modulate = Color.WHITE if j == i else Color(1, 1, 1, 0.55)
		for k in TABS[i][1]:
			if k != "kit" and not Look.usable(u.look, k): continue
			var title: String = "Accesorio" if k == "kit" else Look.FIELDS.filter(func(f): return f[0] == k)[0][1]; var n: int = ow.size() if k == "kit" else Look.count(u.look, k); var big: bool = not SW.has(k) and k != "kit"; opts[k] = []
			var hd: Label = ui.label(title, 18, Color(W.PAPER, 0.8)); panel.add_child(hd); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); panel.add_child(row)
			for j in n:
				var b := Button.new(); b.custom_minimum_size = Vector2(100, 100) if big else Vector2(100, 46); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.tooltip_text = R.KITS[ow[j]][1] if k == "kit" else Look.shown_at(u.look, k, j)
				if k == "kit": b.text = R.KITS[ow[j]][0]; b.custom_minimum_size.x = 0; b.add_theme_font_size_override("font_size", 16)
				b.pressed.connect(func(): _pick(k, j)); row.add_child(b); opts[k].append(b)
			if k == "kit": panel.add_child(ui.label(R.KITS[u.kit][1] if u.kit else ("Elige uno de los que tienes." if ow.size() > 1 else "Compra accesorios en el Taller y repártelos aquí."), 16, W.BLUE, 720))
		_paint(); _thumbs()
	## Retrata cada opción con el aspecto actual, una por cuadro.
	func _thumbs() -> void:
		job += 1; var me := job; for c in tv.get_children(): if c is Rig: c.visible = false
		var list := []; for k in opts: if not SW.has(k) and k != "kit": for i in opts[k].size(): list.append([k, i, opts[k][i]])
		for q in list:
			var l: Dictionary = u.look.duplicate(); l[q[0]] = q[1]; if q[0] == "hair": l.head = Look.HEAD.size() - 1
			var r = Rig.new(u.cls, u.uid, "", l); r.base = 0.0; r.posed = true; r.face_y = 0.42; r.rotation.y = 0.42; tv.add_child(r); var body: bool = q[0] == "camo"
			tcam.fov = 24; tcam.look_at_from_position(Vector3(0, 1.35, 3.1) if body else Vector3(0, 1.72, 1.12), Vector3(0, 1.22, 0) if body else Vector3(0, 1.70, 0)); tv.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame; tv.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; await get_tree().process_frame
			if is_instance_valid(q[2]) and me == job: q[2].icon = ImageTexture.create_from_image(tv.get_texture().get_image())
			r.queue_free(); if me != job or not is_inside_tree(): return
			await get_tree().process_frame; if me != job or not is_inside_tree(): return
	func _pick(k: String, i: int) -> void:
		ui.hud.main.sfx.hit("ui")
		if k == "kit": u.kit = ow[i]; _tab(tab); return
		u.look[k] = i; near_to = 0.0 if k in ["camo", "vest", "gun"] else 1.0; _build(); _paint(); _thumbs()
	func _random() -> void:
		var r := RandomNumberGenerator.new(); r.randomize(); u.look = Look.roll(r, u.look.sex); ui.hud.main.sfx.hit("ui"); _build(); _tab(tab)
	func _build() -> void:
		if rig: rig.queue_free()
		rig = Rig.new(u.cls, u.uid, "", u.look); rig.base = 0.0; rig.face_y = spin; rig.rotation.y = spin; vp.add_child(rig)
	func _drag(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT: drag = e.pressed
			elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: near_to = clampf(near_to + (0.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.15), 0, 1)
		elif e is InputEventMouseMotion and drag: spin += e.relative.x * 0.01
	func _process(dt: float) -> void:
		near = lerpf(near, near_to, 1.0 - exp(-dt * 7.0)); rig.face_y = spin; cam.fov = 26
		cam.look_at_from_position(Vector3(0, 1.2, 4.6).lerp(Vector3(0, 1.68, 1.75), near), Vector3(0, 0.96, 0).lerp(Vector3(0, 1.58, 0), near))
	func _close(d: int) -> void:
		job += 1; Camp.save(); ui.hud.main.sfx.hit("ok"); set_process(false); await ui.hud.main._portraits()
		if d: var r: Array = Camp.d.roster; ui.custom(r[posmod(r.find(u) + d, r.size())])
		else: ui.hub(1)

func _shop() -> void:
	var sc := ScrollContainer.new(); var page := body; _at(sc, Rect2(0, 0, 1490, 706)); body = Control.new(); body.custom_minimum_size = Vector2(1480, 1010); sc.add_child(body); var i := 0
	_at(label("Para toda la escuadra", 24, W.GOLD), Rect2(0, 0, 700, 34)); _at(label("Accesorios: uno por soldado, y uno solo de cada clase", 24, W.GOLD), Rect2(0, 492, 1300, 34))
	var n := 0
	for k in R.KITS:
		if k == "": continue
		var q: Array = R.KITS[k]; var own: bool = Camp.d.kits.has(k); var p := box(Color(W.INK, 0.9), W.GREEN if own else W.BLUE); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v); _at(p, Rect2((n % 3) * 498, 540 + (n / 3) * 218, 482, 204)); n += 1
		v.add_child(label(q[0], 27)); v.add_child(label(q[1], 19, W.PAPER, 440)); var sp := Control.new(); sp.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(sp)
		var can: bool = not own and Camp.d.sup >= q[2]; var b: Button = hud.btn(Button.new(), (tr("Lo lleva %s") % Camp.d.roster.filter(func(o): return o.kit == k)[0].nick if Camp.d.roster.any(func(o): return o.kit == k) else "Listo: asígnalo en Personalizar") if own else (tr("Conseguir por %d suministros") % q[2] if can else tr("Faltan %d suministros") % (q[2] - Camp.d.sup)), 19, can); b.custom_minimum_size.y = 46; b.disabled = not can
		b.pressed.connect(func(): Camp.d.sup -= q[2]; Camp.d.kits.append(k); Camp.save(); hud.main.sfx.hit("good"); hub(2)); v.add_child(b)
	for k in Camp.UPG:
		var q: Array = Camp.UPG[k]; var own: bool = Camp.d.upg.has(k); var p := box(Color(W.INK, 0.9), W.GREEN if own else W.GOLD); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); _at(p, Rect2((i % 2) * 750, 46 + (i / 2) * 222, 730, 206)); i += 1
		v.add_child(label(q[0], 32)); v.add_child(label(q[1], 21, W.PAPER, 680)); var sp := Control.new(); sp.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(sp)
		var b: Button = hud.btn(Button.new(), "Instalado" if own else (tr("Conseguir por %d suministros") % q[2] if Camp.d.sup >= q[2] else tr("Faltan %d suministros") % (q[2] - Camp.d.sup)), 20, not own and Camp.d.sup >= q[2]); b.custom_minimum_size.y = 50; b.disabled = own or Camp.d.sup < q[2]
		b.pressed.connect(func(): Camp.d.sup -= q[2]; Camp.d.upg.append(k); Camp.save(); hud.main.sfx.hit("good"); hub(2)); v.add_child(b)
	body = page

func _memory() -> void:
	var sc := ScrollContainer.new(); _at(sc, Rect2(0, 0, 1480, 706)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); v.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(v); var n := Story.unlocked(Camp.d)
	for i in Story.MEMORIA.size():
		if i >= n: v.add_child(label(tr("%d páginas más se abren al avanzar en la campaña.") % (Story.MEMORIA.size() - n), 19, Color(W.PAPER, 0.6))); break
		var q: Array = Story.MEMORIA[i]; var p := box(Color("1d1a14", 0.95), Color("a98f5a"), 22); p.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(p); var w := VBoxContainer.new(); w.add_theme_constant_override("separation", 6); p.add_child(w); w.add_child(label(q[0], 28)); var t := label(q[1], 21, Color("e4dcc4"), 1100); w.add_child(t)
		if q[2]: w.add_child(label(tr("Fuente: %s") % q[2], 17, Color("a98f5a"), 1100))

class Pick extends Button:
	func _init(hud, u: Dictionary, on: bool) -> void:
		hud.btn(self, "", 15); hud.btn_style(self, false); custom_minimum_size = Vector2(202, 92); tooltip_text = "%s, %s" % [tr(u.name), tr(hud.CLASS_NAMES[u.cls]).to_lower()]
		draw.connect(func():
			var tx: Texture2D = hud.portraits.get(Camp.face(u)); var a := 0.4 if u.hurt else (1.0 if on else 0.6)
			if tx: draw_texture_rect_region(tx, Rect2(4, 4, 76, 84), Rect2(50, 20, 200, 221), Color(1, 1, 1, a))
			draw_string(hud.bold, Vector2(90, 32), u.nick, HORIZONTAL_ALIGNMENT_LEFT, 108, 20, Color(W.PAPER, a)); draw_string(hud.font, Vector2(90, 54), tr(hud.CLASS_NAMES[u.cls].get_slice(" ", 0)), HORIZONTAL_ALIGNMENT_LEFT, 108, 15, Color(W.PAPER, a * 0.8))
			draw_string(hud.font, Vector2(90, 76), tr("Herido" if u.hurt else ("Va" if on else "En la base")), HORIZONTAL_ALIGNMENT_LEFT, 108, 15, W.RED if u.hurt else (W.GREEN if on else Color(W.PAPER, 0.5)))
			if on: draw_rect(Rect2(0, 0, 202, 92), W.GOLD, false, 3))

class MapView extends Control:
	## Mapa de la provincia dibujado a mano: curvas de nivel, río, caminos y misiones.
	const P := [Vector2(210, 520), Vector2(330, 390), Vector2(470, 500), Vector2(630, 380), Vector2(500, 200), Vector2(300, 170)]
	var f: Font; var cur: int; var done: bool; var t := 0.0; var nz := FastNoiseLite.new(); var lines: Array = []
	func _init(font: Font, c: int, dn: bool) -> void:
		f = font; cur = c; done = dn; nz.seed = 12; nz.frequency = 0.0042; clip_contents = true
		for k in 9:                                  # curvas de nivel: cruces por celda
			var lv := -0.42 + k * 0.1; var st := 13
			for y in range(0, 706, st): for x in range(0, 780, st):
				var a := nz.get_noise_2d(x, y) - lv; var b := nz.get_noise_2d(x + st, y) - lv; var c2 := nz.get_noise_2d(x + st, y + st) - lv; var d := nz.get_noise_2d(x, y + st) - lv; var q := []
				if a * b < 0: q.append(Vector2(x + st * a / (a - b), y))
				if b * c2 < 0: q.append(Vector2(x + st, y + st * b / (b - c2)))
				if c2 * d < 0: q.append(Vector2(x + st * d / (d - c2), y + st))
				if d * a < 0: q.append(Vector2(x, y + st * a / (a - d)))
				if q.size() >= 2: lines.append(q[0]); lines.append(q[1])
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("d8c9a0")); draw_multiline(PackedVector2Array(lines), Color("9a7f4e", 0.45), 1.2)
		var riv := PackedVector2Array(); for i in 40: riv.append(Vector2(i * 20.5, 610 - i * 13 + sin(i * 0.55) * 34)); 
		draw_polyline(riv, Color("5f8fa0"), 9, true); draw_polyline(riv, Color("8fb7c0"), 4, true)
		for i in 5: draw_dashed_line(P[i], P[i + 1], Color("6b2f1e", 0.9 if i < cur else 0.35), 3, 9)
		draw_string(f, Vector2(28, 52), tr("Provincia de Alto Quimbayo"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("4a3a20")); draw_string(f, Vector2(28, 76), tr("Cordillera Central. Territorio ficticio."), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7a6338"))
		for i in 6:
			var ok := i < cur or done; var now := i == cur and not done; var c := Color("3f6b34") if ok else (Color("a8321e") if now else Color("8d7a52"))
			if now: draw_arc(P[i], 22 + fmod(t * 22, 26), 0, TAU, 40, Color(c, 1 - fmod(t * 22, 26) / 26), 3, true)
			draw_circle(P[i], 17, Color("efe4c4"), true, -1, true); draw_circle(P[i], 13, c, true, -1, true)
			if ok: draw_polyline(PackedVector2Array([P[i] + Vector2(-6, 0), P[i] + Vector2(-1, 5), P[i] + Vector2(7, -5)]), Color.WHITE, 3, true)
			var n: String = R.Missions.LIST[i].name if i <= cur or done else "Sin información"; draw_string(f, P[i] + Vector2(-100, 40), tr(n), HORIZONTAL_ALIGNMENT_CENTER, 200, 19 if now else 16, Color("33260f") if i <= cur or done else Color("7a6338"))
