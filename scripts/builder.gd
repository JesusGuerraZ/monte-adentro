extends RefCounted
## Piezas arquitectónicas simples (muros, vigas, tablas) con material por vértice.
const Kit = preload("res://scripts/kit.gd")
var mat := 5.0
var cb := PackedByteArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var vs := PackedVector3Array()
var ns := PackedVector3Array()
var jitter := 0.0
var rng := RandomNumberGenerator.new()

static func xf(p: Vector3, r := Vector3.ZERO, s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(r) * Basis.from_scale(s), p)

func add(m: PrimitiveMesh, col: Color, t: Transform3D, rough := 0.0) -> void:
	var a := m.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var moved := {}
	var lin := col
	for i in range(0, ix.size(), 3):
		var tri := []
		var nn := Vector3.ZERO
		for k in 3:
			var p := v[ix[i + k]]
			if rough > 0.0:
				var key := p.snapped(Vector3.ONE * 0.01)
				if not moved.has(key): moved[key] = 1.0 + rng.randf_range(-rough, rough)
				p *= moved[key]
			tri.append(t * p)
			nn += t.basis * n[ix[i + k]]
		var f: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if f.length_squared() < 1e-12: continue
		f = f.normalized()
		if f.dot(nn) < 0: f = -f
		var c := lin
		if jitter > 0.0:
			var j := 1.0 + rng.randf_range(-jitter, jitter)
			c = Color(c.r * j, c.g * j, c.b * j)
		for k in 3:
			put(tri[k], f, c)

func box(sz: Vector3, c: Color, p: Vector3, r := Vector3.ZERO) -> void:
	var m := BoxMesh.new(); m.size = sz
	add(m, c, xf(p, r))

func cyl(r_top: float, r_bot: float, h: float, c: Color, p: Vector3, r := Vector3.ZERO, seg := 7) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top; m.bottom_radius = r_bot; m.height = h; m.radial_segments = seg; m.rings = 0
	add(m, c, xf(p, r))

func ball(sz: Vector3, c: Color, p: Vector3, r := Vector3.ZERO, seg := 8, rough := 0.0) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5; m.height = 1.0; m.radial_segments = seg; m.rings = maxi(3, seg / 2)
	add(m, c, xf(p, r, sz), rough)

func put(p: Vector3, n: Vector3, c: Color) -> void:
	vs.append(p); ns.append(n); cb.append_array([c.r8, c.g8, c.b8, 255]); uv.append(Vector2(p.x, p.y)); uv2.append(Vector2(p.z, mat))

func mesh() -> ArrayMesh: return Kit.surface(vs, ns, cb, uv, uv2)

func node(material: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh(); i.material_override = material
	return i
