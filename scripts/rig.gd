extends Node3D
## Personaje articulado: clips capturados para el cuerpo, IK para llevar las manos al arma y física para las caídas.
## Mira hacia +Z; su mano derecha queda en -X.
const Kit = preload("res://scripts/kit.gd")
const A := deg_to_rad(40.0)
const BONES := ["pelvis", "spine", "spine1", "chest", "neck", "head", "cll", "ual", "fal", "hal", "clr", "uar", "far", "har", "thl", "shl", "ftl", "tol", "thr", "shr", "ftr", "tor"]
const DAD := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
static var skin: Skin

var body := Node3D.new()
var skel := Skeleton3D.new()
var gun := MeshInstance3D.new()
var mat: ShaderMaterial
var muzzle := Vector3(0, 0.062, 0.6)
var mode := "idle"
var low := 0.0          # 0 de pie, 1 agachado
var phase := 0.0
var t := randf() * 10.0
var cur := {}
var flinch := 0.0
var recoil := 0.0
var glow := 0.0
var base := 0.0
var rim := -1.0
var has_gun := true
var push := Vector3.ZERO # empuje del impacto
var weak := 0.0         # postura de herido
var face_y := 0.0

## Reposo: todos los huesos sin giro, así cada giro de los clips es la diferencia con esta pose.
static func rest(i: int) -> Transform3D:
	var o := Vector3(0, [0.93, 0.99, 1.10, 1.24, 1.475, 1.56][i], 0) if i < 6 else Vector3.ZERO
	if i >= 6: var l: bool = i < 10 or i in [14, 15, 16, 17]; var sd := 1.0 if l else -1.0; var k := (i - 6) % 4 if i < 14 else (i - 14) % 4; var u := Vector3(sd * sin(A), -cos(A), 0); o = [Vector3(sd * 0.035, 1.46, 0), Vector3(sd * 0.195, 1.5, 0), Vector3(sd * 0.195, 1.5, 0) + u * 0.29, Vector3(sd * 0.195, 1.5, 0) + u * 0.53][k] if i < 14 else [Vector3(sd * 0.1, 0.9, 0), Vector3(sd * 0.1, 0.49, 0), Vector3(sd * 0.1, 0.08, 0), Vector3(sd * 0.1, 0.03, 0.12)][k]
	return Transform3D(Basis(), o)

const Look = preload("res://scripts/look.gd")
var parts := []          # materiales que comparten el brillo de contorno
func _init(cls := "asalto", id := 0, kind_skin := "", l := {}) -> void:
	var sk := kind_skin if kind_skin and not kind_skin.begins_with("u") else (cls if cls != "civil" else "civil%d" % (id % 2)); if sk == "francotirador": sk = "explorador"
	if skin == null:
		skin = Skin.new()
		for i in BONES.size(): skin.add_bind(i, rest(i).affine_inverse())
	add_child(body); body.add_child(skel)
	for i in BONES.size(): skel.add_bone(BONES[i]); skel.set_bone_rest(i, rest(i))
	fem = l.get("sex", "m") == "f"
	var foe := cls in ["combatiente", "explorador", "ametralladorista", "comandante", "patrullero", "sicario", "francotirador", "capataz", "contador"]
	mat = Kit.surf({"rim_col": Color("ff5a30") if foe else (Color("8fd0ff") if cls == "civil" else Color("c8ff9a"))}); base = 0.12
	parts = [mat]; dress(cls, sk, Look.fix(l) if l else Look.of(sk, id))
	var kind: String = {"asalto": "rifle", "enfermera": "rifle", "explosivos": "mg", "ametralladorista": "mg", "tirador": "sniper", "francotirador": "mosin", "civil": "", "contador": ""}.get(cls, "ak")
	has_gun = kind != ""
	if has_gun: gun.mesh = Kit.mesh("gun_" + kind); gun.material_override = mat if kind != "mosin" else Kit.man(3, {"tex": "mosin.jpg", "rim": 0.0}); muzzle.z = {"rifle": 0.52, "ak": 0.58, "mg": 0.76, "sniper": 0.85, "mosin": 0.92}[kind]; butt.z = {"rifle": -0.35, "sniper": -0.35}.get(kind, -0.31)
	if has_gun and l.get("gun", 0): var gm := Kit.surf({"paint": Color(Look.GUN[l.gun])}); gun.material_override = gm; parts.append(gm)
	body.add_child(gun)

