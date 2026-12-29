extends Node3D
## Escenario: relieve continuo, río, finca, vegetación, luz y helicóptero.
const B = preload("res://scripts/builder.gd")
const Kit = preload("res://scripts/kit.gd")
const R = preload("res://scripts/rules.gd")
const T := 1.5        # metros por casilla
const LH := 0.8       # metros por nivel
const MW := R.W * T
const MH := R.H * T
const WALL := ["W", "w", "D"]

var g
var m_solid: ShaderMaterial
var m_arch: ShaderMaterial
var slots := {}            # casilla -> [[MultiMesh, índice] | [Node]]
var roofs := []            # [[nodo, Rect2 en metros]]
var roof: Node3D
var look: Dictionary
var rv := -1.0             # eje del río en metros, o -1
var paramo := false
var heli := Node3D.new()
var rotor := Node3D.new()
var tail := Node3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var fog_img := Image.create(R.W, R.H, false, Image.FORMAT_R8)
var fog_tex: ImageTexture
var fog_now := PackedFloat32Array()
var fog_goal := PackedByteArray()
var mine_nodes := {}
var grass: Array = []
var rng := RandomNumberGenerator.new()
var nz := FastNoiseLite.new()
var hs := {}

func at(p: Vector2i, y := 0.0) -> Vector3:
	return Vector3((p.x + 0.5) * T, g.level(p) * LH + y - (0.2 if g.sym(p) == "-" else 0.0), (p.y + 0.5) * T)

func build(game) -> void:
	g = game; rng.seed = 7; nz.seed = 3; nz.frequency = 0.05; nz.fractal_octaves = 4
	rv = g.m.river * T if g.m.river >= 0 else -1.0; paramo = g.m.get("bio", "") == "paramo"; look = LOOK[g.m.sky]
	fog_now.resize(R.W * R.H); fog_goal.resize(R.W * R.H); fog_img.fill(Color.BLACK)
	fog_tex = ImageTexture.create_from_image(fog_img)
	var t0 := Time.get_ticks_msec(); Kit.globals(fog_tex); if OS.is_stdout_verbose(): print("texturas ", Time.get_ticks_msec() - t0)
	m_solid = Kit.surf(); m_arch = Kit.surf({"world_tex": 1.0})
	for f in [_light, _ground, _props, _decor, _grass, _houses, _bridge, _heli, _weather]:
		var t := Time.get_ticks_msec(); f.call()
		if OS.is_stdout_verbose(): print(f.get_method(), " ", Time.get_ticks_msec() - t)

# ---------- luz ----------
## Ambientes: ángulo y color del sol, cielo (horizonte, cenit, resplandor), niebla y exposición.
const LOOK := {
	"alba": {"rot": [-38, -128], "sun": "ffe3bd", "e": 2.9, "hor": "dbbd8c", "zen": "3d6b9e", "glow": 1.0, "cloud": 0.47, "amb": 0.75, "fog": "b4bcb4", "fd": 0.0016, "vd": 0.0042, "exp": 1.12, "amb_snd": "dia"},
	"dia": {"rot": [-58, -150], "sun": "fff3dc", "e": 3.3, "hor": "b9cfdb", "zen": "2f6bb0", "glow": 0.5, "cloud": 0.5, "amb": 0.85, "fog": "b9c8cf", "fd": 0.0012, "vd": 0.002, "exp": 1.05, "amb_snd": "dia"},
	"noche": {"rot": [-46, -40], "sun": "8fb0e6", "e": 0.95, "hor": "1b2740", "zen": "070c1a", "glow": 0.12, "cloud": 0.5, "amb": 1.5, "fog": "1c2638", "fd": 0.003, "vd": 0.006, "exp": 1.5, "amb_snd": "noche"},
	"lluvia": {"rot": [-52, -110], "sun": "a9bcc4", "e": 1.15, "hor": "7d8b8c", "zen": "4a5860", "glow": 0.1, "cloud": 0.2, "amb": 1.05, "fog": "7f8d8c", "fd": 0.006, "vd": 0.012, "exp": 1.2, "amb_snd": "selva"},
	"niebla": {"rot": [-30, -120], "sun": "ffeedd", "e": 1.7, "hor": "cdd2d2", "zen": "9fb0ba", "glow": 0.45, "cloud": 0.3, "amb": 1.0, "fog": "c9cfcf", "fd": 0.0045, "vd": 0.006, "exp": 0.95, "amb_snd": "paramo"},
	"ocaso": {"rot": [-20, 118], "sun": "ffb070", "e": 3.4, "hor": "e8955a", "zen": "3a4478", "glow": 1.5, "cloud": 0.44, "amb": 0.7, "fog": "c79a7c", "fd": 0.0022, "vd": 0.006, "exp": 1.1, "amb_snd": "dia"}}
