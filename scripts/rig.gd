extends Node3D
## Personaje articulado: piernas y brazos con IK de dos huesos, poses y ciclo de carrera procedurales.
## Mira hacia +Z; su mano derecha queda en -X.
const Kit = preload("res://scripts/kit.gd")
const A := deg_to_rad(40.0)
const BONES := ["pelvis", "chest", "head", "ual", "fal", "uar", "far", "thl", "shl", "ftl", "thr", "shr", "ftr"]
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
var fall := -1.0        # -1 cae de espaldas, 1 de frente
var push := Vector3.ZERO # empuje del impacto
var weak := 0.0         # postura de herido
var dropped: MeshInstance3D
var face_y := 0.0

static func rest(i: int) -> Transform3D:
	var n: String = BONES[i]
	match n:
		"pelvis": return Transform3D(Basis(), Vector3(0, 0.93, 0))
		"chest": return Transform3D(Basis(), Vector3(0, 0.99, 0))
		"head": return Transform3D(Basis(), Vector3(0, 1.56, 0))
	var sd := 1.0 if n[2] == "l" else -1.0
	var u := Vector3(sd * sin(A), -cos(A), 0)
	match n.left(2):
		"ua": return Transform3D(down_to(u), Vector3(sd * 0.195, 1.5, 0))
		"fa": return Transform3D(down_to(u), Vector3(sd * 0.195, 1.5, 0) + u * 0.29)
		"th": return Transform3D(Basis(), Vector3(sd * 0.1, 0.9, 0))
		"sh": return Transform3D(Basis(), Vector3(sd * 0.1, 0.49, 0))
	return Transform3D(Basis(), Vector3(sd * 0.1, 0.08, 0))

const Look = preload("res://scripts/look.gd")
var parts := []          # materiales que comparten el brillo de contorno
func _init(cls := "asalto", id := 0, kind_skin := "", l := {}) -> void:
	var sk := kind_skin if kind_skin and not kind_skin.begins_with("u") else (cls if cls != "civil" else "civil%d" % (id % 2)); if sk == "francotirador": sk = "explorador"
	if skin == null:
		skin = Skin.new()
		for i in BONES.size(): skin.add_bind(i, rest(i).affine_inverse())
	add_child(body); body.add_child(skel)
	for i in BONES.size(): skel.add_bone(BONES[i]); skel.set_bone_rest(i, rest(i))
	var foe := cls in ["combatiente", "explorador", "ametralladorista", "comandante", "patrullero", "sicario", "francotirador", "capataz", "contador"]
	mat = Kit.surf({"rim_col": Color("ff5a30") if foe else (Color("8fd0ff") if cls == "civil" else Color("c8ff9a"))}); base = 0.12
	parts = [mat]; dress(cls, sk, Look.fix(l) if l else Look.of(sk, id))
	var kind: String = {"asalto": "rifle", "enfermera": "rifle", "explosivos": "mg", "ametralladorista": "mg", "tirador": "sniper", "francotirador": "sniper", "civil": "", "contador": ""}.get(cls, "ak")
	has_gun = kind != ""
	if has_gun: gun.mesh = Kit.mesh("gun_" + kind); gun.material_override = mat; muzzle.z = {"rifle": 0.6, "ak": 0.58, "mg": 0.76, "sniper": 0.95}[kind]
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
	_part("gente/ropa_%s_%s" % [g, suit], Kit.man(1, pal.merged({"tex": tela + ".jpg", "nrm": tela + "_n.jpg", "c1": Color(top[0]), "c2": Color(top[1]), "camo": 1.0 if mil else 0.0})))
	var pi := Kit.man(0, pal.merged({"tex": "piel_%s_clara.jpg" % g, "tex2": "piel_%s_oscura.jpg" % g, "tone": Look.TONES[l.tone], "face": float(l.paint), "stub": 1.0 if l.beard == 1 and g == "m" else 0.0, "c1": Color(Look.HCOL[l.hcol])}))
	_part("gente/cara_%s%d" % [g, l.face], pi); _part("gente/piel_%s_%s" % [g, suit], pi if not mil else Kit.man(1, {"tex": tela + ".jpg", "nrm": tela + "_n.jpg", "c1": Color("34352a"), "c2": Color("34352a")}))
	_part("gente/ojos_%s%d" % [g, l.face], Kit.man(3, {"tex": "ojo.png"}))
	var hc := Color(Look.HCOL[l.hcol]); var brow: String = {"m": ["eyebrow001", "eyebrow006", "eyebrow008", "eyebrow002", "eyebrow006", "eyebrow001"], "f": ["eyebrow003", "eyebrow004", "eyebrow010", "eyebrow003", "eyebrow004", "eyebrow010"]}[g][l.face]
	_part("gente/cejas_%s%d" % [g, l.face], Kit.man(2, {"tex": brow + ".png", "c1": hc}))
	var hat: String = Look.HEAD[l.head]; var h: String = Look.HAIR[g][l.hair]
	if h: _part("gente/pelo_%s_%s" % [g, h], Kit.man(2, {"tex": "pelo_%s.png" % h, "c1": hc, "top": 1.755 if hat or not mil and sk != "contador" else 9.0}))
	if l.beard > 1 and g == "m": var bn: String = Look.BEARD[l.beard]; _part("gente/vello_%s%d" % [bn, l.face], Kit.man(2, {"tex": "pelo_%s.png" % bn, "c1": hc}))
	if hat or not mil: _hat(sk, hat, l)
	if l.specs: _part("hat_gafas%d" % l.specs, mat)
	if not civ: _part("eq_" + (cls if cls != "francotirador" else "explorador"), mat)
	if civ: _part("gente/zapatos_" + g, Kit.man(3, {"tex": "zapatos.jpg", "face": 1.0}))
