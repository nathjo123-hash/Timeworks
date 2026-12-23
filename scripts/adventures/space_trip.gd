class_name SpaceTrip
extends Node3D
## After you have been home: the rocket will carry you to the Moon. Seven things to build there, each paid
## for from your bag and the village chests, and the Moon goes on working while you are away.

const FUEL := {"rocket_fuel": 6}
const REACH := 5.0
const MODULES := {
	"solar": {"name": "Solar panels", "cost": {"silicon": 12, "light_alloy": 6, "copper_wire": 10}, "text": "Power for everything else here."},
	"habitat": {"name": "Habitat dome", "needs": ["solar"], "cost": {"light_alloy": 12, "glass": 12, "moonstone": 6}, "text": "Warm, bright and full of air. Rest here to be good as new."},
	"greenhouse": {"name": "Greenhouse", "needs": ["solar"], "cost": {"glass": 14, "moonstone": 10, "wheat": 10}, "text": "Carrots, corn and potatoes, grown on the Moon.",
		"makes": ["carrot", "corn", "potato"], "every": 70.0, "most": 40},
	"drill": {"name": "Moon drill", "needs": ["solar"], "cost": {"steel_plate": 14, "clockwork_gear": 4, "moonstone": 12}, "text": "Digs moonstone day and night, even when you're on Earth.",
		"makes": ["moonstone"], "every": 100.0, "most": 40},
	"rover_bay": {"name": "Rover garage", "needs": ["solar"], "cost": {"light_alloy": 10, "copper_wire": 14, "moonstone": 14}, "text": "A six-wheeled rover to cross the craters. Tap Drive."},
	"dish": {"name": "Star dish", "needs": ["habitat"], "cost": {"circuit_board": 6, "light_alloy": 8, "moonstone": 16}, "text": "Listens to the stars, and sells what it hears.",
		"makes": ["coin"], "every": 12.0, "most": 200},
	"beacon": {"name": "Moon beacon", "needs": ["habitat", "greenhouse", "drill", "rover_bay", "dish"], "cost": {"processor": 6, "rune_shard": 12, "moonstone": 30, "helium": 12},
		"text": "A light that can be seen from Earth. The last thing the first city on the Moon needs."},
}
const ORDER := ["solar", "habitat", "greenhouse", "drill", "rover_bay", "dish", "beacon"]

var main: Node3D
var _pick: ChoicePanel
var _asking := ""          # "rocket" or the module being looked at
var _rocket := {}


func _ready() -> void:
	_pick = ChoicePanel.new()
	main.hud.add_child(_pick)
	_pick.closed.connect(main.hud.close_panel)
	_pick.picked.connect(_picked)


func base() -> Dictionary:
	var a: Dictionary = main.state.adventure
	if not a.has("moon"):
		a["moon"] = {}
	return a["moon"]


func has(id: String) -> bool:
	return base().has(id)


## Can you fly yet? Only once the time machine has taken you home.
func open() -> bool:
	return main.been_home


## The rocket's own screen. Returns false when there is nothing to ask (it just launches).
func ask(rocket: Dictionary) -> bool:
	if not open():
		return false
	_rocket = rocket
	_asking = "rocket"
	var fuel := Cost.have(FUEL, main.inventory, main.state)
	_pick.show_choices("The rocket", [
		{"id": "fly", "name": "Fly to the Moon", "text": "Needs %s" % Cost.text(FUEL, main.inventory, main.state), "button": "Fly", "off": not fuel},
		{"id": "watch", "name": "Send one up", "text": "Stand back and watch it go", "button": "Launch"}])
	main.hud.open_panel(_pick)
	return true


func _picked(id: String) -> void:
	main.hud.close_panel()
	if _asking == "rocket":
		if id == "watch":
			main.launch_rocket(_rocket)
		elif id == "fly" and Cost.pay(FUEL, main.inventory, main.state):
			fly()
		return
	if id == "build":
		_build(_asking)


func fly() -> void:
	main.adventure.stable.get_off()
	main.audio.play("launch", 1.0, 0.0)
	main.rockets += 1
	var p: Vector3 = main.state.structure_position(_rocket)
	var m := Moon.new()
	m.trip = self
	main.go_to(m, {"pos": Vector3(p.x, p.y, p.z)})
	if not main.state.adventure.get("moon_seen", false):
		main.state.adventure["moon_seen"] = true
		main.hud.age_overlay.play("The Moon", "One small step for a time traveller. Your tribe is up there, on that little blue ball.")
		main.hud.guide.say("You weigh next to nothing here, so jump! Mine moon rock for moonstone, dig the frozen vents for helium, and build at the seven marked spots. Solar panels first.")