func _light() -> void:
	sun.rotation = Vector3(deg_to_rad(look.rot[0]), deg_to_rad(look.rot[1]), 0)
	sun.light_color = Color(look.sun); sun.light_energy = look.e; sun.light_angular_distance = 0.6
	sun.shadow_enabled = true; sun.shadow_opacity = 0.84; sun.directional_shadow_max_distance = 80.0; sun.shadow_blur = 1.2; sun.light_volumetric_fog_energy = 1.6
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	var fill := DirectionalLight3D.new(); fill.rotation = Vector3(deg_to_rad(-35), deg_to_rad(60), 0); fill.light_color = Color("a8c4dc"); fill.light_energy = 0.11 * look.e; fill.light_specular = 0.0; add_child(fill)
	var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = Shader.new()
	sm.shader.code = """shader_type sky;
uniform sampler2D n : repeat_enable, filter_linear_mipmap; uniform vec3 hor; uniform vec3 zen; uniform float glow; uniform float cloud;
void sky() { float y = EYEDIR.y; vec3 c = mix(hor, zen, smoothstep(-0.02, 0.55, y)); float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.62, 0.28) * (pow(s, 7.0) * 0.45 + pow(s, 260.0) * 5.0) * glow;
	if (y > 0.01) { vec2 u = EYEDIR.xz / (y + 0.16) * 0.11; float k = texture(n, u + TIME * 0.0006).r * 0.62 + texture(n, u * 2.7 - TIME * 0.0009).r * 0.38; float a = smoothstep(cloud, cloud + 0.25, k) * smoothstep(0.01, 0.2, y); c = mix(c, mix(mix(hor, zen, 0.4) * 0.9, hor * 1.22, smoothstep(0.75, 0.5, k)), a * 0.85); }
	COLOR = c * 0.85; }"""
	sm.set_shader_parameter("n", _noise_tex(false)); sm.set_shader_parameter("hor", Color(look.hor)); sm.set_shader_parameter("zen", Color(look.zen)); sm.set_shader_parameter("glow", look.glow); sm.set_shader_parameter("cloud", look.cloud); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = look.amb * 1.35; env.ambient_light_sky_contribution = 0.75; env.ambient_light_color = Color("9fb4c0")
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = look.exp
	env.ssao_radius = 1.4; env.ssao_intensity = 2.6; env.ssao_power = 1.6
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1; env.glow_hdr_luminance_cap = 4.0
	env.fog_enabled = true; env.fog_light_color = Color(look.fog); env.fog_density = look.fd; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.35; env.fog_sun_scatter = 0.15
	env.volumetric_fog_density = look.vd; env.volumetric_fog_albedo = Color("dfe0d6"); env.volumetric_fog_length = 70; env.volumetric_fog_anisotropy = 0.55; env.volumetric_fog_ambient_inject = 0.1
	env.adjustment_enabled = true; env.adjustment_contrast = 1.22; env.adjustment_saturation = 1.22
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func _noise_tex(normal: bool) -> NoiseTexture2D:
	var t := NoiseTexture2D.new(); var n := FastNoiseLite.new(); n.frequency = 0.012; n.fractal_octaves = 5; t.noise = n; t.width = 512; t.height = 512; t.seamless = true; t.generate_mipmaps = true; t.as_normal_map = normal; t.bump_strength = 14.0
	return t

## 0 baja, 1 media, 2 alta
func quality(q: int) -> void:
	env.ssao_enabled = q > 0; env.ssil_enabled = q > 1; env.volumetric_fog_enabled = q > 0; env.ssr_enabled = q > 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q > 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
	var vp := get_viewport(); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [0.55, 0.7, 1.0][q]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	for m in grass: m.multimesh.visible_instance_count = int(m.multimesh.instance_count * [0.35, 0.75, 1.0][q])

# ---------- relieve ----------
func _tile_h(x: int, y: int) -> float:
	var p := Vector2i(clampi(x, 0, R.W - 1), clampi(y, 0, R.H - 1))
	match g.sym(p):
		"~", "=": return -1.05
		"-": return -0.2
	return g.level(p) * LH

func height(x: float, z: float) -> float:
	var wx := nz.get_noise_2d(x * 14, z * 14) * 0.32; var wz := nz.get_noise_2d(x * 14 + 300, z * 14) * 0.32
	var fx := x / T - 0.5; var fz := z / T - 0.5; var ix := floori(fx); var iz := floori(fz)
	var tx := smoothstep(0.38, 0.62, fx - ix + wx); var tz := smoothstep(0.38, 0.62, fz - iz + wz)
	var h := lerpf(lerpf(_tile_h(ix, iz), _tile_h(ix + 1, iz), tx), lerpf(_tile_h(ix, iz + 1), _tile_h(ix + 1, iz + 1), tx), tz)
	h += nz.get_noise_2d(x * 9, z * 9) * 0.07
	var d := maxf(maxf(-x, x - MW), maxf(-z, z - MH))
	if d > 0:
		var river := smoothstep(5.0, 22.0, absf(x - rv - sin(z * 0.03) * minf(d, 30) * 0.35)) if rv >= 0 and absf(z - MH / 2) > MH / 2 else 1.0
		var k := smoothstep(4.0, 60.0, d); h += (k * (9.0 + nz.get_noise_2d(x * 0.3, z * 0.3) * 18.0) + smoothstep(40, 135, d) * (20 + nz.get_noise_2d(x * 0.14 + 90, z * 0.14) * 46)) * river
	return h

func _weights(x: float, z: float) -> Array:
	var fx := x / T - 0.5 + nz.get_noise_2d(x * 11, z * 11) * 0.45; var fz := z / T - 0.5 + nz.get_noise_2d(x * 11, z * 11 + 200) * 0.45
	var ix := floori(fx); var iz := floori(fz); var o := [0.0, 0.0, 0.0, 0.0]
	for j in 2:
		for i in 2:
			var w := (absf(1 - i - (fx - ix))) * (absf(1 - j - (fz - iz))); var p := Vector2i(ix + i, iz + j)
			if not g.inside(p): o[2] += w * (0.0 if paramo else 1.0) * (0.75 if maxf(maxf(-x, x - MW), maxf(-z, z - MH)) > 0.5 else 0.3); continue
			match g.sym(p):
				",": o[0] += w
				"p": o[1] += w
				"S", "C", "J", "j", "K", "R", "B", "G", "X":
					if R.DIRS.any(func(d): return g.inside(p + d) and g.sym(p + d) == "p"): o[1] += w
					elif g.sym(p) != "R": o[0] += w * (0.6 if g.sym(p) == "B" else 1.0)
				"T", "P": o[2] += w * (0.0 if paramo else 1.0)
				"c": o[2] += w * 0.6
				"l": o[0] += w * 0.22
	return o

func _patch(x0: float, z0: float, nx: int, nzz: int, st: float, drop: Callable) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedByteArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var h := PackedFloat32Array(); var w := nx + 3
	for j in range(-1, nzz + 2):
		for i in range(-1, nx + 2): h.append(height(x0 + i * st, z0 + j * st))
	for j in nzz + 1:
		for i in nx + 1:
			var x := x0 + i * st; var z := z0 + j * st; var k := (j + 1) * w + i + 1
			v.append(Vector3(x, h[k] + drop.call(x, z), z)); n.append(Vector3(h[k - 1] - h[k + 1], 2 * st, h[k - w] - h[k + w]).normalized())
			var o := _weights(x, z); c.append_array([int(o[0] * 255), int(o[1] * 255), int(o[2] * 255), 0]); uv.append(Vector2(x, z))
			if i < nx and j < nzz: var q := j * (nx + 1) + i; ix.append_array([q, q + 1, q + nx + 2, q, q + nx + 2, q + nx + 1])
	var mi := MeshInstance3D.new(); mi.mesh = Kit.surface(v, n, c, uv, uv, ix); mi.material_override = m_ground; add_child(mi)