func _hat(sk: String, hat: String, l: Dictionary) -> void:
	var col := {"comandante": "2a3020", "patrullero": "2d3236", "sicario": "1b1b1d", "combatiente": "6a5d3a", "ametralladorista": "5a4d30", "explorador": "6a5d3a"}; var n: String = {"casco": "casco", "gorra": "gorra", "pava": "pava", "boina": "boina2"}.get(hat, "")
	n = {"civil0": "sombrero", "civil1": "sombrero", "capataz": "sombrero2", "comandante": "boina2", "explorador": "pava2", "contador": ""}.get(sk, "gorra2" if col.has(sk) else n)
	if n == "": return
	var m := Kit.surf({"vest": Color(col.get(sk, "5a1f22" if n == "boina2" else Look.VEST[l.vest]))}); for k in ["p1", "p2", "p3", "p4"]: var v = mat.get_shader_parameter(k); if v != null: m.set_shader_parameter(k, v)
	_part("hat_" + n, m)
	if sk == "ametralladorista": _part("hat_trapo", Kit.surf({"vest": Color("b9551f")}))
func _part(mesh: String, m: ShaderMaterial) -> void:
	var q := MeshInstance3D.new(); q.mesh = Kit.mesh(mesh); q.skin = skin; q.material_override = m; q.custom_aabb = AABB(Vector3(-2.2, -0.5, -2.2), Vector3(4.4, 3, 4.4)); skel.add_child(q)
	if m != mat and not parts.has(m): m.set_shader_parameter("rim_col", mat.get_shader_parameter("rim_col")); parts.append(m)

func _ready() -> void: for q in skel.get_children(): q.skeleton = NodePath("..")      # sin esto la malla queda en pose de reposo

## Impacto: cae según de dónde vino el tiro y suelta el arma.
func struck(dir: Vector3, force: float, lethal: bool) -> void:
	flinch = 1.0 + force; push = dir * force * (2.6 if lethal else 0.7)
	if lethal: fall = 1.0 if Vector3(sin(face_y), 0, cos(face_y)).dot(dir) > 0.2 else -1.0; drop_gun()