func target(at: Vector3) -> Dictionary:
	if not main.cave is Moon:
		return {}
	var m: Moon = main.cave
	if Gatherer._flat_dist(at, m.position) < 5.6:
		return {"type": "rocket", "pos": m.position + Vector3(0, m.plan.floor_at(0, 0), 0), "home": true, "label": "Go home", "name": "Rocket", "pull": 1.0}
	for id in ORDER:
		var p := m.site(id)
		if Gatherer._flat_dist(at, p) > REACH:
			continue
		var t := {"type": "moon_module", "pos": p, "module": id, "name": MODULES[id]["name"], "label": "Build", "pull": 1.5}
		if has(id):
			if id == "habitat":
				t["label"] = "Rest"
			elif MODULES[id].has("makes"):
				t["label"] = "Collect"
				t["name"] = "%s (%d ready)" % [MODULES[id]["name"], made(base()[id], id, main.state.clock)]
			else:
				t["label"] = "Look"
		return t
	return {}


## How many things a working module has waiting.
static func made(b: Dictionary, id: String, now: float) -> int:
	var m: Dictionary = MODULES[id]
	return clampi(int((now - float(b.get("t", now))) / float(m["every"])), 0, int(m["most"]))


## "" when it can be built now.
func problem(id: String) -> String:
	for n in MODULES[id].get("needs", []):
		if not has(n):
			return "Build the %s first" % str(MODULES[n]["name"]).to_lower()
	if not Cost.have(MODULES[id]["cost"], main.inventory, main.state):
		return "Not enough yet"
	return ""


func use(t: Dictionary) -> void:
	if t.has("home"):
		main.leave_cave()
		main.audio.play("launch", 0.8, 0.0)
		main.adventure.say("Splashdown! Well, nearly. You're back beside the launch pad")
		main.save_game()
		return
	var id: String = t["module"]
	if not has(id):
		_asking = id
		var why := problem(id)
		_pick.show_choices(MODULES[id]["name"], [{"id": "build", "name": MODULES[id]["text"], "button": "Build", "off": why != "",
			"text": "Needs %s.%s The rocket brings up what's in your village chests." % [Cost.text(MODULES[id]["cost"], main.inventory, main.state), " %s." % why if why != "" else ""]}])
		main.hud.open_panel(_pick)
		return
	if id == "habitat":
		main.vitals.health = Vitals.MAX
		main.vitals.food = maxf(main.vitals.food, 70.0)
		main.vitals.rest(30)
		main.audio.play("chime", 0.8)
		main.adventure.say("A hot meal and a rest. You feel good as new")
		return
	if not MODULES[id].has("makes"):
		main.adventure.say(MODULES[id]["text"], Color.WHITE)
		return
	var n := made(base()[id], id, main.state.clock)
	if n <= 0:
		main.adventure.say("Nothing yet. It keeps going while you're away", Color.WHITE)
		return
	var got := {}
	for k in n:
		var what: Array = MODULES[id]["makes"]
		var item: String = what[k % what.size()]
		got[item] = int(got.get(item, 0)) + 1
	if not main.inventory.fits(got):
		main.adventure.say("Your bag is full", Color.WHITE)
		return
	base()[id]["t"] = main.state.clock
	main.adventure.give(got)


func _build(id: String) -> void:
	if has(id) or problem(id) != "" or not Cost.pay(MODULES[id]["cost"], main.inventory, main.state):
		return
	base()[id] = {"t": main.state.clock}
	var m: Moon = main.cave
	m.refresh()
	main.audio.play("machine_done", 1.0, 0.0)
	PixelFx.play(main, "party", m.site(id) + Vector3(0, 3, 0), 6.0)
	main.skills.add_xp("crafting", 400)
	if id == "beacon":
		main.audio.play("age_up", 1.0, 0.0)
		main.hud.age_overlay.play("A city on the Moon", "From caves to craters. Tonight, back home, your tribe looks up and sees a light that wasn't there before.")
	else:
		main.adventure.say("%s built! %s" % [MODULES[id]["name"], MODULES[id]["text"]])
	main.save_game()
