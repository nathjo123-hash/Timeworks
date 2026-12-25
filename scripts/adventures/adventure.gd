class_name Adventure
extends Node3D
## Everything that happens out in the world beyond gathering and building: great enemies, animals you tame
## and ride, raids on the village, pens, treasure islands and the Moon. Each part is its own small node; this
## one holds them, saves them (in WorldState.adventure) and passes the action button on to them.

var main: Node3D
var bosses: BossRing
var stable: Stable
var pens: Pens
var raids: Raids
var isles: Isles
var space: SpaceTrip
var story: Story
var travel: Travel
var depths: Depths


func _ready() -> void:
	bosses = BossRing.new()
	stable = Stable.new()
	pens = Pens.new()
	raids = Raids.new()
	isles = Isles.new()
	space = SpaceTrip.new()
	story = Story.new()
	travel = Travel.new()
	depths = Depths.new()
	for part in [bosses, stable, pens, raids, isles, space, story, travel, depths]:
		part.main = main
		add_child(part)
	main.tribe.raids = raids


## Saved facts, by name.
func data() -> Dictionary:
	return main.state.adventure


func say(text: String, c := Color(1.0, 0.85, 0.4)) -> void:
	main.hud.toasts.show_text(text, c)


## The nearest thing here you can use, or the one the gatherer found if that is nearer.
func better(found: Dictionary) -> Dictionary:
	var at: Vector3 = main.player.global_position
	var best := found
	var near := Gatherer._flat_dist(at, found["pos"]) if not found.is_empty() else INF
	for part in [stable, pens, isles, space, story, depths]:
		var t: Dictionary = part.target(at)
		if t.is_empty():
			continue
		var d := Gatherer._flat_dist(at, t["pos"]) - float(t.get("pull", 0.0))
		if d < near:
			near = d
			best = t
			best["kind"] = "adventure"
			best["part"] = part
	return best


func use(t: Dictionary) -> void:
	main.player.face_point(t["pos"])
	t["part"].use(t)
	main._refresh_target()


func places(all := true) -> Array:
	var out: Array = bosses.places() if all else bosses.nearest()
	out.append_array(raids.places())
	out.append_array(isles.places() if all else isles.places().slice(0, 1))
	out.append_array(story.places(all))
	if all:
		out.append_array(travel.places())
		out.append_array(depths.places())
	else:
		out.append_array(depths.places().slice(0, 1))
	return out


## Puts things in the bag, and says so. What doesn't fit is put down in a chest by your feet.
func give(items: Dictionary, why := "") -> void:
	var got := []
	var over := Inventory.new()
	for id in items:
		var left: int = main.inventory.add(id, int(items[id]))
		if left > 0:
			over.add(id, left)
		got.append("+%d %s" % [int(items[id]), ItemDB.item_name(id)])
	say("%s%s" % [why + " " if why != "" else "", ", ".join(got)])
	if over.to_data().any(func(s) -> bool: return s != null):
		var p: Vector3 = main.player.global_position + main.player.facing() * 1.6
		if main.cave != null:
			return
		p.y = main.chunks.ground_height(p.x, p.z)
		var chest: Dictionary = main.state.add_structure("chest", p, 0.0)
		chest["items"] = over.to_data()
		main.structures.add(chest)
		say("Your bag is full, so the rest is in a chest beside you")
