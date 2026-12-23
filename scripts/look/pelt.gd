class_name Pelt
extends RefCounted
## One continuous skin for an animal. Its joints are plain nodes, as for people; everything drawn here is
## worked out in the pose it was built in and then follows those joints, so necks, shoulders and knees bend
## without a seam and the whole animal is drawn in one go. The mesh is kept and shared by all of the same look.

static var _made := {}
static var _lock := Mutex.new()
static var paint: ShaderMaterial

var root: Node3D
var joints: Array[Node3D] = []
var skeleton: Skeleton3D
var ready := false            # this look has been made before: only the joints are needed

var _key := ""
var _rest: Array[Transform3D] = []
var _index := {}
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _col := PackedColorArray()
var _uv2 := PackedVector2Array()
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()
var _c2 := PackedFloat32Array()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _idx := PackedInt32Array()


func _init(model: Node3D, key: String) -> void:
	root = model
	_key = key
	_lock.lock()
	ready = _made.has(key)
	_lock.unlock()


## A joint, turned the way it rests. parent has to be the model itself or an earlier joint.
func joint(parent: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.position = at
	j.rotation = turn
	parent.add_child(j)
	_index[j] = joints.size()
	var up: Transform3D = _rest[_index[parent]] if _index.has(parent) else Transform3D.IDENTITY
	joints.append(j)
	_rest.append(up * j.transform)
	return j


## Where a joint rests, in the model's own space.
func rest(j: Node3D) -> Transform3D:
	return _rest[_index[j]]


## A tube of skin through points. sizes holds [half across, half up] at each; on says which joints carry each ring:
## [joint] or [joint, joint, share of the second]. Options:
##   xf: the points are in this space; across: which way is sideways; under: colour of its underside;
##   paint: func(point, normal) -> Color; kind, glow: as MeshKit; sides, square, steps (rings between points);
##   mark: [pattern, second colour, strength]; lump: how far a fleece stands out; round: closes the ends as domes.
func tube(points: Array, sizes: Array, on: Array, c: Color, o := {}) -> void:
	if ready:
		return
	var steps: int = o.get("steps", 2)
	var sides: int = o.get("sides", 12)
	var square: float = o.get("square", 2.1)
	var xf: Transform3D = o.get("xf", Transform3D.IDENTITY)
	var across: Vector3 = o.get("across", Vector3.RIGHT)
	var lump: float = o.get("lump", 0.0)
	var pts: Array[Vector3] = []
	var rad: Array[Vector2] = []
	var bone: Array = []
	var last := points.size() - 1
	for i in last + 1:
		pts.append(points[i])
		rad.append(Vector2(sizes[i][0], sizes[i][1]))
		bone.append(_carry(on[mini(i, on.size() - 1)]))
		if i == last:
			break
		var a: Vector3 = points[maxi(i - 1, 0)]
		var d: Vector3 = points[mini(i + 2, last)]
		var ra := Vector2(sizes[maxi(i - 1, 0)][0], sizes[maxi(i - 1, 0)][1])
		var rb := Vector2(sizes[i][0], sizes[i][1])
		var rc := Vector2(sizes[i + 1][0], sizes[i + 1][1])
		var rd := Vector2(sizes[mini(i + 2, last)][0], sizes[mini(i + 2, last)][1])
		for s in range(1, steps):
			var u := float(s) / steps
			pts.append((points[i] as Vector3).cubic_interpolate(points[i + 1], a, d, u))
			var r := rb.cubic_interpolate(rc, ra, rd, u)
			rad.append(Vector2(clampf(r.x, minf(rb.x, rc.x) * 0.95, maxf(rb.x, rc.x) * 1.08), clampf(r.y, minf(rb.y, rc.y) * 0.95, maxf(rb.y, rc.y) * 1.08)))
			bone.append(_mix(_carry(on[mini(i, on.size() - 1)]), _carry(on[mini(i + 1, on.size() - 1)]), u))
	var from := _v.size()
	var rows := pts.size()
	var v := PackedVector3Array()
	for i in rows:
		var t := (pts[mini(i + 1, rows - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var up := across.cross(t).normalized()
		var side := t.cross(up).normalized()
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / square) * rad[i].x
			var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / square) * rad[i].y
			var p := pts[i] + side * x + up * y
			if lump > 0.0 and i > 0 and i < rows - 1:
				p += (side * x + up * y).normalized() * lump * (sin(p.z * 31.0 + i * 1.9) * sin(a * 5.0 + i * 2.4) + 0.5 * sin(a * 9.0 + p.z * 47.0))
			v.append(p)
	v.append(pts[0])
	v.append(pts[rows - 1])
	var n := PackedVector3Array()
	n.resize(v.size())
	var tri := PackedInt32Array()
	for i in rows - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			tri.append_array([a, a + sides, b, b, a + sides, b + sides])
	var end := rows * sides
	for k in sides:
		tri.append_array([end, k, (k + 1) % sides, end + 1, end - sides + (k + 1) % sides, end - sides + k])
	for q in range(0, tri.size(), 3):
		var f := (v[tri[q + 2]] - v[tri[q]]).cross(v[tri[q + 1]] - v[tri[q]])
		n[tri[q]] += f
		n[tri[q + 1]] += f
		n[tri[q + 2]] += f
	var flipped := false
	var probe := int(rows * 0.5) * sides          # is a ring in the middle facing out?
	if n[probe].dot(v[probe] - pts[int(rows * 0.5)]) < 0.0:
		flipped = true
	for q in range(0, tri.size(), 3):
		_idx.append_array([from + tri[q], from + tri[q + 2 if flipped else q + 1], from + tri[q + 1 if flipped else q + 2]])
	var nb := xf.basis.inverse().transposed()
	for i in v.size():
		var row: int = mini(i / sides, rows - 1) if i < end else (0 if i == end else rows - 1)
		_vertex(xf * v[i], (nb * (n[i] * (-1.0 if flipped else 1.0))).normalized(), c, bone[row], o)


## A round thing: an eye, a nose, a toe.
func ball(at: Vector3, size: Vector3, on: Array, c: Color, o := {}) -> void:
	var pts := []
	var rs := []
	var n: int = o.get("rings", 5)
	for i in n:
		var a := PI * (i + 0.35) / (n - 0.3)
		pts.append(at + Vector3(0, 0, cos(a) * size.z))
		rs.append([sin(a) * size.x, sin(a) * size.y])
	var q := o.duplicate()
	q["steps"] = 1
	q["sides"] = o.get("sides", 8)
	tube(pts, rs, [on], c, q)


## Half a shell over a ball, for an eyelid: open at the front when it lies back.
func lid(at: Vector3, r: float, on: Array, c: Color, xf: Transform3D) -> void:
	if ready:
		return
	var from := _v.size()
	var bone := _carry(on)
	for i in 5:           # from its front edge, over the top, to the back
		var a := lerpf(0.0, PI, i / 4.0)
		for k in 6:
			var b := lerpf(-1.25, 1.25, k / 5.0)
			var d := Vector3(sin(b), cos(b) * sin(a), -cos(b) * cos(a))
			_vertex(xf * (at + d * r), xf.basis * d, c, bone, {})
	for i in 4:
		for k in 5:
			var a := from + i * 6 + k
			_idx.append_array([a, a + 6, a + 1, a + 1, a + 6, a + 7, a, a + 1, a + 6, a + 1, a + 7, a + 6])


## A lock of hair, a claw, a tooth: thick at one end, a point at the other.
func spike(points: Array, thick: float, wide: float, on: Array, c: Color, o := {}) -> void:
	var rs := []
	for i in points.size():
		var u := float(i) / (points.size() - 1)
		var r := lerpf(1.0, 0.06, pow(u, 1.5))
		rs.append([wide * r, thick * r])
	var q := o.duplicate()
	q["steps"] = o.get("steps", 1)
	q["sides"] = o.get("sides", 4)
	tube(points, rs, [on], c, q)


## A thin skin between points: a wing. rows of points, all the same length; seen from both sides.
func sheet(rows: Array, on: Array, c: Color, o := {}) -> void:
	if ready:
		return
	for face in [1.0, -1.0]:
		var from := _v.size()
		var wide: int = rows[0].size()
		for i in rows.size():
			for k in wide:
				var p: Vector3 = rows[i][k]
				var du: Vector3 = rows[mini(i + 1, rows.size() - 1)][k] - rows[maxi(i - 1, 0)][k]
				var dv: Vector3 = rows[i][mini(k + 1, wide - 1)] - rows[i][maxi(k - 1, 0)]
				var up := du.cross(dv).normalized()
				if up.y < 0.0:
					up = -up
				_vertex(p + up * 0.006 * face, up * face, c, _carry(on[mini(i, on.size() - 1)]), o)
		for i in rows.size() - 1:
			for k in wide - 1:
				var a := from + i * wide + k
				var b := a + wide
				var up: Vector3 = (_v[b] - _v[a]).cross(_v[a + 1] - _v[a])
				if up.dot(_n[a]) < 0.0:
					_idx.append_array([a, b, a + 1, a + 1, b, b + 1])
				else:
					_idx.append_array([a, a + 1, b, a + 1, b + 1, b])


## Hard parts made with Parts, all carried by one joint. holder's own space is the joint's; it is freed.
func solid(holder: Node3D, on: Node3D, soft := 0.2, most := 0.03) -> void:
	if not ready:
		var xf := rest(on)
		for m: MeshInstance3D in holder.get_children():
			var a: Array = m.get_meta("loft") if m.has_meta("loft") else MeshKit.arrays_of(m.mesh, soft, most)
			var mat := m.material_override as StandardMaterial3D
			var o := {"kind": int(m.get_meta("kind", MeshKit.PLAIN)), "glow": mat.emission_energy_multiplier if mat.emission_enabled else 0.0}
			var to := xf * m.transform
			var nb := to.basis.inverse().transposed()
			var from := _v.size()
			var bone := _carry([on])
			for i in a[0].size():
				_vertex(to * (a[0][i] as Vector3), (nb * (a[1][i] as Vector3)).normalized(), a[3][i] if a.size() > 3 else mat.albedo_color, bone, o)
			for i: int in a[2]:
				_idx.append(from + i)
	holder.free()


func _vertex(p: Vector3, n: Vector3, c: Color, bone: Array, o: Dictionary) -> void:
	_v.append(p)
	_n.append(n)
	if o.has("paint"):
		c = (o["paint"] as Callable).call(p, n)
	elif o.has("under"):
		c = c.lerp(o["under"], smoothstep(0.2, 0.75, -n.y))
	_col.append(c)
	_uv2.append(Vector2(o.get("kind", MeshKit.FUR), o.get("glow", 0.0)))
	var mark: Array = o.get("mark", [0, Color.BLACK, 0.0])
	var c2: Color = mark[1]
	_c0.append_array([p.x, p.y, p.z, float(mark[0])])
	_c1.append_array([n.x, n.y, n.z, float(mark[2])])
	_c2.append_array([c2.r, c2.g, c2.b, 1.0])
	_bones.append_array([bone[0], bone[1], bone[3], 0])
	_weights.append_array([bone[2], bone[4], bone[5], 0.0])


## [first, second, share of first, third, share of second, share of third] for up to three joints.
func _carry(on: Array) -> Array:
	if on.size() == 1:
		return [_index[on[0]], 0, 1.0, 0, 0.0, 0.0]
	return [_index[on[0]], _index[on[1]], 1.0 - float(on[2]), 0, float(on[2]), 0.0]


func _mix(a: Array, b: Array, u: float) -> Array:
	var w := {}
	for q in [[a, 1.0 - u], [b, u]]:
		var r: Array = q[0]
		for e in [[r[0], r[2]], [r[1], r[4]], [r[3], r[5]]]:
			if float(e[1]) > 0.0:
				w[e[0]] = float(w.get(e[0], 0.0)) + float(e[1]) * float(q[1])
	var ids := w.keys()
	ids.sort_custom(func(x: int, y: int) -> bool: return w[x] > w[y])
	var all := 0.0
	for i in mini(3, ids.size()):
		all += w[ids[i]]
	var out := [ids[0], 0, w[ids[0]] / all, 0, 0.0, 0.0]
	if ids.size() > 1:
		out[1] = ids[1]
		out[4] = w[ids[1]] / all
	if ids.size() > 2:
		out[3] = ids[2]
		out[5] = w[ids[2]] / all
	return out


## True on a worker thread. Only sums are done there: meshes and anything else the graphics server
## looks after are made on the main thread.
static func aside() -> bool:
	return OS.get_thread_caller_id() != OS.get_main_thread_id()


## Puts the skin on. Call once everything has been added.
func finish(box: AABB) -> MeshInstance3D:
	if not ready:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_NORMAL] = _n
		arr[Mesh.ARRAY_COLOR] = _col
		arr[Mesh.ARRAY_TEX_UV2] = _uv2
		arr[Mesh.ARRAY_CUSTOM0] = _c0
		arr[Mesh.ARRAY_CUSTOM1] = _c1
		arr[Mesh.ARRAY_CUSTOM2] = _c2
		arr[Mesh.ARRAY_BONES] = _bones
		arr[Mesh.ARRAY_WEIGHTS] = _weights
		arr[Mesh.ARRAY_INDEX] = _idx
		_lock.lock()
		if not _made.has(_key):
			_made[_key] = [arr, null]
		_lock.unlock()
	if aside():
		return null
	_lock.lock()
	var made: Array = _made[_key]
	_lock.unlock()
	if made[1] == null:
		var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[0], [], {}, flags)
		var binds := Skin.new()
		for i in joints.size():
			binds.add_bind(i, _rest[i].affine_inverse())
		made[0] = mesh
		made[1] = binds
	skeleton = Skeleton3D.new()
	skeleton.name = "Bones"
	for i in joints.size():
		skeleton.add_bone("b%d" % i)
		var up: Node = joints[i].get_parent()
		if _index.has(up):
			skeleton.set_bone_parent(i, _index[up])
		skeleton.set_bone_rest(i, joints[i].transform)
	skeleton.reset_bone_poses()
	root.add_child(skeleton)
	var mi := MeshInstance3D.new()
	mi.name = "Pelt"
	mi.mesh = made[0]
	mi.skin = made[1]
	if paint == null:
		paint = Shaders.material("hide")
	mi.material_override = paint
	mi.custom_aabb = box
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## Brings the skin to where the joints are now. movers are the ones that slide as well as turn.
func follow(movers: Array[int]) -> void:
	for i in joints.size():
		skeleton.set_bone_pose_rotation(i, joints[i].quaternion)
	for i in movers:
		skeleton.set_bone_pose_position(i, joints[i].position)


func number(j: Node3D) -> int:
	return _index[j]