## Arma el cuerpo por piezas: ropa, piel, cara, pelo y equipo.
func dress(cls: String, sk: String, l: Dictionary) -> void:
	var mil: bool = cls in ["asalto", "explosivos", "enfermera", "tirador"]; var civ := sk.begins_with("civil") or sk == "contador"; var g: String = l.sex
	var suit: String = {"civil1": "franela", "sicario": "franela"}.get(sk, "camisa" if civ else "campana"); var tela: String = "tela_f_franela" if suit == "franela" and g == "f" else ("tela_m_franela" if suit == "franela" else "tela_m_camisa")
	var pal := {}; var cols: Array = Look.CAMO.values()[l.camo] if mil else []
	for i in cols.size(): var c := Color(cols[i]).srgb_to_linear(); pal["p%d" % (i + 1)] = Vector3(c.r, c.g, c.b)
	for k in pal: mat.set_shader_parameter(k, pal[k])
	mat.set_shader_parameter("vest", Color(Look.VEST[l.vest]))
	var top: Array = {"civil0": ["d9cdb4", "39465f"], "civil1": ["7e96a3", "51432f"], "contador": ["d8d6cf", "2b2d33"], "patrullero": ["2d3236", "2a2d26"], "sicario": ["6b2430", "26324a"], "capataz": ["4a4436", "2f2a22"]}.get(sk, ["6a5d3a", "5c5033"])
	var scan: String = "" if civ and sk != "civil1" else ("civil_m" if sk == "civil1" else ("militar_" + g if mil or g == "m" else "campo_f"))      # cuerpo escaneado, si lo hay
	if scan:
		var tn: float = Look.TONES[l.tone]; var sc := Color("d9a383").lerp(Color("4a2a1c"), tn).srgb_to_linear()
		_part("cuerpo/" + scan, Kit.man(4, pal.merged({"tex": "cuerpo/%s.jpg" % scan, "nrm": "cuerpo/%s_n.jpg" % scan, "orm": "cuerpo/%s_r.jpg" % scan, "dye": (3.0 if g == "f" else (0.0 if l.camo == 0 else 2.0)) if mil else (0.0 if sk == "civil1" else 1.0), "c1": Color("e4efd2") if mil else Color(top[0]) if sk != "civil1" else Color.WHITE,
			"vestc": Color(Look.VEST[l.vest]) if mil else (Color("3a3222") if scan == "militar_m" else Color.BLACK), "skinc": Vector3(sc.r, sc.g, sc.b), "band": Color("e8e4d8", 0.8) if cls == "enfermera" else (Color("d8601c") if foe_band(sk) else Color(0, 0, 0, 0))})))
	else: _part("gente/ropa_%s_%s" % [g, suit], Kit.man(1, pal.merged({"tex": tela + ".jpg", "nrm": tela + "_n.jpg", "c1": Color(top[0]), "c2": Color(top[1]), "camo": 1.0 if mil else 0.0})))
	var pi := Kit.man(0, pal.merged({"tex": "piel_%s_clara.jpg" % g, "tex2": "piel_%s_oscura.jpg" % g, "tone": Look.TONES[l.tone], "face": float(l.paint), "stub": 1.0 if l.beard == 1 and g == "m" else 0.0, "must": 1.0 if l.beard == 2 and g == "m" else 0.0, "c1": Color(Look.HCOL[l.hcol])}))
	_part("gente/cara_%s%d" % [g, l.face], pi); if not scan: _part("gente/piel_%s_%s" % [g, suit], pi if not mil else Kit.man(1, {"tex": tela + ".jpg", "nrm": tela + "_n.jpg", "c1": Color("34352a"), "c2": Color("34352a")}))
	_part("gente/ojos_%s%d" % [g, l.face], Kit.man(3, {"tex": "ojo.png"}))
	var hc := Color(Look.HCOL[l.hcol]); var brow: String = {"m": ["eyebrow001", "eyebrow006", "eyebrow008", "eyebrow002", "eyebrow006", "eyebrow001"], "f": ["eyebrow003", "eyebrow004", "eyebrow010", "eyebrow003", "eyebrow004", "eyebrow010"]}[g][l.face]
	_part("gente/cejas_%s%d" % [g, l.face], Kit.man(2, {"tex": brow + ".png", "c1": hc}))
	var hat: String = Look.HEAD[l.head]; var h: String = Look.HAIR[g][l.hair]
	if h: _part("gente/pelo_%s_%s" % [g, h], Kit.man(2, {"tex": "pelo_%s.png" % h, "c1": hc, "top": 1.755 if hat or not mil and sk != "contador" else 9.0}))
	if l.beard > 2 and g == "m": var bn: String = Look.BEARD[l.beard]; _part("gente/vello_%s%d" % [bn, l.face], Kit.man(2, {"tex": "pelo_%s.png" % bn, "c1": hc}))
	if hat or not mil: _hat(sk, hat, l)
	if l.specs: _part("hat_gafas%d" % l.specs, mat)
	if civ and not scan: _part("gente/zapatos_" + g, Kit.man(3, {"tex": "zapatos.jpg", "face": 1.0}))
