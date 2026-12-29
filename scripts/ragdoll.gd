extends Node3D
## Cuerpo físico de 13 piezas (los otros 9 huesos las siguen) con articulaciones limitadas. Toma la pose y la velocidad del personaje al caer y se congela al quedar quieto.
# hueso: padre, masa, radio, largo hacia abajo (negativo: hacia arriba)
const B := {"pelvis": ["", 12.0, 0.115, 0.0], "chest": ["pelvis", 22.0, 0.135, -0.42], "head": ["chest", 5.0, 0.095, -0.22], "ual": ["chest", 2.4, 0.045, 0.29], "fal": ["ual", 1.8, 0.04, 0.33], "uar": ["chest", 2.4, 0.045, 0.29], "far": ["uar", 1.8, 0.04, 0.33],
	"thl": ["pelvis", 8.0, 0.07, 0.41], "shl": ["thl", 4.0, 0.052, 0.40], "ftl": ["shl", 1.2, 0.045, 0.0], "thr": ["pelvis", 8.0, 0.07, 0.41], "shr": ["thr", 4.0, 0.052, 0.40], "ftr": ["shr", 1.2, 0.045, 0.0]}
const LAYER := 1 << 9
const AT := [0, 1, 5, 7, 8, 11, 12, 14, 15, 16, 18, 19, 20]          # hueso del personaje que mueve cada pieza
var rig; var bodies := []; var was := []; var now := []; var gun: RigidBody3D; var gun_was: Transform3D; var gun_now: Transform3D; var age := 0.0; var still := 0.0

func _init(r, walls: Array) -> void:
	rig = r; top_level = true; var names: Array = B.keys()
	var floor_ := StaticBody3D.new(); floor_.collision_layer = LAYER; var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); floor_.add_child(cs); floor_.position.y = rig.global_position.y; var pm := PhysicsMaterial.new(); pm.friction = 1.0; floor_.physics_material_override = pm
	for w in walls: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = w[1]; c.shape = b; c.position = w[0] - Vector3.UP * rig.global_position.y; floor_.add_child(c)
	add_child(floor_)
	for i in names.size():
		var d: Array = B[names[i]]; var b := RigidBody3D.new(); b.mass = d[1]; b.collision_layer = 0; b.collision_mask = LAYER; b.angular_damp = 3.5; b.linear_damp = 0.15; b.physics_material_override = pm; b.can_sleep = false
		var c := CollisionShape3D.new(); var l := absf(d[3])
		if names[i].begins_with("ft"): var q := BoxShape3D.new(); q.size = Vector3(0.09, 0.07, 0.25); c.shape = q; c.position = Vector3(0, -0.035, 0.05)
		elif l == 0.0: var q := SphereShape3D.new(); q.radius = d[2]; c.shape = q
		else: var q := CapsuleShape3D.new(); q.radius = d[2]; q.height = l + d[2] * (1.0 if d[3] > 0 else 2.0); c.shape = q; var u := _u(names[i]); c.transform = Transform3D(rig.down_to(u), u * d[3] / 2.0)
		b.add_child(c); b.transform = rig.rest(AT[i]); add_child(b); bodies.append(b)
func _ready() -> void:
	var names: Array = B.keys()
	for i in names.size():                              # las articulaciones se crean en la pose de reposo: así los límites son anatómicos
		var n: String = names[i]; var p: String = B[n][0]; if p == "": continue
		var j: Joint3D; var o: Vector3 = rig.rest(AT[i]).origin; var z := Vector3.ZERO
		if n.begins_with("sh"): z = Vector3.RIGHT
		elif n.begins_with("fa"): z = _u(n).cross(Vector3.BACK)
		if z != Vector3.ZERO:
			var h := HingeJoint3D.new(); h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true); h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -2.3); h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, -0.03); j = h; z = z.normalized(); var x := z.cross(Vector3.UP).normalized() if absf(z.y) < 0.9 else Vector3.RIGHT; j.transform = Transform3D(Basis(x, z.cross(x), z), o)
		else:
			var c := ConeTwistJoint3D.new(); var lim: Array = {"ch": [0.55, 0.35], "he": [0.6, 0.6], "ua": [1.45, 0.7], "th": [0.85, 0.35], "ft": [0.4, 0.2]}[n.left(2)]; c.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, lim[0]); c.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, lim[1]); j = c
			var ax := Vector3.DOWN; if n[0] == "u": ax = Vector3(0.75 if n.ends_with("l") else -0.75, -0.45, 0.5).normalized()
			elif n.begins_with("th"): ax = Vector3(0, -0.9, 0.42)
			j.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, ax)), o)
		j.node_a = bodies[names.find(p)].get_path(); j.node_b = bodies[i].get_path(); add_child(j)