var m_ground: ShaderMaterial
func _ground() -> void:
	m_ground = Kit.terrain(); m_ground.set_shader_parameter("damp", 1.0 if g.m.sky == "lluvia" else 0.0); if paramo: m_ground.set_shader_parameter("tint", Color(1.12, 1.08, 0.72))
	_patch(-3, -3, int((MW + 6) / 0.25), int((MH + 6) / 0.25), 0.25, func(_x, _z): return 0.0)
	_patch(-150, -150, 114, 112, 3.0, func(x, z): return -1.6 if x > -3 and x < MW + 3 and z > -3 and z < MH + 3 else -0.05)
	if rv >= 0: _river()
	if g.m.has("heli"): _marks()

func _river() -> void:
	var w := PlaneMesh.new(); w.size = Vector2(9, 220); w.subdivide_depth = 40
	var wi := MeshInstance3D.new(); wi.mesh = w; wi.position = Vector3(rv, -0.34, MH / 2); var wm := Kit.plain("water", Kit.WATER); wm.set_shader_parameter("wn", _noise_tex(true)); wi.material_override = wm
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wi)

func zone() -> Rect2i:                              # rectángulo de casillas "l"
	var r := Rect2i(-1, 0, 0, 0)
	for y in R.H: for x in R.W: if g.m.map[y][x] == "l": r = Rect2i(x, y, 1, 1) if r.position.x < 0 else r.merge(Rect2i(x, y, 1, 1))
	return r
func _marks() -> void:
	var b := B.new(); var wh := Color("e9e2cc"); b.mat = 5; var z := zone(); var e := z.end - Vector2i.ONE
	for q in [[z.position, 1, 1], [Vector2i(e.x, z.position.y), -1, 1], [Vector2i(z.position.x, e.y), 1, -1], [e, -1, -1]]:
		var c := at(q[0], 0.05) - Vector3(q[1], 0, q[2]) * 0.65
		b.box(Vector3(1.0, 0.03, 0.12), wh, c + Vector3(q[1] * 0.45, 0, 0)); b.box(Vector3(0.12, 0.03, 1.0), wh, c + Vector3(0, 0, q[2] * 0.45))
	var hc := (at(z.position, 0.05) + at(e, 0.05)) / 2
	for x in [-0.55, 0.55]: b.box(Vector3(0.22, 0.03, 1.8), wh, hc + Vector3(x, 0, 0))
	b.box(Vector3(1.1, 0.03, 0.22), wh, hc); add_child(b.node(m_solid))
func heli_spot() -> Vector3: return Vector3((g.m.heli.x + 1.47) * T, 0.05, (g.m.heli.y + 0.53) * T)