static func foe_band(sk: String) -> bool: return sk in ["combatiente", "explorador", "ametralladorista", "comandante"]
func _hat(sk: String, hat: String, l: Dictionary) -> void:
	var col := {"comandante": "2a3020", "patrullero": "2d3236", "sicario": "1b1b1d", "combatiente": "6a5d3a", "ametralladorista": "5a4d30", "explorador": "6a5d3a"}; var n: String = {"casco": "casco", "gorra": "gorra", "pava": "pava", "boina": "boina2"}.get(hat, "")
	n = {"civil0": "sombrero", "civil1": "sombrero", "capataz": "sombrero2", "comandante": "boina2", "explorador": "pava2", "contador": ""}.get(sk, "gorra2" if col.has(sk) else n)
	if n == "": return
	if n in ["casco", "pava", "pava2"]:
		var f := "casco" if n == "casco" else "pava"; var src := "militar_m" if f == "casco" else "campo_f"; var pal := {}
		for k in ["p1", "p2", "p3", "p4"]: var v = mat.get_shader_parameter(k); if v != null: pal[k] = v
		_part("cuerpo/" + f, Kit.man(4, pal.merged({"tex": "cuerpo/%s.jpg" % src, "nrm": "cuerpo/%s_n.jpg" % src, "orm": "cuerpo/%s_r.jpg" % src, "skinc": Vector3(0.01, 0.01, 0.008), "clip_y": 1.712 if f == "casco" else 0.0, "dye": 1.0 if f == "pava" else (0.0 if l.camo == 0 else 2.0), "c1": Color("e4efd2") if f == "casco" else Color("4a4f36" if n == "pava" else "6a5d3a")}))); return
	if n.begins_with("gorra"):
		_part("gente/gorra_" + l.sex, Kit.man(1, {"tex": "tela_m_camisa.jpg", "nrm": "tela_m_camisa_n.jpg", "c1": Color(col.get(sk, "4a5533")), "c2": Color(col.get(sk, "4a5533"))}))
		if sk == "ametralladorista": _part("hat_trapo", Kit.surf({"vest": Color("b9551f")}))
		return
	var m := Kit.surf({"vest": Color(col.get(sk, "5a1f22" if n == "boina2" else Look.VEST[l.vest]))}); for k in ["p1", "p2", "p3", "p4"]: var v = mat.get_shader_parameter(k); if v != null: m.set_shader_parameter(k, v)
	_part("hat_" + n, m)
	if sk == "ametralladorista": _part("hat_trapo", Kit.surf({"vest": Color("b9551f")}))
