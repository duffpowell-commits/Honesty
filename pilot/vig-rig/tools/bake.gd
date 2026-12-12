extends SceneTree
# Blitzo pilot bake (isolated study, not game source): retargets CC0 KinemIQ walk/idle onto the approved
# Vig rig (ef4bfc05) in rest space, then builds step -> turn -> settle with contact-anchored root motion.
const MAP = ["pelvis","spine_01","spine_02","spine_03","neck_01","Head","clavicle_l","upperarm_l","lowerarm_l","hand_l","clavicle_r","upperarm_r","lowerarm_r","hand_r","thigh_l","calf_l","foot_l","thigh_r","calf_r","foot_r"]
const CHILD = {"pelvis":"spine_01","spine_01":"spine_02","spine_02":"spine_03","spine_03":"neck_01","neck_01":"Head","clavicle_l":"upperarm_l","upperarm_l":"lowerarm_l","lowerarm_l":"hand_l","clavicle_r":"upperarm_r","upperarm_r":"lowerarm_r","lowerarm_r":"hand_r","thigh_l":"calf_l","calf_l":"foot_l","thigh_r":"calf_r","calf_r":"foot_r"}
const FPS := 30.0
const SOLE := 0.181
var tsk: Skeleton3D
var trest_g := {}   # bone -> Transform3D global rest (target)
var drest_q := {}   # bone -> Quaternion donor rest world
var corr := {}      # bone -> Quaternion direction correction
var s_scale := 1.0
var d_pelvis_rest := Vector3()