func _u(n: String) -> Vector3: return Vector3((1.0 if n.ends_with("l") else -1.0) * sin(rig.A), -cos(rig.A), 0) if n in ["ual", "fal", "uar", "far"] else Vector3.DOWN
var rel := {}; var blow_dir := Vector3.BACK
func start(pose: Array, last: Array, dt: float, hit: Vector3) -> void:
	var sk: Transform3D = rig.skel.global_transform; blow_dir = Vector3(hit.x, 0, hit.z)
	for i in 22: if not i in AT: rel[i] = pose[rig.DAD[i]].affine_inverse() * pose[i]
	for i in bodies.size():
		var a: Transform3D = (sk * pose[AT[i]]).orthonormalized(); var b: Transform3D = (sk * last[AT[i]]).orthonormalized(); var q := (a.basis * b.basis.inverse()).get_rotation_quaternion(); if q.w < 0: q = -q
		bodies[i].global_transform = a; bodies[i].linear_velocity = ((a.origin - b.origin) / dt).limit_length(3.0) + hit * {"chest": 1.35, "head": 1.2, "pelvis": 0.8}.get(B.keys()[i], 0.35)
		bodies[i].angular_velocity = (q.get_axis() * q.get_angle() / dt).limit_length(6.0) if q.get_angle() > 0.001 else Vector3.ZERO
		was.append(a); now.append(a)
func drop(g: Transform3D, v: Vector3) -> void:
	gun = RigidBody3D.new(); gun.mass = 3.5; gun.collision_layer = 0; gun.collision_mask = LAYER; gun.angular_damp = 1.5; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.05, 0.17, 0.85); c.shape = b; c.position = Vector3(0, 0, 0.18); gun.add_child(c); add_child(gun)
	gun.global_transform = g.orthonormalized(); gun.linear_velocity = v + Vector3(0, 0.6, 0); gun.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-3, 3)); gun_was = gun.global_transform; gun_now = gun_was
func _physics_process(dt: float) -> void:
	age += dt; var v := 0.0
	for i in bodies.size(): was[i] = now[i]; now[i] = bodies[i].global_transform; v = maxf(v, bodies[i].linear_velocity.length()); bodies[i].angular_damp = 3.5 + age * 2.5
	if age < 1.6 and age > 0.25:                          # el peso estira el cuerpo en el suelo en vez de dejarlo hecho un ovillo
		var d: Vector3 = (now[2].origin - now[0].origin) * Vector3(1, 0, 1); if d.length() < 0.1: d = blow_dir
		var f := d.normalized() * 130.0; bodies[1].apply_central_force(f); bodies[2].apply_central_force(f * 0.35); for i in [7, 10]: bodies[i].apply_central_force(-f * 0.4)
		for i in [8, 11]: bodies[i].apply_central_force(-f * 0.27)
	if gun: gun_was = gun_now; gun_now = gun.global_transform; v = maxf(v, gun.linear_velocity.length() * 0.5)
	still = still + dt if v < 0.09 else 0.0
## Pose actual, interpolada para que la cámara lenta sea fluida.
func pose() -> Array:
	var k := Engine.get_physics_interpolation_fraction(); var inv: Transform3D = rig.skel.global_transform.affine_inverse(); var r := []; r.resize(22)
	for i in now.size(): r[AT[i]] = inv * was[i].interpolate_with(now[i], k)
	for i in 22: if rel.has(i): r[i] = r[rig.DAD[i]] * Transform3D(rel[i].basis.orthonormalized().slerp(Basis(), smoothstep(0.0, 0.7, age) * 0.8), rel[i].origin)
	r[4].basis = Basis(r[3].basis.get_rotation_quaternion().slerp(r[5].basis.get_rotation_quaternion(), 0.5))
	return r
func gun_at() -> Transform3D: return gun_was.interpolate_with(gun_now, Engine.get_physics_interpolation_fraction())
func done() -> bool: return age > 0.6 and still > 0.35 or age > 6.0