func _part(mesh: String, m: ShaderMaterial) -> void:
	var q := MeshInstance3D.new(); q.mesh = Kit.mesh(mesh); q.skin = skin; q.material_override = m; q.custom_aabb = AABB(Vector3(-2.2, -0.5, -2.2), Vector3(4.4, 3, 4.4)); skel.add_child(q)
	if m != mat and not parts.has(m): m.set_shader_parameter("rim_col", mat.get_shader_parameter("rim_col")); parts.append(m)

func _ready() -> void: for q in skel.get_children(): q.skeleton = NodePath("..")      # sin esto la malla queda en pose de reposo

## Impacto: se sacude o cae según de dónde vino el tiro. `walls`: cajas [centro, tamaño] contra las que puede dar el cuerpo.
var walls := []
var hit_t := 9.0; var hit_yaw := 0.0
func struck(dir: Vector3, force: float, lethal: bool) -> void:
	flinch = 0.35; push = dir * force * 0.35; hit_t = 0.0; hit_yaw = atan2(-dir.x, -dir.z) - rotation.y
	if lethal: blow = dir * (0.9 + force * 1.5); mode = "dead"
var posed := false          # quieto y de frente, para retratos
var grip := Transform3D(); var blow := Vector3.ZERO; var doll; var doll_end := []; var dropped: Node3D
func drop_gun() -> void:
	if not has_gun or dropped: return
	gun.visible = false; var q := MeshInstance3D.new(); q.mesh = gun.mesh; q.material_override = gun.material_override; add_child(q); dropped = q
	if doll: q.top_level = true; doll.drop(gun.global_transform, blow * 0.6); return
	q.transform = body.transform * gun.transform
	var tw := create_tween().set_parallel(); tw.tween_property(q, "position", Vector3(-0.72, 0.05, 0.62), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_property(q, "rotation", Vector3(0, 1.1, PI / 2), 0.45)

func muzzle_pos() -> Vector3: return gun.global_transform * muzzle

# ---------- clips capturados (tools/anim.gd) ----------
static var clips := {}; static var frames: PackedFloat32Array; static var off := []
static func _load() -> void:
	var f := FileAccess.open("res://assets/anim.dat", FileAccess.READ); clips = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8()); frames = f.get_buffer(f.get_length() - f.get_position()).to_float32_array()
	for i in 22: off.append(rest(i).origin - (rest(DAD[i]).origin if i else Vector3.ZERO))
## Pose del clip en el segundo `s`: [pelvis, 22 giros globales].
static func clip(n: String, s: float, loop := false) -> Array:
	var c: Array = clips[n]; var len_ := int(c[1]) - 1; var x := s * 30.0; x = fposmod(x, len_) if loop else clampf(x, 0, len_); var i := int(x); var k := x - i; var a := (int(c[0]) + i) * 91; var b := (int(c[0]) + mini(i + 1, len_)) * 91; var q := []
	for j in 22:
		var u := a + 3 + j * 4; var v := b + 3 + j * 4; q.append(Quaternion(frames[u], frames[u + 1], frames[u + 2], frames[u + 3]).normalized().slerp(Quaternion(frames[v], frames[v + 1], frames[v + 2], frames[v + 3]).normalized(), k))
	return [Vector3(frames[a], frames[a + 1], frames[a + 2]).lerp(Vector3(frames[b], frames[b + 1], frames[b + 2]), k), q]
static func blend(a: Array, b: Array, k: float) -> Array:
	if k <= 0.0: return a
	var q := []; for i in 22: q.append(a[1][i].slerp(b[1][i], k))
	return [a[0].lerp(b[0], k), q]
## Cadena de articulaciones con las medidas del personaje.
static func fk(c: Array) -> Array:
	var r := [Transform3D(Basis(c[1][0]), c[0])]; for i in range(1, 22): r.append(Transform3D(Basis(c[1][i]), r[DAD[i]] * off[i]))
	return r
## Gira el tronco (y con él cabeza y brazos) repartiendo el giro por la columna.
static func bend(c: Array, q: Quaternion, head := 1.0) -> void:
	for i in range(1, 14): c[1][i] = Quaternion.IDENTITY.slerp(q, [0, 0.35, 0.7, 1.0, (1.0 + head) / 2, head][i] if i < 6 else 1.0) * c[1][i]

