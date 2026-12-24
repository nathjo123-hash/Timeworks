class_name Limbs
extends RefCounted
## The sums behind walking and holding: where a two-part leg or arm has to bend to put its end somewhere.


## Angles (upper, lower) that put the end of a leg `ahead` in front of its joint and `down` below it.
## bend 1: the middle joint points forward, like a knee; -1: backward, like a horse's hock.
static func leg(a: float, b: float, ahead: float, down: float, bend := 1.0) -> Vector2:
	var d := clampf(sqrt(ahead * ahead + down * down), absf(a - b) + 0.01, (a + b) * 0.9998)
	var mid := acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	var top := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	return Vector2(atan2(ahead, down) + top * bend, -(PI - mid) * bend)


## Where one foot is, p of the way through its step: x from -1 (behind) to 1 (in front), y how high (0 to 1).
## For the first `down` part of the step it stays put on the ground while the body passes over it.
static func step(p: float, down: float, early := 1.0) -> Vector2:
	p = fposmod(p, 1.0)
	if p < down:
		return Vector2(1.0 - 2.0 * p / down, 0.0)
	var u := (p - down) / (1.0 - down)
	return Vector2(lerpf(-1.0, 1.0, u * u * (3.0 - 2.0 * u)), sin(PI * pow(u, early)))


## The same for a person's foot, but it never stops dead in the air: it trails on behind as it leaves the ground,
## and is already coming back to meet the ground as it lands.
static func stride(p: float, down: float, early := 1.0) -> Vector2:
	p = fposmod(p, 1.0)
	if p < down:
		return Vector2(1.0 - 2.0 * p / down, 0.0)
	var u := (p - down) / (1.0 - down)
	var m := -2.0 * (1.0 - down) / down * 0.5
	var u2 := u * u
	var u3 := u2 * u
	var x := -(2.0 * u3 - 3.0 * u2 + 1.0) + (u3 - 2.0 * u2 + u) * m + (3.0 * u2 - 2.0 * u3) + (u3 - u2) * m
	return Vector2(x, sin(PI * pow(u, early)))


## Bends an arm so its hand reaches `to` (in the space the shoulder hangs in). out is the way the elbow points.
static func reach(shoulder: Node3D, elbow: Node3D, a: float, b: float, to: Vector3, out: Vector3, k: float) -> void:
	var from := shoulder.position
	var line := to - from
	var d := clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	var way := line.normalized()
	var side := (out - way * out.dot(way)).normalized()
	var along := (a * a + d * d - b * b) / (2.0 * d)
	var up := sqrt(maxf(a * a - along * along, 0.0001))
	var joint := way * along + side * up
	var u := joint / a
	var w := (way * d - joint) / b
	var fold := (w - u * w.dot(u))
	if fold.length() < 0.001:
		return
	var z := -fold.normalized()
	var y := -u
	var want := Quaternion(Basis(y.cross(z).normalized(), y, z).orthonormalized())
	shoulder.quaternion = shoulder.quaternion.slerp(want, k)
	elbow.rotation = Vector3(lerp_angle(elbow.rotation.x, acos(clampf(u.dot(w), -1.0, 1.0)), k), 0.0, 0.0)


## Points a leg: the thigh along u and the shin along w, bending like a knee.
static func straddle(hip: Node3D, knee: Node3D, u: Vector3, w: Vector3, k: float) -> void:
	u = u.normalized()
	w = w.normalized()
	var z := (w - u * w.dot(u)).normalized()
	var y := -u
	hip.quaternion = hip.quaternion.slerp(Quaternion(Basis(y.cross(z).normalized(), y, z).orthonormalized()), k)
	knee.rotation = Vector3(lerp_angle(knee.rotation.x, -acos(clampf(u.dot(w), -1.0, 1.0)), k), 0.0, 0.0)


## A point on a smooth path. keys are [time, hand, which way the blade points]; returns [hand, blade].
static func path(keys: Array, t: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[maxi(i - 1, 0)]
	var b: Array = keys[i]
	var c: Array = keys[i + 1]
	var d: Array = keys[mini(i + 2, keys.size() - 1)]
	var u := clampf((t - float(b[0])) / (float(c[0]) - float(b[0])), 0.0, 1.0)
	return [(b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], u), (b[2] as Vector3).cubic_interpolate(c[2], a[2], d[2], u).normalized()]
