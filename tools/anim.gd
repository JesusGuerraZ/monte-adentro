extends SceneTree
## Pasa clips de Microsoft Rocketbox (captura de movimiento, MIT) y de la Universal Animation Library de Quaternius (CC0) al esqueleto de 22 huesos. Escribe assets/anim.dat.
## Uso: godot --headless --path . -s tools/anim.gd -- <carpeta con los FBX de Rocketbox> <AnimationLibrary_Godot_Standard.glb> <UAL2_Standard.glb>
## Formato: largo del índice (u32), índice JSON {clip: [primer cuadro, cuadros, velocidad m/s, bucle]} y por cuadro la pelvis (3) y 22 giros globales (x y z w), a 30 por segundo.
const Rig = preload("res://scripts/rig.gd")
const RB := ["Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head", "L Clavicle", "L UpperArm", "L Forearm", "L Hand", "R Clavicle", "R UpperArm", "R Forearm", "R Hand", "L Thigh", "L Calf", "L Foot", "L Toe0", "R Thigh", "R Calf", "R Foot", "R Toe0"]
const U1 := ["hips", "spine.001", "spine.002", "spine.003", "neck", "head", "shoulder.L", "upper_arm.L", "forearm.L", "hand.L", "shoulder.R", "upper_arm.R", "forearm.R", "hand.R", "thigh.L", "shin.L", "foot.L", "toe.L", "thigh.R", "shin.R", "foot.R", "toe.R"]
const U2 := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const WANT := [{"m_run_neutral": "trote", "m_run_fast_01": "carrera", "m_walk_neutral": "camina", "f_run_neutral": "trote_f", "m_run_injured": "cojea", "m_idle_neutral_01": "quieto", "f_idle_neutral_01": "quieto_f", "m_idle_look_around_01": "mira", "m_idle_nervous_01": "inquieto", "m_crouch_idle": "cuclillas", "m_gestic_talk_neutral_01": "habla"},
	{"Hit_Chest": "golpe", "Hit_Head": "golpe2", "Death01": "muere", "Fixing_Kneeling": "cura", "Interact": "usa", "Crouch_Idle_Loop": "agachado", "Crouch_Fwd_Loop": "sigilo", "Pistol_Idle_Loop": "apunta"}, {"LayToIdle": "levanta", "OverhandThrow": "lanza"}]
var out := PackedFloat32Array(); var idx := {}; var at := 0
func _initialize() -> void:
	await process_frame; var a := OS.get_cmdline_user_args()
	for f in WANT[0]: bake(a[0].path_join(f + ".max.fbx"), RB.map(func(n): return "Bip01 " + n), {"": WANT[0][f]})
	bake(a[1], U1.map(func(n): return "DEF-" + n), WANT[1]); bake(a[2], U2, WANT[2])
	var h := JSON.stringify(idx).to_utf8_buffer(); while h.size() % 4: h.append(32)
	var f := FileAccess.open("res://assets/anim.dat", FileAccess.WRITE); f.store_32(h.size()); f.store_buffer(h); f.store_buffer(out.to_byte_array()); quit()
func find(sk: Skeleton3D, n: String) -> int:
	for q in [n, n.replace(".", "_"), n.replace(".", "")]: if sk.find_bone(q) >= 0: return sk.find_bone(q)
	push_error("falta " + n); return -1