var pose := []; var last := []; var from := []; var mix := 0.0; var mix_t := 0.25; var key := ""; var since := 0.0; var act := ""; var act_t := 0.0; var act_end := 0.0; var speed := 0.0; var was_at := Vector3.INF; var load_t := 9.0; var spin := 0.0; var fem := false
## Acción de cuerpo entero entre dos instantes de un clip (curar, lanzar, levantarse); el arma va a la espalda.
func play(n: String, a: float, b: float) -> void: act = n; act_t = a; act_end = b
func reload() -> void: load_t = 0.0

func _process(dt: float) -> void:
	if clips.is_empty(): _load()
	t += dt; since += dt; hit_t += dt; load_t += dt
	if mode != "dead": var y0 := rotation.y; rotation.y = lerp_angle(y0, face_y, 1.0 - exp(-dt * (10.0 if mode == "run" else 7.0))); spin = lerpf(spin, angle_difference(y0, rotation.y) / maxf(dt, 0.001), 1.0 - exp(-dt * 10.0))
	if push.length() > 0.02: position += push * dt; push *= exp(-dt * 6.0)
	flinch = move_toward(flinch, 0, dt * 3.0); recoil = move_toward(recoil, 0, dt * 9.0); glow = move_toward(glow, 0, dt * 2.5)
	if base + glow != rim: rim = base + glow; for m in parts: m.set_shader_parameter("rim", rim)
	if was_at != Vector3.INF and dt > 0: speed = lerpf(speed, position.distance_to(was_at) / dt, 1.0 - exp(-dt * 12.0))
	was_at = position
	if act: act_t += dt; if act_t >= act_end or mode in ["run", "dead", "kneel", "tied"]: act = ""
	var armed: bool = has_gun and dropped == null and not mode in ["dead", "kneel", "tied"]; var k := act if act else mode + ("" if mode in ["run", "dead", "kneel", "tied"] else str(low > 0.6))
	if k != key:
		if key.begins_with("dead") and not k.begins_with("dead"): doll_end = []; if doll: doll.queue_free(); doll = null
		if key == "dead" and mode in ["idle", "aim"] and not act: play("levanta", 0.0, 1.5); k = act; if dropped: dropped.queue_free(); dropped = null
		if not pose.is_empty(): from = pose; from_g = gun.transform; mix = 1.0; mix_t = 0.1 if mode == "dead" else (0.2 if mode == "run" or key == "run" else 0.32)
		key = k; since = 0.0
	mix = move_toward(mix, 0.0, dt / mix_t); var to: Array; var gl := gun.transform
	if mode == "dead": to = _dying(dt)
	else: to = _living(armed, dt); gl = to[1]; to = to[0]
	if mix > 0.0 and not from.is_empty() and not doll:
		var e := smoothstep(0.0, 1.0, mix); for i in 22: to[i] = Transform3D(Basis(to[i].basis.get_rotation_quaternion().slerp(from[i].basis.get_rotation_quaternion(), e)), to[0].origin.lerp(from[0].origin, e)) if i == 0 else Transform3D(Basis(to[i].basis.get_rotation_quaternion().slerp(from[i].basis.get_rotation_quaternion(), e)), to[DAD[i]] * off[i])
		if armed and gun.visible: gl = gl.interpolate_with(from_g, e); if not act and hold: _hands(to, gl)      # las manos no sueltan el arma al cambiar de postura
	last = pose; pose = to
	for i in 22: skel.set_bone_pose(i, pose[i])
	if armed: gun.visible = true; gun.transform = gl; grip = pose[13].affine_inverse() * gl
	elif mode == "dead" and dropped == null and blow != Vector3.ZERO: gun.visible = has_gun; gun.transform = pose[13] * grip      # aún lo lleva en la mano
	elif dropped == null: gun.visible = false
	if doll and dropped and doll.gun: dropped.global_transform = doll.gun_at()