# ---------- instancias ----------
func _multi(mesh: Mesh, mat: Material, xs: Array, keys: Array, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		if keys.size() and keys[i] != null: slots.get_or_add(keys[i], []).append([mm, i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func _props() -> void:
	var lists := {}; var keys := {}
	var push := func(s: String, x: Transform3D, k = null): lists.get_or_add(s, []).append(x); keys.get_or_add(s, []).append(k)
	for y in R.H:
		for x in R.W:
			var p := Vector2i(x, y); var s: String = g.sym(p); var ry := rng.randf() * TAU; var sc := rng.randf_range(0.88, 1.12)
			var n: String = {"T": "tree%d" % (rng.randi() % 3 + 1), "P": "palm", "B": "banana", "c": "coffee%d" % (rng.randi() % 2 + 1), "R": "@roca", "L": "log", "S": "sacks", "C": "@cajas" if (x * 7 + y * 3) % 3 else "@canastas", "F": "fence", "K": "tank", "Q": "frailejon", "G": "@canecas"}.get(s, "")
			if s == "X": n = {"lab": "lab", "canecas": "drum"}[g.points.filter(func(q): return q[0] == p)[0][1]]
			if n:
				if s in ["S", "K", "X", "G"]: ry = rng.randf_range(-0.1, 0.1); sc = 1.0
				elif s == "C": ry = rng.randf_range(-0.18, 0.18); sc = 1.0
				elif s == "F": ry = 0.0; sc = 1.0
				elif s == "L": ry = 0.3 + rng.randf_range(-0.3, 0.3)
				push.call(n, B.xf(at(p, -0.03), Vector3(0, ry, 0), Vector3.ONE * sc), p)
			if s in [".", "T", "P", "B"] and not (g.m.has("heli") and absi(y - g.m.heli.y) < 2 and absi(x - g.m.heli.x - 1) < 6):
				for i in 2:
					if rng.randf() < ((0.6 if paramo else 0.24) if s == "." else 0.8): var q := at(p) + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)); push.call("paja" if paramo else ["fern", "@helecho", "@helecho", "@anturio", "@calatea", "@ortiga", "@maleza"][rng.randi() % 7], B.xf(q, Vector3(0, rng.randf() * 6, 0), Vector3.ONE * rng.randf_range(0.6, 1.25)))
			if s in [".", "-", "T"] and rng.randf() < 0.4: push.call("pebble", B.xf(at(p, -0.02) + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)), Vector3(rng.randf(), ry, 0), Vector3.ONE * rng.randf_range(0.06, 0.17)))
	if rv >= 0: for i in 70: var z := rng.randf_range(-6, MH + 6); var e := rv - T - 0.1 if i % 2 else rv + T + 0.1; if absf(z - 11 * T) > 2: push.call("pebble", B.xf(Vector3(e + rng.randf_range(-0.25, 0.25), -0.5, z), Vector3(rng.randf(), rng.randf() * 6, 0), Vector3.ONE * rng.randf_range(0.2, 0.5)))
	for i in 760:                                     # selva alrededor
		var d := pow(rng.randf(), 1.5) * 62 + 1.2; var q := Vector2(rng.randf_range(-d, MW + d), rng.randf_range(-d, MH + d))
		if q.x > -0.9 and q.x < MW + 0.9 and q.y > -0.9 and q.y < MH + 0.9: continue
		if rv >= 0 and absf(q.x - rv) < 3.4: continue
		var ed := Vector2i(clampi(floori(q.x / T), 0, R.W - 1), clampi(floori(q.y / T), 0, R.H - 1)); if d < 25 and range(-1, 2).any(func(k): return g.m.map[clampi(ed.y + k, 0, R.H - 1)][ed.x] == "," and (q.x < 0 or q.x > MW) or g.m.map[ed.y][clampi(ed.x + k, 0, R.W - 1)] == "," and (q.y < 0 or q.y > MH)): continue
		var near := maxf(maxf(-q.x, q.x - MW), maxf(-q.y, q.y - MH)) < 7
		var n: String = ["tree1", "tree2", "treefar", "palm", "fern", "banana", "@helecho", "@anturio", "@tocon"][rng.randi() % 9] if near else ["treefar", "treefar", "treefar", "treefar", "palm"][rng.randi() % 5]
		if paramo: n = ["frailejon", "frailejon", "@roca", "paja"][rng.randi() % 4]
		push.call(n, B.xf(Vector3(q.x, height(q.x, q.y) - 0.1, q.y), Vector3(0, rng.randf() * 6, 0), Vector3.ONE * (rng.randf_range(0.95, 1.45) if near else rng.randf_range(1.2, 2.1))))
	var leafs := {"tree1": "leaf_tree", "tree2": "leaf_tree", "tree3": "leaf_tree", "treefar": "leaf_tree", "palm": "leaf_palm", "banana": "leaf_banana", "coffee1": "leaf_coffee", "coffee2": "leaf_coffee", "fern": "leaf_fern", "frailejon": "leaf_frail", "paja": "leaf_paja"}
	var m_trunk := Kit.surf({"fade": 2.0})
	for s in lists:
		if s[0] == "@": _scan(s, lists[s], keys[s])
		elif leafs.has(s):
			_multi(Kit.mesh("veg_%s_leaf" % s), Kit.leaf(leafs[s], 1.0), lists[s], keys[s], not (s in ["fern", "paja"] or s.begins_with("tree")))
			if s in ["tree1", "tree2", "tree3"]: _multi(Kit.mesh("veg_treefar_leaf"), Kit.leaf("leaf_tree", 1.0), lists[s], keys[s]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY     # sombra con una copa ligera
			if not s in ["fern", "paja"]: _multi(Kit.mesh("veg_" + s), m_trunk, lists[s], keys[s])
		else: _multi(Kit.mesh("prop_" + s), m_solid, lists[s], keys[s])
	for y in R.H: for x in R.W: if g.sym(Vector2i(x, y)) == "J": _jeep(Vector2i(x, y))
## Modelos escaneados. Conjuntos: [modelo, filtro, posición, giro, escala]. Variantes: cada instancia toma una distinta.
const SETS := {
	"@cajas": [["wooden_military_crate", "", Vector3(0, 0, 0.27), 0.0, 1.0], ["wooden_military_crate", "", Vector3(0, 0, -0.29), PI, 1.0], ["wooden_military_crate", "", Vector3(0.05, 0.44, 0.02), 0.08, 1.0], ["ammo_box", "", Vector3(-0.3, 0.88, 0.05), 0.5, 1.25], ["metal_jerrycan_green", "", Vector3(0.25, 0.88, 0.0), 1.3, 0.8]],
	"@canastas": [["plastic_crate_02", "", Vector3(-0.28, 0, 0.23), 0.0, 1.05], ["plastic_crate_02", "", Vector3(0.28, 0, 0.23), 0.05, 1.05], ["plastic_crate_02", "", Vector3(-0.28, 0, -0.23), 0.0, 1.05], ["plastic_crate_02", "", Vector3(0.28, 0, -0.23), 0.0, 1.05], ["plastic_crate_02", "", Vector3(-0.27, 0.26, 0.2), 0.04, 1.05], ["plastic_crate_02", "", Vector3(0.28, 0.26, 0.22), 0.0, 1.05], ["plastic_crate_02", "", Vector3(-0.28, 0.26, -0.22), 0.0, 1.05], ["plastic_crate_02", "", Vector3(0.27, 0.26, -0.24), -0.05, 1.05], ["plastic_crate_02", "", Vector3(-0.26, 0.52, 0.2), 0.1, 1.05], ["plastic_crate_02", "", Vector3(0.28, 0.52, -0.1), -0.1, 1.05], ["plastic_crate_02", "", Vector3(-0.24, 0.78, 0.14), 0.3, 1.05]],
	"@canecas": [["barrel_03", "", Vector3(-0.32, 0, 0.12), 0.0, 1.05], ["barrel_03", "", Vector3(0.33, 0, 0.2), 1.0, 1.05], ["barrel_03", "", Vector3(0.02, 0, -0.38), 2.0, 1.05]],
	"@pupitre": [["SchoolDesk_01", "", Vector3(0, 0, 0), 0.0, 0.95], ["SchoolChair_01", "", Vector3(0, 0, 0.42), PI, 0.85]], "@silla": [["plastic_monobloc_chair_01", "", Vector3.ZERO, 0.0, 1.0]], "@gas": [["small_lpg_tank", "", Vector3.ZERO, 0.0, 0.95], ["wooden_bucket_01", "", Vector3(0.42, 0, 0.05), 0.4, 1.0]],
	"@planta": [["portable_generator", "", Vector3.ZERO, 0.0, 1.0]], "@radio": [["vintage_radio_transceiver", "", Vector3.ZERO, 0.0, 1.0]], "@llanta": [["old_tyre", "", Vector3.ZERO, 0.0, 1.0], ["old_tyre", "", Vector3(0.06, 0.16, 0.03), 0.6, 1.0]]}
const KINDS := {"@roca": ["rock_moss_set_01", "", 0.62, false], "@helecho": ["fern_02", "", 1.1, true], "@anturio": ["anthurium_botany_01", "", 0.9, true], "@calatea": ["calathea_orbifolia_01", "", 1.3, true], "@ortiga": ["nettle_plant", "tall", 3.0, true], "@maleza": ["weed_plant_02", "", 2.2, true], "@tocon": ["tree_stump_01", "", 0.8, false]}
func _scan(s: String, xs: Array, ks: Array) -> void:
	if SETS.has(s):
		var by := {}                                    # una sola tanda por malla aunque se repita en el conjunto
		for q in SETS[s]:
			for part in Kit.scan(q[0], q[1]):
				var o: Transform3D = B.xf(q[2], Vector3(0, q[3], 0), Vector3.ONE * q[4]) * part[1]; var e: Array = by.get_or_add(part[0], [part[2], [], []])
				for i in xs.size(): e[1].append(xs[i] * o); e[2].append(ks[i] if i < ks.size() else null)
		for mesh in by: _multi(mesh, by[mesh][0], by[mesh][1], by[mesh][2])
		return
	var k: Array = KINDS[s]; var parts := Kit.scan(k[0], k[1], false, k[3])
	for v in parts.size():
		var a := []; var b := []
		for i in xs.size(): if i % parts.size() == v: a.append(xs[i] * Transform3D(Basis.from_scale(Vector3.ONE * k[2])) * parts[v][1]); b.append(ks[i])
		if a: _multi(parts[v][0], parts[v][2], a, b, not k[3])
## Objetos cotidianos contra las paredes, sin estorbar el paso ni dar cobertura.
func _decor() -> void:
	var L := {}
	for h in g.m.houses:
		var r := Rect2i(h[0], h[1], h[2], h[3]); var inner: Array = {"escuela": ["@pupitre", "@pupitre", "@silla"], "tablas": ["@silla", "@planta", "@radio", "@gas"], "iglesia": ["@silla"]}.get(h[4], ["@silla", "@gas", "@silla"])
		for y in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				var p := Vector2i(x, y); if not g.inside(p) or not g.sym(p) in ["f", ".", ",", "p"]: continue
				var ins := r.has_point(p); if rng.randf() > (0.42 if ins else 0.2): continue
				if g.units.any(func(u): return u.pos == p) or g.mines.has(p): continue
				for d in R.DIRS:
					if g.inside(p + d) and g.sym(p + d) == "W":
						var n: String = inner[rng.randi() % inner.size()] if ins else ["@llanta", "@gas", "@silla"][rng.randi() % 3]
						L.get_or_add(n, []).append(B.xf(at(p, 0.08 if ins else 0.0) + Vector3(d.x, 0, d.y) * (0.52 if ins else 0.58), Vector3(0, atan2(-d.x, -d.y) + rng.randf_range(-0.25, 0.25), 0), Vector3.ONE)); break
	for n in L: _scan(n, L[n], [])
func _jeep(p: Vector2i) -> void:
	var j := MeshInstance3D.new(); j.mesh = Kit.mesh("prop_jeep"); j.material_override = m_solid; j.position = (at(p) + at(p + Vector2i.RIGHT)) / 2 + Vector3(0, 0.03, 0); add_child(j)

func _grass() -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 9:                                        # mata de briznas curvas
		var a := r.randf() * TAU; var o := Vector3(r.randf_range(-0.13, 0.13), -0.02, r.randf_range(-0.13, 0.13)); var h := r.randf_range(0.14, 0.3); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x) * 0.011; var m := o + d * h * 0.18 + Vector3.UP * h * 0.6; var e := o + d * h * 0.55 + Vector3.UP * h
		for q in [[o - s, 0.0], [o + s, 0.0], [m + s * 0.8, 0.6], [o - s, 0.0], [m + s * 0.8, 0.6], [m - s * 0.8, 0.6], [m - s * 0.8, 0.6], [m + s * 0.8, 0.6], [e, 1.0]]: v.append(q[0]); n.append(d); uv.append(Vector2(0, q[1]))
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var pts := []
	for y in range(-3, R.H + 3):
		for x in range(-3, R.W + 3):
			var p := Vector2i(x, y); var s: String = g.sym(p) if g.inside(p) else "o"
			if rv >= 0 and absf((x + 0.5) * T - rv) < T and s == "o": continue
			var c: int = {".": 30, "c": 14, "T": 16, "P": 20, "B": 20, "l": 16, "R": 18, "L": 18, "F": 34, "Q": 22, "X": 6, ",": 2, "o": 14}.get(s, 0)
			for i in c:
				var q := Vector2((x + rng.randf()) * T, (y + rng.randf()) * T); var den := nz.get_noise_2d(q.x * 7, q.y * 7)
				if den < -0.22 and s != "l": continue
				var w := _weights(q.x, q.y); if w[0] > 0.5 and s != ",": continue
				pts.append([q, clampf(0.75 + den * 1.5, 0.45, 1.5) * (0.55 if s == "l" else 1.0)])
	seed(9); pts.shuffle()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = pts.size()
	for i in pts.size():
		var q: Vector2 = pts[i][0]; var h := height(q.x, q.y)
		mm.set_instance_transform(i, B.xf(Vector3(q.x, h, q.y), Vector3(0, rng.randf() * 6, 0), Vector3(1.1, pts[i][1], 1.1) * rng.randf_range(0.8, 1.25))); mm.set_instance_custom_data(i, Color(clampf(nz.get_noise_2d(q.x * 4 + 50, q.y * 4) + 0.35 + rng.randf() * 0.2, 0, 1), rng.randf(), 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var gm := Kit.plain("grass", Kit.GRASS); if paramo: gm.set_shader_parameter("tint", Color(1.9, 1.35, 1.0))
	mi.material_override = gm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); grass = [mi]
	randomize()

# ---------- casa ----------
const STYLE := {"finca": ["d8d2c4", "8e2a20", 11, 2.3], "escuela": ["dcdccf", "2c5f86", 11, 1.8], "iglesia": ["e2ddcf", "9a7434", 11, 3.6], "pueblo": ["d9c48a", "2f6b4f", 11, 1.9], "pueblo2": ["d3b2a2", "35507e", 11, 2.1], "tablas": ["9a8468", "5a4632", 6, 1.3], "piedra": ["8f8b80", "4e4436", 9, 2.6]}
func _houses() -> void:
	for h in g.m.houses: _house(Rect2i(h[0], h[1], h[2], h[3]), h[4])
	if g.m.id == "esperanza": _furniture()
	roof = roofs[0][0] if roofs.size() else Node3D.new()
func in_house(p: Vector2i) -> bool: return g.m.houses.any(func(h): return Rect2i(h[0], h[1], h[2], h[3]).has_point(p))

func _house(hr: Rect2i, style: String) -> void:
	var st: Array = STYLE[style]; var white := Color(st[0]); var red := Color(st[1]); var wm: float = st[2]; var wood := Color("a08a6c")
	for y in range(hr.position.y, hr.end.y):
		for x in range(hr.position.x, hr.end.x):
			var p := Vector2i(x, y); var s: String = g.sym(p); var b := B.new()
			b.mat = 6 if style == "tablas" else 15; b.box(Vector3(T, 0.12, T), Color("9a8a80"), Vector3(0, 0.02, 0)); var fl := b.node(m_arch); fl.position = at(p); add_child(fl)
			if not s in WALL: continue
			b = B.new(); var th := 0.42
			var arms := []
			for d in R.DIRS: if g.inside(p + d) and g.sym(p + d) in WALL: arms.append(Vector3(d.x, 0, d.y))
			var alongx: bool = arms.any(func(a): return a.x != 0)
			if s == "W":
				b.mat = wm; b.box(Vector3(th, 2.7, th), white, Vector3(0, 1.35, 0))
				for a in arms: b.box(Vector3(absf(a.x) * (T - th) / 2 + th * absf(a.z), 2.7, absf(a.z) * (T - th) / 2 + th * absf(a.x)), white, a * (th / 2 + (T - th) / 4) + Vector3.UP * 1.35)
				b.mat = 5
				for a in arms: b.box(Vector3(absf(a.x) * T / 2 + (th + 0.05) * absf(a.z), 0.62, absf(a.z) * T / 2 + (th + 0.05) * absf(a.x)), red, a * T / 4 + Vector3.UP * 0.31)
				if arms.size() == 2 and arms[0].dot(arms[1]) == 0: b.box(Vector3(th + 0.05, 0.62, th + 0.05), red, Vector3.UP * 0.31)
			else:
				var ax := Vector3.RIGHT if alongx else Vector3.BACK; var ay := Vector3.BACK if alongx else Vector3.RIGHT
				var bx := func(l: float, h: float, t: float, c: Color, off: float, up: float, dp := 0.0): b.box(ax * l + Vector3.UP * h + ay * t, c, ax * off + Vector3.UP * up + ay * dp)
				b.mat = wm; bx.call(T, 0.5, th, white, 0, 2.45)
				if s == "w":
					b.mat = wm; bx.call(T, 0.95, th, white, 0, 0.475); b.mat = 5; bx.call(T, 0.62, th + 0.05, red, 0, 0.31)
					bx.call(T, 0.08, th + 0.16, red, 0, 0.99); bx.call(T, 0.1, th + 0.06, red, 0, 2.17)
					for e in [-1, 1]:
						bx.call(0.11, 1.12, th + 0.06, red, e * 0.695, 1.58)
					b.mat = 3
					for e in [-0.35, 0.0, 0.35]: bx.call(0.022, 1.1, 0.022, Color("22201c"), e, 1.58)
				else:
					b.mat = 5
					for e in [-1, 1]: bx.call(0.13, 2.22, th + 0.08, red, e * 0.68, 1.11)
					bx.call(T, 0.12, th + 0.08, red, 0, 2.2); b.mat = 6
					bx.call(0.05, 2.05, 0.62, wood, -0.58, 1.05, 0.45)                     # hoja abierta
			var n := b.node(m_arch); n.position = at(p); add_child(n); slots.get_or_add(p, []).append([n, -1])
	_roof(hr, white, wm, wood, st[3], style)
func _furniture() -> void:
	var wood := Color("a08a6c")
	var f := B.new(); f.mat = 6; var o := at(Vector2i(20, 12))
	f.box(Vector3(1.0, 0.05, 0.62), wood, o + Vector3(0.5, 0.62, 0.45))
	for x in [0.08, 0.92]:
		for z in [0.2, 0.7]: f.box(Vector3(0.06, 0.6, 0.06), wood, o + Vector3(x, 0.32, z))
	f.box(Vector3(0.95, 0.3, 1.9), wood, at(Vector2i(24, 13), 0.22) + Vector3(0.2, 0, -0.1)); f.mat = 0; f.box(Vector3(0.9, 0.14, 1.85), Color("c9bfa6"), at(Vector2i(24, 13), 0.44) + Vector3(0.2, 0, -0.1)); f.box(Vector3(0.93, 0.05, 1.1), Color("6e2f2a"), at(Vector2i(24, 13), 0.52) + Vector3(0.2, 0, 0.25))
	f.mat = 15
	var ferns := []
	for q in [Vector2(17.72, 8.4), Vector2(17.72, 12.6), Vector2(17.72, 14.5), Vector2(19.6, 15.28), Vector2(22.4, 15.28), Vector2(25.6, 15.28)]: var c := Vector3(q.x * T, 0, q.y * T); f.cyl(0.19, 0.13, 0.3, Color("b06a48"), c + Vector3.UP * 0.18, Vector3.ZERO, 14); ferns.append(B.xf(c + Vector3.UP * 0.32, Vector3(0, q.y, 0), Vector3.ONE * 0.85))
	add_child(f.node(m_arch)); _multi(Kit.mesh("veg_fern_leaf"), Kit.leaf("leaf_fern", 0.4), ferns, [])

func _roof(hr: Rect2i, white: Color, wm: float, wood: Color, rise: float, style: String) -> void:
	var roof := Node3D.new(); add_child(roof); roofs.append([roof, Rect2(Vector2(hr.position) * T, Vector2(hr.size) * T).grow(T * 0.7)])
	var x0 := hr.position.x * T - 0.35; var x1 := hr.end.x * T + 0.35; var z0 := hr.position.y * T - 0.35; var z1 := hr.end.y * T + 0.35; var zc := (z0 + z1) / 2; var half := (z1 - z0) / 2 + 0.25; var ln := sqrt(half * half + rise * rise); var ang := atan2(rise, half)
	var tin := style in ["tablas", "piedra"]           # zinc o paja, sin teja
	var tv := B.new(); tv.mat = 15
	for i in 8:
		var a0 := PI * i / 8.0; var a1 := PI * (i + 1) / 8.0; var q := func(a: float, z: float): var rr := 0.115 + 0.02 * z / 0.25; return Vector3(cos(a) * rr, sin(a) * rr * 0.72, z)
		for t in [[q.call(a0, -0.25), q.call(a1, -0.25), q.call(a1, 0.25)], [q.call(a0, -0.25), q.call(a1, 0.25), q.call(a0, 0.25)]]:
			for k in [0, 1, 2]: var pp: Vector3 = t[k]; tv.put(pp, Vector3(pp.x, pp.y * 1.4, 0).normalized(), Color("a89890"))
	var xs := []; var cols := int((x1 - x0) / 0.225); var rows := int(ln / 0.42)
	for sgn in [-1, 1]:
		if tin: break
		for r in rows + 1:
			for c in cols + 1:
				var k := (r + 0.5) / rows; var wob := rng.randf_range(-0.02, 0.02)
				xs.append(B.xf(Vector3(x0 + c * 0.225 + wob, 2.72 + rise * (1 - k) + 0.03 + rng.randf() * 0.012, zc + sgn * half * k), Vector3(sgn * (ang + 0.035) , 0 if sgn > 0 else PI, wob * 2) if sgn > 0 else Vector3(ang + 0.035, PI, wob * 2)))
	if not tin: for i in int((x1 - x0) / 0.42): xs.append(B.xf(Vector3(x0 + 0.2 + i * 0.42, 2.76 + rise, zc), Vector3(0, PI / 2, 0), Vector3(1.35, 1.35, 1)))
	if not tin: var tiles := _multi(tv.mesh(), Kit.surf({"world_tex": 1.0}), xs, []); remove_child(tiles); roof.add_child(tiles)
	var b2 := B.new(); b2.mat = 15
	if style == "tablas":                              # láminas de zinc onduladas
		b2.mat = 3; b2.jitter = 0.12
		for sgn in [-1, 1]: for i in int((x1 - x0) / 0.15): b2.box(Vector3(0.13, 0.03, ln), Color("8d8f88") if i % 13 else Color("7a4a30"), Vector3(x0 + 0.08 + i * 0.15, 2.78 + rise / 2 + (i % 2) * 0.035, zc + sgn * half / 2), Vector3(sgn * ang, 0, 0))
	if style == "piedra":
		b2.mat = 8; b2.jitter = 0.2
		for sgn in [-1, 1]: for r in 9: for i in int((x1 - x0) / 0.3): var k := (r + 0.5) / 9.0; b2.box(Vector3(0.36, 0.13, ln / 6), Color("a08a58"), Vector3(x0 + i * 0.3, 2.78 + rise * (1 - k) + rng.randf() * 0.05, zc + sgn * half * k), Vector3(sgn * (ang + rng.randf_range(0.0, 0.12)), rng.randf_range(-0.08, 0.08), 0))
	b2.jitter = 0.0; b2.mat = 15
	for sgn in [-1, 1]: b2.box(Vector3(x1 - x0, 0.05, ln), Color("5a4a42"), Vector3((x0 + x1) / 2, 2.69 + rise / 2, zc + sgn * half / 2), Vector3(sgn * ang, 0, 0))
	b2.mat = 6
	for i in 12: for sgn in [-1, 1]: b2.box(Vector3(0.09, 0.11, ln), wood, Vector3(x0 + 0.3 + i * (x1 - x0 - 0.6) / 11, 2.6 + rise / 2, zc + sgn * half / 2), Vector3(sgn * ang, 0, 0))
	b2.mat = wm
	if style == "iglesia": _tower(hr, white)
	for x in [(hr.position.x + 0.5) * T, (hr.end.x - 0.5) * T]:
		for i in 10: var hh := rise * (i + 0.5) / 10; var wz := (half - 0.4) * 2 * (1 - (i + 1.0) / 10.0); b2.box(Vector3(0.4, rise / 10, wz), white, Vector3(x, 2.62 + hh, zc))
	roof.add_child(b2.node(m_arch))

func _tower(hr: Rect2i, white: Color) -> void:       # campanario sobre la entrada
	var b := B.new(); var c := Vector3((hr.position.x + hr.size.x / 2.0) * T, 0, (hr.end.y - 0.1) * T); b.mat = 11
	for q in [[2.6, 3.0, 4.2], [2.2, 1.0, 6.2]]: b.box(Vector3(q[0], q[1], 1.5), white, c + Vector3(0, q[2], 0))
	for x in [-0.95, 0.95]: for z in [-0.6, 0.6]: b.box(Vector3(0.3, 1.5, 0.3), white, c + Vector3(x, 7.4, z))
	b.box(Vector3(2.4, 0.25, 1.7), Color("9a7434"), c + Vector3(0, 8.2, 0)); b.box(Vector3(2.8, 0.2, 1.7), Color("9a7434"), c + Vector3(0, 5.72, 0)); b.mat = 15; b.cyl(0.05, 1.5, 1.6, Color("a89890"), c + Vector3(0, 9.1, 0), Vector3(0, PI / 4, 0), 4)
	b.mat = 3; b.cyl(0.18, 0.42, 0.6, Color("a88a45"), c + Vector3(0, 7.5, 0), Vector3.ZERO, 14); b.box(Vector3(0.07, 0.9, 0.07), Color("2a2620"), c + Vector3(0, 10.2, 0)); b.box(Vector3(0.5, 0.07, 0.07), Color("2a2620"), c + Vector3(0, 10.35, 0))
	var n := b.node(m_arch); roofs[-1][0].add_child(n)

func _weather() -> void:
	if g.m.sky == "noche":
		for p in [Vector2i(9, 12), Vector2i(19, 12), Vector2i(14, 9), Vector2i(8, 7), Vector2i(20, 5), Vector2i(8, 18), Vector2i(19, 18)]: _lamp(at(p))
		for h in g.m.houses: var o := OmniLight3D.new(); o.light_color = Color("ffb765"); o.light_energy = 2.2; o.omni_range = 5.5; o.position = Vector3((h[0] + h[2] / 2.0) * T, 1.9, (h[1] + h[3] / 2.0) * T); add_child(o)
	if g.m.sky != "lluvia": return
	rain = GPUParticles3D.new(); rain.amount = 2600; rain.lifetime = 0.75; rain.preprocess = 1.0; rain.local_coords = false; rain.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(13, 0.5, 13); pm.direction = Vector3(0.12, -1, 0); pm.spread = 1.0; pm.initial_velocity_min = 17; pm.initial_velocity_max = 21; pm.gravity = Vector3.ZERO; rain.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.012, 0.55); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(0.8, 0.88, 0.92, 0.22); sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; q.material = sm; rain.draw_pass_1 = q; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rain)