func bake(path: String, names: Array, want: Dictionary) -> void:
	var fbx := path.ends_with("fbx"); var d: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new(); var s: GLTFState = FBXState.new() if fbx else GLTFState.new(); if d.append_from_file(path, s) != OK: push_error("no abre " + path); return
	var root_ := d.generate_scene(s); get_root().add_child(root_); var sk: Skeleton3D = root_.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = root_.find_children("*", "AnimationPlayer", true, false)[0]; var B := names.map(func(n): return find(sk, n)); var X := Transform3D(sk.global_basis.orthonormalized(), Vector3.ZERO)
	var pose := func() -> Array: return B.map(func(i): return X * sk.get_bone_global_pose(i))
	if fbx: sk.reset_bone_poses()
	else: ap.play("A_TPose"); ap.seek(0, true); sk.force_update_all_bone_transforms()
	var ref: Array = pose.call(); var rest := []; for i in 22: rest.append(Rig.rest(i).origin)
	var ankle: float = (ref[16].origin.y + ref[20].origin.y) / 2; var k: float = 0.83 / (ref[0].origin.y - ankle); var al := []
	for i in 22:                                        # gira cada hueso de reposo hasta la dirección que tiene en el modelo de origen
		var nx: int = {7: 8, 8: 9, 9: 9, 11: 12, 12: 13, 13: 13, 14: 15, 15: 16, 18: 19, 19: 20}.get(i, -1); var fromi := i - 1 if i in [9, 13] else i; var q := Quaternion.IDENTITY
		if nx >= 0: q = Quaternion((rest[nx] - rest[fromi]).normalized(), (ref[nx].origin - ref[fromi].origin).normalized())
		al.append(ref[i].basis.get_rotation_quaternion().inverse() * q)
	for src in want:
		var an: String = src if src else ap.get_animation_list()[0]; for c in ap.get_animation_list(): if src and (c == src or c.ends_with("/" + src)): an = c
		var name_: String = want[src]; var A := ap.get_animation(an); var loop: bool = "Loop" in src or fbx; var n := mini(roundi(A.length * 30), 270) + 1; var P := []; var Q := []; var ft := []
		ap.play(an)
		for i in n:
			ap.seek(minf(i / 30.0, A.length), true); sk.force_update_all_bone_transforms(); var w: Array = pose.call(); var p: Vector3 = w[0].origin; P.append(Vector3(p.x * k, (p.y - ankle) * k + 0.10, p.z * k)); var r := []
			for b in 22: r.append((w[b].basis.get_rotation_quaternion() * al[b]).normalized())
			Q.append(r); ft.append((w[16].origin - p) * k)
		var mv: Vector3 = P[n - 1] - P[0]; var sp := mv.z / ((n - 1) / 30.0); var gait: bool = name_ in ["trote", "carrera", "camina", "trote_f", "cojea", "sigilo"]
		if gait:                                          # quita el avance y empieza el ciclo con el pie izquierdo adelante
			for i in n: P[i] -= Vector3(mv.x, 0, mv.z) * i / (n - 1)
			var s0 := 0; for i in n - 1: if ft[i].z > ft[s0].z: s0 = i
			var P2 := []; var Q2 := []; for i in n: P2.append(P[(s0 + i) % (n - 1)]); Q2.append(Q[(s0 + i) % (n - 1)])
			P = P2; Q = Q2
			if sp < 0.3: sp = 1.3
		var c0 := Vector3.ZERO; for p in P: c0 += p / n
		if not loop: c0 = P[0]
		if loop and not gait:                             # bucle sin salto: el final se funde con el principio
			var m := mini(12, n / 4); for i in m: var e := smoothstep(0.0, 1.0, (i + 1.0) / m); var j := n - m + i; P[j] = P[j].lerp(P[0], e); for b in 22: Q[j][b] = Q[j][b].slerp(Q[0][b], e)
		for i in n:
			out.append_array([P[i].x - c0.x, P[i].y, P[i].z - c0.z]); for b in 22: var q: Quaternion = Q[i][b]; if i and q.dot(Q[i - 1][b]) < 0: q = -q; Q[i][b] = q
			for b in 22: var q: Quaternion = Q[i][b]; out.append_array([q.x, q.y, q.z, q.w])
		idx[name_] = [at, n, snappedf(sp if gait else 0.0, 0.001), loop]; at += n; print(name_, " ", n, " cuadros ", snappedf(sp, 0.01), " m/s  pelvis ", P[0].snappedf(0.01), " -> ", P[n - 1].snappedf(0.01))
	root_.free()