## Muerte: el clip dobla las piernas un instante y luego manda la física.
func _dying(dt: float) -> Array:
	if doll:
		var r: Array = doll.pose()
		if doll.done(): doll_end = r; doll.queue_free(); doll = null
		return r
	if doll_end.size(): return doll_end
	if blow == Vector3.ZERO: return fk(clip("muere", 9.0))                       # ya estaba caído al empezar
	var c := fk(clip("muere", since * 1.35 + 0.1))
	if since > 0.22 and last.size():
		var D := load("res://scripts/ragdoll.gd"); doll = D.new(self, walls); add_child(doll); doll.start(pose, last, maxf(dt, 0.004), blow); drop_gun(); blow = Vector3.ZERO; return pose
	return c

var from_g := Transform3D(); var hold := false; var lh := 0.0
var butt := Vector3(0, -0.02, -0.31)          # punto de la culata que apoya en el hombro
func _living(armed: bool, dt: float) -> Array:
	cur.low = lerpf(cur.get("low", low), low, 1.0 - exp(-dt * 9.0)); var lo: float = cur.low; var c: Array; var arms := not armed; var kneel := false
	match act if act else mode:
		"run":
			# `phase` va de 0 a 1 por ciclo; los clips empiezan con el mismo pie y se mezclan según la velocidad
			var n: String = "cojea" if weak > 0.5 else ("trote_f" if fem else "trote"); var k := clampf((speed - clips[n][2]) / (clips.carrera[2] - clips[n][2]), 0.0, 0.7) * (0.3 if weak > 0.5 else 1.0); var d0: float = (clips[n][1] - 1) / 30.0; var d1: float = (clips.carrera[1] - 1) / 30.0
			phase = fmod(phase + dt * maxf(speed, 1.5) / lerpf(clips[n][2] * d0, clips.carrera[2] * d1, k), 1.0); c = blend(clip(n, phase * d0, true), clip("carrera", phase * d1, true), k)
		"aim": c = blend(clip("apunta", t, true), clip("agachado", t, true), lo * 0.75)
		"kneel", "tied": c = clip("quieto", t, true); c = [Vector3(0, 0.50, 0), c[1]]; kneel = true
		"idle", "throw":
			c = clip("quieto_f" if fem else "quieto", t, true); var w := clampf((absf(spin) - 0.6) / 2.5, 0.0, 1.0) * (1.0 - lo)
			if w > 0.0: phase = fmod(phase + dt / 1.07, 1.0); var g := blend(c, clip("camina", phase * 1.07, true), w * 0.8); c = [g[0], c[1].slice(0, 14) + g[1].slice(14)]        # da pasos al girar en el sitio
			c = blend(c, clip("agachado", t, true), lo)
		_: c = clip(act, act_t); arms = true
	c[1] = c[1].duplicate(); var br := sin(t * 1.9) * (0.01 + weak * 0.02); var aim: bool = mode == "aim" and not act
	if kneel:
		for i in [14, 18]: c[1][i] = Quaternion(Vector3.RIGHT, 0.12); c[1][i + 1] = Quaternion(Vector3.RIGHT, 1.62); c[1][i + 2] = Quaternion(Vector3.RIGHT, 1.45); c[1][i + 3] = Quaternion(Vector3.RIGHT, 0.5)
		var ln := 0.03 if mode == "kneel" else 0.22; for i in 6: c[1][i] = Quaternion(Vector3.RIGHT, br + ln * [0, 0.5, 0.9, 1.2, 1.6, 2.0][i])
		c[1][4] = Quaternion(Vector3.RIGHT, 0.12) * c[1][4]; c[1][5] = Quaternion(Vector3.RIGHT, 0.2) * c[1][5]
	elif aim:                                                                   # perfilado: hombro izquierdo adelante, culata al hombro y mejilla en la culata
		for i in 6: c[1][i] = c[1][i].slerp(Quaternion.from_euler([Vector3(0.02, -0.3, 0), Vector3(0.1, -0.42, 0), Vector3(0.15, -0.52, 0), Vector3(0.2 + br - recoil * 0.05, -0.62, 0), Vector3(0.62, -0.3, -0.22), Vector3(0.22 + br, -0.04, -0.24)][i] + Vector3(weak * 0.1, 0, 0)), 0.9 if i else 0.5)
	elif not act and armed:
		if mode == "run": bend(c, Quaternion.from_euler(Vector3(0.08 + weak * 0.15, 0, clampf(spin * 0.03, -0.12, 0.12))), 0.3)
		else:
			if lo > 0.0: for i in range(1, 6): c[1][i] = c[1][i].slerp(Quaternion(Vector3.RIGHT, [0, 0.25, 0.3, 0.32, 0.2, 0.02][i]), 0.85 * lo)      # agachado, pero mirando al frente
			bend(c, Quaternion.from_euler(Vector3(0.05 + weak * 0.2 + br, -0.12, 0)), 0.4); c[1][5] = Quaternion(Vector3.UP, sin(t * 0.6) * 0.3 + sin(t * 0.23) * 0.2) * c[1][5]
	if hit_t < 0.42:                                                                # sacudida orientada según el disparo
		var y := Quaternion(Vector3.UP, hit_yaw); var h0 := clip("golpe", 0.0); var h1 := clip("golpe", hit_t * 0.8); var w := 1.5 * (1.0 - smoothstep(0.25, 0.42, hit_t))
		for i in 6: var d: Quaternion = h1[1][i] * h0[1][i].inverse(); c[1][i] = y * Quaternion.IDENTITY.slerp(d.normalized(), w) * y.inverse() * c[1][i]
	if posed: c = [Vector3(0, 0.93, 0), c[1]]; for i in 6: c[1][i] = Quaternion.IDENTITY
	var r := fk(c); var ch: Transform3D = r[3]; hold = armed and not arms
	# el arma: al hombro si apunta; si no, colgada del pecho y con su propio peso
	var g: Transform3D; var rl := smoothstep(0.0, 0.15, load_t / 1.6) * (1.0 - smoothstep(0.8, 1.0, load_t / 1.6))
	if arms: g = ch * Transform3D(Basis(Vector3(0, 0, 1), Vector3(0.86, 0.5, 0), Vector3(-0.5, 0.86, 0)) * Basis(Vector3.UP, PI), Vector3(0.0, 0.08, -0.165))             # a la espalda
	elif aim: var b := Basis.from_euler(Vector3(-recoil * 0.05 - rl * 0.25 + br * 0.3, 0, rl * 0.45)); g = Transform3D(b, ch * Vector3(-0.11, 0.275, 0.11) - b * butt - Vector3(0, 0, recoil * 0.035))
	else:
		var s := sin(phase * TAU) if mode == "run" else 0.0; var e := Vector3(0.12, 0.95, 0.1 + s * 0.05) if mode == "run" else Vector3(0.62 - lo * 0.5, 0.55, 0); e += Vector3(-rl * 0.5, 0, rl * 0.4)
		g = ch * Transform3D(Basis.from_euler(e), (Vector3(-0.13, -0.03, 0.25) if mode == "run" else Vector3(-0.12, -0.02 + lo * 0.04, 0.24)) + Vector3(0, absf(s) * 0.012, 0))
	if kneel:
		for i in [7, 11]:
			var sd := 1.0 if i == 7 else -1.0
			if mode == "kneel": _limb(r, i, r[5] * Vector3(sd * 0.09, 0.05, -0.11), Vector3(sd, 0.1, -0.2), r[5].basis * _hand(sd, Vector3(-sd * 0.8, 0.6, 0), Vector3(0, 0.0, 1)))
			else: _limb(r, i, ch * Vector3(sd * 0.05, -0.27, -0.17), Vector3(sd, 0, -0.6), ch.basis * _hand(sd, Vector3(-sd * 0.5, -0.8, 0), Vector3(0, 0, 1)))
	elif hold: _hands(r, g)
	return [r, g]