var rain: GPUParticles3D

func _lamp(o: Vector3) -> void:
	var b := B.new(); b.mat = 3; var k := Color("1f2320"); b.cyl(0.05, 0.08, 3.2, k, o + Vector3(0.6, 1.6, 0.6), Vector3.ZERO, 10); b.box(Vector3(0.34, 0.05, 0.34), k, o + Vector3(0.6, 3.55, 0.6)); add_child(b.node(m_arch))
	var n := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.13; s.height = 0.3; n.mesh = s; var sm := StandardMaterial3D.new(); sm.emission_enabled = true; sm.emission = Color("ffc070"); sm.emission_energy_multiplier = 6.0; n.material_override = sm; n.position = o + Vector3(0.6, 3.35, 0.6); add_child(n)
	var l := OmniLight3D.new(); l.light_color = Color("ffb765"); l.light_energy = 3.2; l.omni_range = 9.5; l.omni_attenuation = 1.3; l.position = o + Vector3(0.6, 3.1, 0.6); add_child(l)

## Fuego persistente en una estación inutilizada
func burn(p: Vector2i) -> void:
	var l := OmniLight3D.new(); l.light_color = Color("ff8a3a"); l.light_energy = 4.0; l.omni_range = 6; l.position = at(p, 1.4); add_child(l); fires.append(l)
	var f := GPUParticles3D.new(); f.amount = 46; f.lifetime = 1.1; f.position = at(p, 0.75); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.4; pm.direction = Vector3.UP; pm.spread = 12; pm.initial_velocity_min = 0.8; pm.initial_velocity_max = 2.0; pm.gravity = Vector3(0, 0.6, 0); pm.scale_min = 0.5; pm.scale_max = 1.2
	var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 0.75, 0.3, 0.9), Color(1, 0.35, 0.08, 0.7), Color(0.12, 0.1, 0.1, 0.0)]); gr.offsets = PackedFloat32Array([0, 0.45, 1]); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; f.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55); q.material = soft(true); f.draw_pass_1 = q; add_child(f)