func _init():
	await process_frame
	var t = (load("res://assets/vig_rig.glb") as PackedScene).instantiate()
	root.add_child(t)
	tsk = t.find_children("*","Skeleton3D",true,false)[0]
	var m = (load("res://donors/KinemIQ_Mannequin.glb") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	var msk: Skeleton3D = m.find_children("*","Skeleton3D",true,false)[0]
	var dpos := {}
	for b in MAP + ["ball_l"]:
		var i = msk.find_bone(b)
		var g: Transform3D = msk.global_transform * msk.get_bone_global_rest(i)
		dpos[b] = g.origin
		drest_q[b] = g.basis.orthonormalized().get_rotation_quaternion()
	for i in tsk.get_bone_count():
		trest_g[tsk.get_bone_name(i)] = tsk.get_bone_global_rest(i)
	for b in MAP:
		corr[b] = Quaternion()
		if CHILD.has(b):
			var dt: Vector3 = (trest_g[CHILD[b]].origin - trest_g[b].origin).normalized()
			var dd: Vector3 = (dpos[CHILD[b]] - dpos[b]).normalized()
			corr[b] = Quaternion(dt, dd)
	d_pelvis_rest = dpos["pelvis"]
	var t_leg = trest_g["pelvis"].origin.y - trest_g["foot_l"].origin.y
	var d_leg = dpos["pelvis"].y - dpos["foot_l"].y
	s_scale = t_leg / d_leg
	print("scale ", s_scale, " donor pelvis rest ", dpos["pelvis"], " donor foot ", dpos["foot_l"], " ball ", dpos["ball_l"])
	var walk = await sample_clip("res://donors/GLB/Walk_forwards.glb", "Walk_forwards", true)
	var idle = await sample_clip("res://donors/GLB/Idle_relaxed.glb", "Idle_relaxed", false)
	print("walk frames ", walk.size(), " idle frames ", idle.size())
	build(walk, idle, t)
	quit()

func sample_clip(path: String, anim: String, strip_drift: bool) -> Array:
	var sc = (load(path) as PackedScene).instantiate()
	root.add_child(sc)
	await process_frame
	var ap: AnimationPlayer = sc.find_children("*","AnimationPlayer",true,false)[0]
	var an: Animation = ap.get_animation(anim)
	var nodes := {}
	for b in MAP: nodes[b] = sc.find_child(b, true, false)
	var n := int(round(an.length * FPS))
	ap.play(anim)
	var raw := []
	for k in n:
		ap.seek(k / FPS, true)
		var fr := {}
		for b in MAP: fr[b] = (nodes[b] as Node3D).global_transform
		raw.append(fr)
	ap.seek(an.length, true)
	var pend: Vector3 = (nodes["pelvis"] as Node3D).global_transform.origin
	var drift := Vector3()
	if strip_drift:
		drift = (pend - raw[0]["pelvis"].origin) / float(n)
		drift.y = 0
	var kmin := 999.0
	var kmax := -999.0
	for fr0 in raw:
		var th: Vector3 = fr0["calf_l"].origin - fr0["thigh_l"].origin
		var sh: Vector3 = fr0["foot_l"].origin - fr0["calf_l"].origin
		var fx = rad_to_deg(th.angle_to(sh))
		kmin = min(kmin, fx); kmax = max(kmax, fx)
	print(anim, " DONOR knee flex deg ", kmin, "..", kmax)
	print(anim, " len ", an.length, " pelvis travel per loop ", pend - raw[0]["pelvis"].origin)
	var out := []
	for k in n:
		var fr = raw[k]
		var g := {}
		for b in MAP:
			var pd: Quaternion = fr[b].basis.orthonormalized().get_rotation_quaternion()
			var d: Quaternion = pd * drest_q[b].inverse()
			g[b] = (d * corr[b] * trest_g[b].basis.get_rotation_quaternion()).normalized()
		var pp: Vector3 = fr["pelvis"].origin - drift * k - d_pelvis_rest
		out.append({"g": g, "p": trest_g["pelvis"].origin + pp * s_scale})
	sc.queue_free()
	return out

func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var g := {}
	for k in MAP: g[k] = (a["g"][k] as Quaternion).slerp(b["g"][k], w)
	return {"g": g, "p": (a["p"] as Vector3).lerp(b["p"], w)}

func smooth(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

# full 25-bone globals with ear/tail follow-through added
func full_globals(fr: Dictionary, ear_a: float, tail_a: float, tail_b: float) -> Dictionary:
	var G := {}
	for i in tsk.get_bone_count():
		var nm = tsk.get_bone_name(i)
		if fr["g"].has(nm):
			G[nm] = fr["g"][nm]
		else:
			var p = tsk.get_bone_name(tsk.get_bone_parent(i))
			var rest_local: Quaternion = tsk.get_bone_rest(i).basis.get_rotation_quaternion()
			var q: Quaternion = G[p] * rest_local
			if nm.begins_with("ear"):
				q = Quaternion(Vector3.RIGHT, ear_a) * q
			elif nm.begins_with("tail"):
				var depth = 1.0 if nm == "tail_01" else (1.4 if nm == "tail_02" else 1.8)
				q = Quaternion(Vector3.UP, tail_a * depth) * Quaternion(Vector3.RIGHT, tail_b * depth) * q
			G[nm] = q
	return G

func locals_from(G: Dictionary) -> Dictionary:
	var L := {}
	for i in tsk.get_bone_count():
		var nm = tsk.get_bone_name(i)
		var pi = tsk.get_bone_parent(i)
		L[nm] = G[nm] if pi < 0 else (G[tsk.get_bone_name(pi)].inverse() * G[nm]).normalized()
	return L

func pose_skel(L: Dictionary, p: Vector3):
	for i in tsk.get_bone_count():
		var nm = tsk.get_bone_name(i)
		tsk.set_bone_pose_rotation(i, L[nm])
		tsk.set_bone_pose_position(i, p if nm == "pelvis" else tsk.get_bone_rest(i).origin)
		tsk.set_bone_pose_scale(i, Vector3.ONE)

func gpos(nm: String) -> Vector3:
	return tsk.get_bone_global_pose(tsk.find_bone(nm)).origin

func ik_leg(G: Dictionary, p: Vector3, sd: String, T: Vector3):
	pose_skel(locals_from(G), p)
	var H = gpos("thigh_" + sd); var K = gpos("calf_" + sd); var A = gpos("foot_" + sd)
	var a = (K - H).length(); var b = (A - K).length()
	var dv: Vector3 = T - H
	var d = clamp(dv.length(), 0.01, a + b - 0.002)
	var dir = dv.normalized()
	var pole: Vector3 = (K - H) - dir * (K - H).dot(dir)
	if pole.length() < 1e-4: pole = Vector3(0, 0, 1)
	pole = pole.normalized()
	var ca = clamp((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var K2: Vector3 = H + dir * a * ca + pole * a * sqrt(1.0 - ca * ca)
	var Tc: Vector3 = H + dir * d
	var q1 := Quaternion((K - H).normalized(), (K2 - H).normalized())
	G["thigh_" + sd] = (q1 * G["thigh_" + sd]).normalized()
	var q2 := Quaternion((q1 * (A - K)).normalized(), (Tc - K2).normalized())
	G["calf_" + sd] = (q2 * q1 * G["calf_" + sd]).normalized()

# Duff rejected crouched, over-flexed knees: raise the pelvis 2.5 cm and re-solve both legs to the
# donor's own foot positions, which straightens stance knees without moving the feet.
const HIP_RAISE := 0.025
func straighten(fr: Dictionary) -> Dictionary:
	var G = full_globals(fr, 0, 0, 0)
	pose_skel(locals_from(G), fr["p"])
	var al = gpos("foot_l"); var ar = gpos("foot_r")
	var p2: Vector3 = fr["p"] + Vector3(0, HIP_RAISE, 0)
	ik_leg(G, p2, "l", al)
	ik_leg(G, p2, "r", ar)
	var g2 = fr["g"].duplicate()
	for b in ["thigh_l","calf_l","thigh_r","calf_r"]: g2[b] = G[b]
	return {"g": g2, "p": p2}

func build(walk: Array, idle: Array, t: Node3D):
	walk = walk.map(func(f): return straighten(f))
	idle = idle.map(func(f): return straighten(f))
	var L := walk.size()
	# toe-off of right foot = right foot furthest behind (min z) in the in-place walk
	var fs := 0
	var zmin := 1e9
	for k in L:
		pose_skel(locals_from(full_globals(walk[k], 0, 0, 0)), walk[k]["p"])
		var z = gpos("foot_r").z
		if z < zmin: zmin = z; fs = k
	var seq := []   # entries: {fr, yaw, phase}
	var A := 15
	for k in A: seq.append({"fr": idle[k % idle.size()], "yaw": 0.0, "ph": "idle_start"})
	var nwalk := L * 2 + L   # start step + straight cycle, then turn cycle
	for j in range(L * 2):
		var w = walk[(fs + j) % L]
		var fr = blend(idle[(A + j) % idle.size()], w, smooth(j / 8.0)) if j < 8 else w
		var yaw := 0.0
		var ph := "step"
		if j >= L:
			yaw = deg_to_rad(90.0) * smooth(float(j - L) / float(L))
			ph = "turn"
		var ent := {"fr": fr, "yaw": yaw, "ph": ph}
		if j < 10: ent["lift"] = j / 10.0
		seq.append(ent)
	var S := int(L * 0.5)
	for j in S:
		var w = walk[(fs + L * 2 + j) % L]
		seq.append({"fr": blend(w, idle[j % idle.size()], smooth(float(j + 1) / S)), "yaw": deg_to_rad(90.0), "ph": "settle", "lift": float(j + 1) / S})
	var I := 90
	for j in I: seq.append({"fr": idle[(S + j) % idle.size()], "yaw": deg_to_rad(90.0), "ph": "idle"})
	# foot heights for ground offset (rest-standing idle)
	pose_skel(locals_from(full_globals(idle[0], 0, 0, 0)), idle[0]["p"])
	var ground_y = SOLE - min(gpos("foot_l").y, gpos("foot_r").y)
	# blink source
	var ap0: AnimationPlayer = t.find_children("*","AnimationPlayer",true,false)[0]
	var blink: Animation = ap0.get_animation("ThirdEyeBlink")
	var bt_half = blink.find_track(NodePath("Vig_Professional_Rig/Skeleton3D/ThirdEyeUpperLid:ThirdEyeHalfClosed"), Animation.TYPE_BLEND_SHAPE)
	var bt_full = blink.find_track(NodePath("Vig_Professional_Rig/Skeleton3D/ThirdEyeUpperLid:ThirdEyeClosed"), Animation.TYPE_BLEND_SHAPE)
	var settle_start := A + L * 2
	var blinks := [settle_start + S + 18, settle_start + S + 68]
	# animation
	var an := Animation.new()
	var N := seq.size()
	an.length = (N - 1) / FPS
	var tr := {}
	for i in tsk.get_bone_count():
		var id = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(id, NodePath("Vig_Professional_Rig/Skeleton3D:" + tsk.get_bone_name(i)))
		tr[tsk.get_bone_name(i)] = id
	var tp = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tp, NodePath("Vig_Professional_Rig/Skeleton3D:pelvis"))
	var trp = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(trp, NodePath("Vig_Professional_Rig"))
	var trr = an.add_track(Animation.TYPE_ROTATION_3D)
	an.track_set_path(trr, NodePath("Vig_Professional_Rig"))
	var th = an.add_track(Animation.TYPE_BLEND_SHAPE)
	an.track_set_path(th, NodePath("Vig_Professional_Rig/Skeleton3D/ThirdEyeUpperLid:ThirdEyeHalfClosed"))
	var tf = an.add_track(Animation.TYPE_BLEND_SHAPE)
	an.track_set_path(tf, NodePath("Vig_Professional_Rig/Skeleton3D/ThirdEyeUpperLid:ThirdEyeClosed"))
	var root_pos := Vector3(0, ground_y, 0)
	var anchor := "foot_l"
	var prev_local := {}
	var head_hist := []
	var pel_hist := []
	var yaw_prev := 0.0
	var rows := []
	var lock := {}
	var last_w := {}
	for k in N:
		var e = seq[k]
		# follow-through from lagged head bob / pelvis sway / yaw rate
		pose_skel(locals_from(full_globals(e["fr"], 0, 0, 0)), e["fr"]["p"])
		head_hist.append(gpos("Head").y)
		pel_hist.append(gpos("pelvis").x)
		var lag := 4
		var hy0 = head_hist[max(0, k - lag)]
		var hy1 = head_hist[max(0, k - lag - 1)]
		var ear_a = clamp((hy1 - hy0) * 9.0, -0.22, 0.22)
		var yaw_rate = (e["yaw"] - yaw_prev) * FPS
		var tail_a = clamp(-(pel_hist[max(0, k - lag)] - pel_hist[0]) * 3.0 - yaw_rate * 0.35, -0.35, 0.35)
		var tail_b = 0.05 * sin(k / FPS * TAU * 0.4)
		var G = full_globals(e["fr"], ear_a, tail_a, tail_b)
		var Lc = locals_from(G)
		pose_skel(Lc, e["fr"]["p"])
		var fl = gpos("foot_l"); var fr_ = gpos("foot_r")
		var cur := {"foot_l": fl, "foot_r": fr_}
		var yq := Basis(Vector3.UP, e["yaw"])
		if k > 0:
			var other = "foot_r" if anchor == "foot_l" else "foot_l"
			if cur[other].y < cur[anchor].y - 0.005: anchor = other
			var yprev := Basis(Vector3.UP, yaw_prev)
			var world_prev: Vector3 = root_pos + yprev * prev_local[anchor]
			var want: Vector3 = world_prev - yq * cur[anchor]
			root_pos.x = want.x; root_pos.z = want.z
		prev_local = cur
		yaw_prev = e["yaw"]
		# contact lock for the non-anchor foot (anchor is already fixed by root motion)
		for ft in ["foot_l", "foot_r"]:
			var wpos: Vector3 = root_pos + yq * cur[ft]
			var sp := 0.0
			if last_w.has(ft): sp = Vector2(wpos.x - last_w[ft].x, wpos.z - last_w[ft].z).length() * FPS
			last_w[ft] = wpos
			var contact = wpos.y < 0.30 and sp < 0.35
			if contact and not lock.has(ft): lock[ft] = wpos
			elif not contact and lock.has(ft) and sp > 0.6: lock.erase(ft)
			if lock.has(ft) and ft != anchor:
				var Tp: Vector3 = yq.inverse() * (lock[ft] - root_pos)
				ik_leg(G, e["fr"]["p"], ft.substr(5), Tp)
			elif ft != anchor and e.has("lift"):
				# blended start/settle steps would otherwise skim the floor: lift the free paw on an arc
				ik_leg(G, e["fr"]["p"], ft.substr(5), cur[ft] + Vector3(0, 0.07 * sin(PI * e["lift"]), 0))
		Lc = locals_from(G)
		pose_skel(Lc, e["fr"]["p"])
		var tt = k / FPS
		for nm in Lc: an.rotation_track_insert_key(tr[nm], tt, Lc[nm])
		an.position_track_insert_key(tp, tt, e["fr"]["p"])
		an.position_track_insert_key(trp, tt, root_pos)
		an.rotation_track_insert_key(trr, tt, Quaternion(Vector3.UP, e["yaw"]))
		var hv := 0.0; var fv := 0.0
		for b0 in blinks:
			var bl = (k - b0) / FPS
			if bl >= 0.0 and bl <= blink.length:
				hv = blink.blend_shape_track_interpolate(bt_half, bl); fv = blink.blend_shape_track_interpolate(bt_full, bl)
		an.blend_shape_track_insert_key(th, tt, hv)
		an.blend_shape_track_insert_key(tf, tt, fv)
		# measurements (world)
		var row := {"k": k, "ph": e["ph"], "anchor": anchor, "lock_l": lock.has("foot_l"), "lock_r": lock.has("foot_r")}
		for nm in ["foot_l","foot_r","pelvis","Head","calf_l","calf_r","thigh_l","thigh_r","upperarm_l","lowerarm_l","upperarm_r","lowerarm_r","spine_03"]:
			var w: Vector3 = root_pos + yq * gpos(nm)
			row[nm] = [w.x, w.y, w.z]
		row["yaw"] = e["yaw"]
		row["ear"] = ear_a; row["tail"] = tail_a; row["blink"] = fv
		rows.append(row)
	var lib := AnimationLibrary.new()
	lib.add_animation("step_turn_settle", an)
	# in-place loops for later mover hookup
	for pair in [["walk_inplace", walk], ["idle_inplace", idle]]:
		var a2 := Animation.new()
		var arr: Array = pair[1]
		a2.length = arr.size() / FPS
		a2.loop_mode = Animation.LOOP_LINEAR
		var ids := {}
		for i in tsk.get_bone_count():
			var id2 = a2.add_track(Animation.TYPE_ROTATION_3D)
			a2.track_set_path(id2, NodePath("Vig_Professional_Rig/Skeleton3D:" + tsk.get_bone_name(i)))
			ids[tsk.get_bone_name(i)] = id2
		var pp2 = a2.add_track(Animation.TYPE_POSITION_3D)
		a2.track_set_path(pp2, NodePath("Vig_Professional_Rig/Skeleton3D:pelvis"))
		for k in arr.size():
			var Lc2 = locals_from(full_globals(arr[k], 0, 0, 0))
			for nm in Lc2: a2.rotation_track_insert_key(ids[nm], k / FPS, Lc2[nm])
			a2.position_track_insert_key(pp2, k / FPS, arr[k]["p"])
		lib.add_animation(pair[0], a2)
	DirAccess.make_dir_recursive_absolute("res://out")
	print("save ", ResourceSaver.save(lib, "res://out/vig_pilot_anims.res"))
	var f := FileAccess.open("res://out/measure_rows.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows": rows, "fps": FPS, "L": L, "fs": fs, "A": A, "S": S, "ground_y": ground_y, "scale": s_scale}))
	f.close()
	print("frames ", N, " L ", L, " fs ", fs, " ground_y ", ground_y)