## Lleva las dos manos al arma; al recargar la izquierda va al proveedor, al chaleco y vuelve.
func _hands(r: Array, g: Transform3D) -> void:
	_limb(r, 11, g * Vector3(-0.012, -0.056, -0.034), Vector3(-0.55, -0.8, -0.15), g.basis * _hand(-1.0, Vector3(0.05, -0.35, 0.93), Vector3(1, 0, 0)), true)
	var p := g * Vector3(0.006, 0.014, 0.26); var b := g.basis * _hand(1.0, Vector3(-0.45, 0.12, 0.88), Vector3(-0.6, 0.8, 0)); var x := load_t / 1.6
	if x < 1.0:
		var m := g * Vector3(0.0, -0.17, 0.1); var pk: Vector3 = r[3] * Vector3(0.1, -0.16, 0.17); var bm := g.basis * _hand(1.0, Vector3(-0.5, 0.75, 0.4), Vector3(-0.8, -0.5, 0.1)); var w := smoothstep(0.0, 0.15, x) * (1.0 - smoothstep(0.82, 1.0, x))
		p = p.lerp(m, smoothstep(0, 0.15, x)).lerp(pk, smoothstep(0.24, 0.42, x)).lerp(m, smoothstep(0.5, 0.68, x)).lerp(p, smoothstep(0.82, 1.0, x)); b = Basis(b.get_rotation_quaternion().slerp(bm.get_rotation_quaternion(), w))
	_limb(r, 7, p, Vector3(0.5, -0.85, 0.0), b, true)