var fires := []

static var _soft: GradientTexture2D
static func soft(add := false) -> StandardMaterial3D:       # partícula difusa que mira a cámara
	if _soft == null:
		_soft = GradientTexture2D.new(); var g2 := Gradient.new(); g2.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]); g2.offsets = PackedFloat32Array([0, 0.45, 1]); _soft.gradient = g2; _soft.fill = GradientTexture2D.FILL_RADIAL; _soft.fill_from = Vector2(0.5, 0.5); _soft.fill_to = Vector2(1, 0.5); _soft.width = 64; _soft.height = 64
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_PIXEL; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _soft; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.proximity_fade_enabled = not add; m.proximity_fade_distance = 0.5; m.roughness = 1.0
	return m

func _bridge() -> void:
	var by := -1
	for y in R.H: if "=" in g.m.map[y]: by = y; break
	if by < 0: return
	var zc := (by + 1) * T
	var b := B.new(); b.mat = 6; b.jitter = 0.12; var c := Color("8f8474")
	for i in 17: b.box(Vector3(0.19, 0.06, 3.05 + rng.randf_range(-0.12, 0.12)), c, Vector3(rv - T - 0.1 + i * 0.2, 0.0 + rng.randf_range(-0.01, 0.01), zc + rng.randf_range(-0.05, 0.05)), Vector3(0, rng.randf_range(-0.02, 0.02), 0))
	for z in [zc - T + 0.1, zc + T - 0.1]:
		b.box(Vector3(3.6, 0.2, 0.16), c, Vector3(rv, -0.13, z))
		for i in 4: b.cyl(0.06, 0.075, 1.9, c, Vector3(rv - T + i, 0.0, z), Vector3(0, i, 0.03), 9)
		for y in [0.45, 0.85]: b.cyl(0.035, 0.035, 3.3, c, Vector3(rv, y, z), Vector3(0, 0, PI / 2 + 0.01), 8)
	add_child(b.node(m_arch))