func drop_gun() -> void:
	if not has_gun or dropped: return
	gun.visible = false
	dropped = MeshInstance3D.new(); dropped.mesh = gun.mesh; dropped.material_override = gun.material_override; add_child(dropped); dropped.position = Vector3(-0.35, 1.1, 0.35)
	var tw := create_tween().set_parallel(); tw.tween_property(dropped, "position", Vector3(-0.72, 0.05, 0.62), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); tw.tween_property(dropped, "rotation", Vector3(0, 1.1, PI / 2), 0.4)

func bone(n: String, x: Transform3D) -> void: skel.set_bone_pose(BONES.find(n), x)

func muzzle_pos() -> Vector3: return gun.global_transform * muzzle

func _pose() -> Dictionary:
	# py: altura de pelvis, lean: torso, pies (z), arma (posición y giro), tilt: cuerpo tendido
	var p := {"py": lerpf(0.925, 0.6, low), "lean": 0.05 + low * 0.18, "yaw": 0.0, "fl": Vector3(0.12, 0.09, 0.08 + low * 0.2), "fr": Vector3(-0.12, 0.09, -0.08 - low * 0.26),
		"gp": Vector3(-0.08, 0.2, 0.27), "gr": Vector3(0.45, 0.65, 0), "hl": Vector3(0.27, -0.035, 0.05), "hr": Vector3(-0.27, -0.035, 0.05), "tilt": 0.0, "off": 0.0}
	match mode:
		"run":
			p.py = 0.86; p.lean = 0.3; p.gp = Vector3(-0.04, 0.22, 0.26); p.gr = Vector3(0.1, 0.95, 0)
		"aim":
			p.py = lerpf(0.9, 0.68, low); p.lean = 0.12; p.gp = Vector3(-0.14, 0.44, 0.27); p.gr = Vector3(0.12, 0, 0)
			p.fl = Vector3(0.14, 0.09, 0.24); p.fr = Vector3(-0.14, 0.09, -0.22)
		"throw":
			p.hr = Vector3(-0.3, 0.75, -0.2); p.gp = Vector3(0.12, 0.12, 0.24)
		"dead":
			p.tilt = PI / 2 * fall; p.py = 0.93; p.off = 0.16; p.lean = -0.05; p.fl = Vector3(0.2, 0.1, 0.02); p.fr = Vector3(-0.17, 0.16, 0.14); p.hl = Vector3(0.5, 0.25, 0); p.hr = Vector3(-0.42, 0.05, 0.05)
		"kneel", "tied":
			p.py = 0.52; p.lean = 0.05 if mode == "kneel" else 0.25; p.fl = Vector3(0.12, 0.09, -0.36); p.fr = Vector3(-0.12, 0.09, -0.36)
			p.hl = Vector3(0.17, 0.8, -0.05) if mode == "kneel" else Vector3(0.07, 0.02, -0.2); p.hr = p.hl * Vector3(-1, 1, 1)
	return p