## Giro de la mano para que los dedos apunten a `d` y la palma mire a `palm`.
static func _hand(sd: float, d: Vector3, palm: Vector3) -> Basis:
	var u := Vector3(sd * sin(A), -cos(A), 0); return _frame(d.normalized(), (palm - d.normalized() * palm.dot(d.normalized())).normalized()) * _frame(u, Vector3(-sd * cos(A), -sin(A), 0)).transposed()
static func _frame(d: Vector3, x: Vector3) -> Basis: return Basis(x, d, x.cross(d))
## Extremidad de dos huesos: lleva la palma a `p` con el codo hacia `pole` y la mano girada como `h`.
func _limb(r: Array, i: int, p: Vector3, pole: Vector3, h: Basis, palm := false) -> void:
	var sd := 1.0 if i == 7 else -1.0; var u := Vector3(sd * sin(A), -cos(A), 0); if palm: p -= h * (u * 0.075 + Vector3(-sd * cos(A), -sin(A), 0) * 0.03)
	var cl: Transform3D = r[i - 1]; var d0: Vector3 = cl.basis * off[i]; var q := Quaternion.IDENTITY.slerp(Quaternion(d0.normalized(), (p - cl.origin).normalized()), 0.16 * smoothstep(0.38, 0.55, p.distance_to(r[i].origin))); r[i - 1] = Transform3D(Basis(q) * cl.basis, cl.origin)      # el hombro acompaña
	var s: Vector3 = r[i - 1] * off[i]; var a := 0.29; var b := 0.24; var d := p - s; var l := clampf(d.length(), 0.08, a + b - 0.004); var n := d.normalized(); pole = r[3].basis * pole
	var k := (a * a - b * b + l * l) / (2.0 * l); var e := s + n * k + (pole - n * pole.dot(n)).normalized() * sqrt(maxf(0.0, a * a - k * k)); var w := s + n * l; var du := (e - s).normalized(); var df := (w - e).normalized(); var ax := du.cross(df).normalized(); var ref := _frame(u, u.cross(Vector3.BACK)).transposed()
	var bf := _frame(df, ax) * ref; var rel := (bf.inverse() * h).get_rotation_quaternion(); if rel.w < 0: rel = -rel
	var tw := Quaternion(u.x * rel.dot(Quaternion(u.x, u.y, u.z, 0)), u.y * rel.dot(Quaternion(u.x, u.y, u.z, 0)), 0, rel.w).normalized()         # el antebrazo reparte el giro de la muñeca
	r[i] = Transform3D(_frame(du, ax) * ref, s); r[i + 1] = Transform3D(bf * Basis(Quaternion.IDENTITY.slerp(tw, 0.6)), e); r[i + 2] = Transform3D(h, w)

static func down_to(d: Vector3) -> Basis:
	if d.y > 0.999: return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.DOWN, d))
