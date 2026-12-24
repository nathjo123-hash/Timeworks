class_name Toil
extends RefCounted
## Chopping and mining that land on the thing itself. contact() finds the spot on the bark or stone to hit,
## place() says where to stand for it, and stroke() gives the hand and the tool all the way round to that spot:
## up over the shoulder, down fast, stopped dead with the edge a finger deep, then worked loose.

const PERIOD := 1.2          # seconds from one blow to the next: the same as Gatherer.TICK
const FIRST := 0.3           # how far into the round the first blow starts
const BITE := 0.035          # how deep the edge goes in, in metres
const BUTT := 0.095          # where the left hand holds an axe: behind the right one
## How far along the handle the head is, and how far the edge or point stands out from it (see HeldItems).
const HEAD := {"chop": Vector2(0.5, 0.205), "mine": Vector2(0.41, 0.25)}
## Where the spot should be from your feet: to the right, and in front.
const FRONT := {"chop": Vector2(0.3, 0.94), "mine": Vector2(0.1, 0.94)}

static var _solid := {}


static func strikes(kind: String) -> bool:
	return HEAD.has(kind)


## The spot to hit on a prop for someone standing at from: {at, out} (out points away from the surface).
static func contact(kind: String, p: Dictionary, id: int, from: Vector3) -> Dictionary:
	var type: String = p["type"]
	var c: Vector3 = p["pos"]
	var s := float(p.get("scale", 1.0))
	var to := Vector3(from.x - c.x, 0, from.z - c.z)
	to = to.normalized() if to.length() > 0.05 else Vector3.BACK
	var wide := float(PropMeshes.COLLIDERS.get(type, [0.4, 1.0])[0]) * s
	var shape: TriangleMesh = _shape(PropMeshes.variant(type, id, c))
	var turn := Transform3D(Basis(Vector3.UP, float(p.get("rot", 0.0))).scaled(Vector3.ONE * s), c)
	var back := turn.affine_inverse()
	if kind == "chop":        # the near side of the trunk, a little round to the right
		var out := to.rotated(Vector3.UP, deg_to_rad(60.0))
		var at := c + Vector3(0, 0.92, 0) + out * wide * 0.75
		if shape != null:
			var hit := shape.intersect_ray(back * (c + Vector3(0, 0.92, 0) + out * (wide + 0.35)), (back.basis * -out).normalized())
			if not hit.is_empty() and Vector2((turn * hit["position"]).x - c.x, (turn * hit["position"]).z - c.z).length() < wide + 0.3:
				at = turn * hit["position"]
		return {"at": at, "out": out}
	# Rock: down onto the near side of the top.
	var over := maxf(wide * 0.5, wide - 0.45)
	var spot := c + to * over
	spot.y = c.y + 0.6 * s
	if shape != null:
		var hit := shape.intersect_ray(back * (c + to * over + Vector3(0, 4.0, 0)), Vector3.DOWN)
		if not hit.is_empty():
			spot = turn * hit["position"]
		if spot.y > c.y + 1.1:       # too tall to come down on: into its face instead
			hit = shape.intersect_ray(back * (c + to * (wide + 1.5) + Vector3(0, 0.95, 0)), (back.basis * -to).normalized())
			if not hit.is_empty():
				spot = turn * hit["position"]
	spot.y = clampf(spot.y, c.y + 0.22, c.y + 1.25)
	return {"at": spot, "out": (Vector3.UP * 0.85 + to * 0.5).normalized(), "to": to}


static func _shape(type: String) -> TriangleMesh:
	if not _solid.has(type):
		var mesh := PropMeshes.get_mesh(type)
		_solid[type] = mesh.generate_triangle_mesh() if mesh != null else null
	return _solid[type]


## Where to stand, and which way to face, so the blow lands: [feet, yaw].
static func place(kind: String, mark: Dictionary) -> Array:
	var ahead: Vector3 = -(mark["to"] as Vector3) if mark.has("to") else -(mark["out"] as Vector3).rotated(Vector3.UP, deg_to_rad(-60.0))
	var right := ahead.cross(Vector3.UP)
	var feet: Vector3 = mark["at"] - right * FRONT[kind].x - ahead * FRONT[kind].y
	return [feet, atan2(-ahead.x, -ahead.z)]


## Without anything to aim at (a villager far off, or a test), a spot at a natural height in front.
static func natural(kind: String) -> Array:
	if kind == "chop":
		return [Vector3(0.3, 0.92, -0.94), Vector3(0.866, 0, 0.5)]
	return [Vector3(0.1, 0.75, -0.94), Vector3(0, 0.85, 0.5).normalized()]


static func _basis(haft: Vector3, edge: Vector3) -> Basis:
	var w := haft.normalized()
	var y := -(edge - w * edge.dot(w)).normalized()
	return Basis(y.cross(-w), y, -w).orthonormalized()


## How far back the tool is: 0 on the wood, 1 right over the shoulder.
static func raised(u: float) -> float:
	return smoothstep(0.24, 0.62, u) * (1.0 - fall(u))


static func fall(u: float) -> float:
	return pow(clampf((u - 0.78) / 0.22, 0.0, 1.0), 1.9)


## u of the way round, hitting at (body space) with the surface facing out: [where the hand is, how the tool is held].
static func stroke(kind: String, u: float, at: Vector3, out: Vector3) -> Array:
	var chop := kind == "chop"
	var haft: Vector3
	if chop:
		var flat := Vector3(out.x, 0, out.z).normalized()
		haft = Vector3(flat.z, -0.06, -flat.x)
	else:
		haft = Vector3(0, 0.5, -0.86)
	var end := _basis(haft, -out if chop else Vector3(0, -0.86, -0.5))
	var size: Vector2 = HEAD[kind]
	var tip := end * Vector3(0, -size.y, -size.x)
	var bite := (-out if chop else Vector3(0, -0.86, -0.5)) * BITE
	var hand := at + bite - tip
	var up_hand := Vector3(0.24, 1.46, -0.16) if chop else Vector3(0.14, 1.66, -0.14)
	var up := _basis(Vector3(0.5, 0.36, 0.8), Vector3(0.45, 0.6, -0.55)) if chop else _basis(Vector3(0.14, 0.3, 0.95), Vector3(0, 0.95, -0.3))
	var half_hand := Vector3(0.42, 1.3, -0.42) if chop else Vector3(0.16, 1.5, -0.42)
	if u < 0.24:              # stuck, then rocked loose
		var loose := smoothstep(0.13, 0.24, u)
		var rock := sin(u * 70.0) * 0.05 * smoothstep(0.08, 0.13, u) * (1.0 - loose)
		var off := out * 0.09 * loose
		return [hand + off, Basis(end.x.normalized(), rock) * end]
	if u < 0.78:
		var r := smoothstep(0.24, 0.62, u)
		var from := hand + out * 0.09
		var via := (from + up_hand) * 0.5 + Vector3(0.05, 0.0, -0.08)
		return [_curve(from, via, up_hand, r), end.slerp(up, r)]
	var f := fall(u)
	return [_curve(up_hand, half_hand, hand, f), up.slerp(end, f)]


static func _curve(a: Vector3, b: Vector3, c: Vector3, t: float) -> Vector3:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


## Where the edge of the tool is, given how it is held.
static func edge(kind: String, held: Transform3D) -> Vector3:
	var size: Vector2 = HEAD[kind]
	return held * Vector3(0, -size.y, -size.x)