func smash(tiles: Array) -> void:
	for p in tiles:
		if not slots.has(p): continue
		for s in slots[p]:
			if s[1] is int and s[1] >= 0: s[0].set_instance_transform(s[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20, 0)))
			else: s[0].queue_free()
		slots.erase(p)
		var b := B.new(); b.rng.seed = p.x * 31 + p.y; b.jitter = 0.2; var house: bool = in_house(p)
		for i in 16: b.mat = 11 if house and i % 2 else 6; var q := b.rng.randf_range(0.05, 0.2); b.box(Vector3(q * 1.6, q * 0.5, q), Color("b8b0a0") if house and i % 2 else Color("7a6a58"), Vector3(b.rng.randf_range(-0.65, 0.65), 0.05, b.rng.randf_range(-0.65, 0.65)), Vector3(b.rng.randf() * 0.6, b.rng.randf() * 6, b.rng.randf() * 0.4))
		var n := b.node(m_solid); n.position = at(p); add_child(n)

func sync_mines() -> void:
	for m in g.mines:
		if g.mines[m] and not mine_nodes.has(m): var n := MeshInstance3D.new(); n.mesh = Kit.mesh("prop_mine"); n.material_override = m_solid; n.position = at(m, 0.02); add_child(n); mine_nodes[m] = n
	for m in mine_nodes.keys():
		if not g.mines.has(m) or not g.mines[m]: mine_nodes[m].queue_free(); mine_nodes.erase(m)