func _process(dt: float) -> void:
	t += dt
	var want := _pose()
	var k := 1.0 - exp(-dt * (5.5 if mode == "dead" else 12.0))
	if cur.is_empty(): cur = want
	for n in want: cur[n] = lerp(cur[n], want[n], k)
	rotation.y = lerp_angle(rotation.y, face_y, 1.0 - exp(-dt * 14.0))
	if push.length() > 0.02: position += push * dt; push *= exp(-dt * 6.0)
	flinch = move_toward(flinch, 0, dt * 3.0)
	recoil = move_toward(recoil, 0, dt * 9.0)
	var py: float = cur.py
	var fl: Vector3 = cur.fl
	var fr: Vector3 = cur.fr
	var yaw := 0.0
	var br := sin(t * 1.9) * 0.012
	if mode == "run":
		phase += dt * 11.5
		fl = Vector3(0.09, 0.1 + maxf(0, -sin(phase)) * 0.26, cos(phase) * 0.4)
		fr = Vector3(-0.09, 0.1 + maxf(0, sin(phase)) * 0.26, -cos(phase) * 0.4)
		py += absf(sin(phase)) * 0.05
		yaw = cos(phase) * 0.14
	elif mode == "dead": br = 0.0
	body.rotation.x = cur.tilt
	body.position.y = cur.off
	glow = move_toward(glow, 0, dt * 2.5)
	if base + glow != rim: rim = base + glow; for m in parts: m.set_shader_parameter("rim", rim)
	var pel := Vector3(0, py + br * 0.5, 0)
	bone("pelvis", Transform3D(Basis.from_euler(Vector3(cur.lean * 0.35, yaw * 0.6, 0)), pel))
	var ch := Transform3D(Basis.from_euler(Vector3(cur.lean - flinch * 0.5 + br * (0.8 + weak * 2.0) + (weak * 0.22 if mode in ["idle", "aim"] else 0.0), -yaw, flinch * 0.2)), pel + Vector3(0, 0.06, 0))
	bone("chest", ch)
	var look := sin(t * 0.6) * 0.3 + sin(t * 0.23) * 0.2 if mode == "idle" else 0.0
	var tip := 0.16 if mode == "aim" else 0.0
	bone("head", ch * Transform3D(Basis.from_euler(Vector3(-cur.lean * 0.75 + tip * 0.6, look, -tip)), Vector3(0, 0.57, 0)))
	var gl := Transform3D(Basis.from_euler(cur.gr - Vector3(recoil * 0.05, 0, 0)), cur.gp - Vector3(0, 0, recoil * 0.06))
	gun.transform = ch * gl
	var show_gun: bool = has_gun and not mode in ["dead", "kneel", "tied"]
	gun.visible = show_gun and dropped == null
	var hr: Vector3 = cur.hr
	var hl: Vector3 = cur.hl
	if show_gun:
		if mode != "throw": hr = gl * Vector3(0, -0.045, -0.035)
		hl = gl * Vector3(0.012, 0.015, 0.27)
	elif mode == "run":
		hr = Vector3(-0.25, 0.2, cos(phase) * 0.28); hl = Vector3(0.25, 0.2, -cos(phase) * 0.28)
	_ik("uar", "far", ch, Vector3(-0.195, 0.51, 0), hr, 0.29, 0.27, Vector3(-0.6, -0.8, -0.3))
	_ik("ual", "fal", ch, Vector3(0.195, 0.51, 0), hl, 0.29, 0.27, Vector3(0.6, -0.8, -0.2))
	if not show_gun and not mode in ["kneel", "tied"]:      # palmas hacia el cuerpo
		for q in [["fal", -1.3], ["far", 1.3]]: var i := BONES.find(q[0]); skel.set_bone_pose(i, skel.get_bone_pose(i) * Transform3D(Basis(Vector3.UP, q[1]), Vector3.ZERO))
	for s in [["l", fl, 0.1], ["r", fr, -0.1]]:
		_ik("th" + s[0], "sh" + s[0], Transform3D(), pel + Vector3(s[2], -0.03, 0), s[1], 0.41, 0.41, Vector3(s[2] * 1.5, 0.1, 1))
		bone("ft" + s[0], Transform3D(Basis(Vector3.RIGHT, 1.2 if mode in ["kneel", "tied"] else clampf((s[1].y - 0.1) * 2.5, 0, 0.8)), s[1]))

func _ik(up: String, lo: String, x: Transform3D, s: Vector3, tgt: Vector3, a: float, b: float, pole: Vector3) -> void:
	var d := tgt - s
	var l := clampf(d.length(), 0.05, a + b - 0.002)
	var n := d.normalized()
	var k := (a * a - b * b + l * l) / (2.0 * l)
	var h := sqrt(maxf(0.0, a * a - k * k))
	var knee := s + n * k + (pole - n * pole.dot(n)).normalized() * h
	bone(up, x * Transform3D(down_to((knee - s).normalized()), s))
	bone(lo, x * Transform3D(down_to((s + n * l - knee).normalized()), knee))

static func down_to(d: Vector3) -> Basis:
	if d.y > 0.999: return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.DOWN, d))