func _heli() -> void:
	add_child(heli); var body := MeshInstance3D.new(); body.mesh = Kit.mesh("prop_heli"); body.material_override = m_solid; heli.add_child(body)
	rotor.position = Vector3(0, 3.45, 0); heli.add_child(rotor); tail.position = Vector3(0.16, 3.7, -8.0); heli.add_child(tail)
	var b := B.new(); b.mat = 5; var k := Color("1c1f1b")
	for i in 4: b.box(Vector3(0.34, 0.04, 5.6), k, Vector3(sin(i * PI / 2) * 2.9, 0, cos(i * PI / 2) * 2.9), Vector3(0, i * PI / 2, 0.06))
	rotor.add_child(b.node(m_solid)); b = B.new(); b.mat = 5
	for i in 4: b.box(Vector3(0.03, 1.1, 0.13), k, Vector3(0, cos(i * PI / 2) * 0.55, sin(i * PI / 2) * 0.55), Vector3(i * PI / 2, 0, 0))
	tail.add_child(b.node(m_solid)); heli.visible = false

func _process(dt: float) -> void:
	if heli.visible: rotor.rotation.y += dt * 24; tail.rotation.x += dt * 30
	for l in fires: l.light_energy = 3.2 + sin(Time.get_ticks_msec() * 0.013 + l.position.x) * 0.7 + randf() * 0.5
	if rain: var c := get_viewport().get_camera_3d(); if c: rain.global_position = c.global_position + Vector3.UP * 7 - c.global_basis.z * 7
	var ch := false
	for i in fog_goal.size():
		var w := fog_goal[i] / 255.0
		if absf(fog_now[i] - w) > 0.01: fog_now[i] = move_toward(fog_now[i], w, dt * 3.5); ch = true; fog_img.set_pixel(i % R.W, i / R.W, Color(fog_now[i], 0, 0))
	if ch: fog_tex.update(fog_img)
