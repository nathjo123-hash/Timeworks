class_name Story
extends Node3D
## Keeps the story moving: what the power core says next, the pages and ruins out in the world, the clues, the
## family member who helps in each age, their tales, Silas Crane, and how it all ends. Saved in
## WorldState.adventure["story"]. The words are in StoryText.

const SEE := 90.0
const REACH := 2.8
const PAGE_KEY := "page"

var main: Node3D
var _queue: Array = []        # things the power core still has to say
var _quiet := 0.0
var _t := 0.0
var _shown := {}              # "page:3" -> Node3D
var _spots := {}              # "page:3" -> Vector3
var family: Bystander = null
var rival: Bystander = null


func data() -> Dictionary:
	var a: Dictionary = main.state.adventure
	if not a.get("story") is Dictionary:
		a["story"] = {}
	var d: Dictionary = a["story"]
	for k in ["said", "tales", "met", "rival"]:
		if not d.get(k) is Dictionary:
			d[k] = {}
	for k in ["pages", "ruins", "clues", "endings"]:
		if not d.get(k) is Array:
			d[k] = []
	return d


## A world from before the story, or one that moved on without it, has already earned some of the clues.
func _catch_up() -> void:
	for c in StoryText.CLUES:
		var from: Array = c.get("from", "beat:1:start").split(":")
		var had: bool = (from[0] == "beat" and main.age > int(from[1])) or (from[0] == "boss" and main.state.beaten.has(from[1]))
		if had and not data()["clues"].has(c["id"]):
			data()["clues"].append(c["id"])


func _ready() -> void:
	_catch_up()


# --- what the power core says ---

## Says something as soon as the power core has finished whatever it is saying now.
func later(text: String) -> void:
	_queue.append(text)


func beat(age: int, moment: String) -> void:
	var k := "%d:%s" % [age, moment]
	if data()["said"].has(k):
		return
	data()["said"][k] = true
	later(StoryText.CHAPTERS[age - 1]["beats"][moment])
	found("beat:" + k)


func has_said(age: int, moment: String) -> bool:
	return data()["said"].has("%d:%s" % [age, moment])


## Which moments of this age have come round, from how far its machine part has got.
static func due(age: int, researched: bool, step: int, whole: bool) -> Array:
	var out := ["start"]
	if researched or step > 0:
		out.append("learned")
	if step > 0:
		out.append("half")
	if whole:
		out.append("done")
	return out


func _check_beats() -> void:
	var part := Ages.part_for(main.age)
	var tm: Dictionary = main.time_machine()
	# Early on there is enough to learn already: the story waits until the first few goals are done.
	if main.age == 1 and main.guide.index < 4:
		return
	for m in due(main.age, main.research.part_unlocked(part), Ages.part_step(tm, part), Ages.part_complete(tm, part)):
		if not has_said(main.age, m):
			beat(main.age, m)
			return   # one at a time


# --- clues ---

## Something was found or done: "page:3", "ruin:0", "boss:dragon". Turns up the clue that goes with it.
func found(what: String) -> void:
	for c in StoryText.CLUES:
		if c.get("from", "beat:1:start") == what and not data()["clues"].has(c["id"]):
			data()["clues"].append(c["id"])
			main.hud.toasts.show_text("A clue: %d of %d. See your Journal in the menu" % [data()["clues"].size(), StoryText.CLUES.size()], Color(0.75, 0.9, 1.0))
			if solved():
				later("That's all of it. I understand now. Look in your Journal.")


func solved() -> bool:
	return data()["clues"].size() >= StoryText.CLUES.size()


# --- pages and ruins ---

## Where everything lies: decided from the world's seed, further out each time, on dry open land.
func spot(kind: String, i: int) -> Vector3:
	var k := "%s:%d" % [kind, i]
	if not _spots.has(k):
		_spots[k] = place(main.gen, kind, i)
	return _spots[k]


static func place(gen: WorldGen, kind: String, i: int) -> Vector3:
	var far := 70.0 + i * 62.0 if kind == PAGE_KEY else 150.0 + i * 130.0
	var turn := fposmod(float(gen.world_seed % 6283) / 1000.0 + i * 2.4 + (0.0 if kind == PAGE_KEY else 1.1), TAU)
	for n in 160:
		var a := turn + n * 0.37
		var r := far + (n % 9) * 9.0 + float(n / 9) * 4.0
		var x := cos(a) * r
		var z := sin(a) * r
		var h := gen.height(x, z)
		if h < WorldGen.SEA_LEVEL + 0.9:
			continue
		var wide := 1.5 if kind == PAGE_KEY else 5.0
		var ok := true
		for c in [Vector2(wide, 0), Vector2(-wide, 0), Vector2(0, wide), Vector2(0, -wide)]:
			var hc := gen.height(x + c.x, z + c.y)
			if absf(hc - h) > (0.7 if kind == PAGE_KEY else 1.6) or hc < WorldGen.SEA_LEVEL + 0.4:
				ok = false
		if ok:
			return Vector3(x, h, z)
	return Vector3(cos(turn) * far, maxf(gen.height(cos(turn) * far, sin(turn) * far), 0.5), sin(turn) * far)


func next_page() -> int:
	for i in StoryText.PAGES.size():
		if not data()["pages"].has(i):
			return i
	return -1


## The core can feel the next page from the Bronze Age on, a few for each age. Ruins show once the map has them.
func pages_open() -> int:
	return mini(StoryText.PAGES.size(), 1 + maxi(0, main.age - 1) * 2)


func places(all := true) -> Array:
	var out := []
	var n := next_page()
	if n >= 0 and n < pages_open() and main.age > 1:
		out.append({"kind": "page", "pos": spot(PAGE_KEY, n)})
	if all:
		for i in StoryText.RUINS.size():
			if ruin_open(i) and not data()["ruins"].has(i):
				out.append({"kind": "old_ruin", "pos": spot("ruin", i)})
	if rival != null:
		out.append({"kind": "rival", "pos": rival.position})
	return out


func ruin_open(i: int) -> bool:
	return main.age >= 3 + i


func _show_places() -> void:
	var at: Vector3 = main.player.global_position
	for q in [[PAGE_KEY, StoryText.PAGES.size()], ["ruin", StoryText.RUINS.size()]]:
		for i in q[1]:
			var k := "%s:%d" % [q[0], i]
			var there: bool = q[0] == "ruin" or not data()["pages"].has(i)
			var near := there and Gatherer._flat_dist(at, spot(q[0], i)) < SEE
			if near and not _shown.has(k):
				_shown[k] = StoryProps.page() if q[0] == PAGE_KEY else StoryProps.ruin(i)
				var p := spot(q[0], i)
				if q[0] == "ruin":
					main._clear_ground(Rect2(p.x - 5.0, p.z - 5.0, 10.0, 10.0))
				_shown[k].position = Vector3(p.x, main.chunks.ground_height(p.x, p.z), p.z)
				add_child(_shown[k])
			elif not near and _shown.has(k):
				_shown[k].queue_free()
				_shown.erase(k)


# --- people ---

## This age's member of the family stands near the totem.
func _place_family() -> void:
	var totem := Village.totem(main.state)
	if totem.is_empty():
		return
	var who: Dictionary = StoryText.FAMILY[main.age - 1]
	if family != null and family.who == who["name"]:
		return
	if family != null:
		family.queue_free()
	var at: Vector3 = main.state.structure_position(totem) + Vector3(2.6, 0, 1.8)
	family = Bystander.new()
	family.dress(who["name"], _family_look(who, main.age))
	family.mark = "!" if not data()["met"].has(str(main.age)) else ""
	add_child(family)
	family.position = _stand(at)
	family.main = main


## All of them share Ada's red hair and green scarf.
static func _family_look(who: Dictionary, age: int) -> Dictionary:
	var st := Humanoid.villager_style(who["name"], Color(0.24, 0.42, 0.34), age)
	st.merge({"hair": Color(0.68, 0.27, 0.12), "skin": Color(0.9, 0.72, 0.57), "hands": Color(0.9, 0.72, 0.57), "eyes": Color(0.26, 0.45, 0.24), "woman": who["woman"], "old": false,
		"hair_style": "long" if who["woman"] else "short", "beard": not who["woman"], "hat": "", "hood": false, "scarf": true, "scarf_colour": Color(0.2, 0.5, 0.36)}, true)
	return st


## A dry spot nobody has built on, near where it is wanted.
func _stand(at: Vector3) -> Vector3:
	for r in [0.0, 1.6, 3.2, 4.8, 7.0]:
		for k in 8:
			var p: Vector3 = at + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * r
			var ok: bool = main.chunks.ground_height(p.x, p.z) > WorldGen.SEA_LEVEL + 0.2
			for s in main.state.structures:
				if ok and BuildGrid.footprint(s["type"], main.state.structure_position(s), float(s.get("rot", 0.0))).grow(0.5).has_point(Vector2(p.x, p.z)) and not BuildPieces.is_floor(s["type"]) and not BuildPieces.is_path(s["type"]):
					ok = false
			if ok:
				return Vector3(p.x, main.chunks.ground_height(p.x, p.z), p.z)
	return Vector3(at.x, main.chunks.ground_height(at.x, at.z), at.z)


func talk_family() -> void:
	var a := str(main.age)
	var who: Dictionary = StoryText.FAMILY[main.age - 1]
	family.mark = ""
	family.wave()
	var first: bool = not data()["met"].has(a)
	data()["met"][a] = true
	found("family:%d" % main.age if main.age < 5 else "family:5")
	var t := Tales.family_tale(main.age)
	Tales.begin(data()["tales"], t["id"], main.quest_ctx())
	var list := [{"id": "hello", "name": "\"%s\"" % (who["hello"] if first or Tales.over(data()["tales"], t["id"]) else Tales.words(data()["tales"], t["id"])), "text": "", "plain": true}]
	if not Tales.over(data()["tales"], t["id"]):
		if first:
			list.append({"id": "", "name": "\"%s\"" % Tales.words(data()["tales"], t["id"]), "text": "", "plain": true})
		list.append(_tale_choice(t["id"]))
	else:
		list.append({"id": "", "name": "\"%s\"" % t["end"], "text": "", "plain": true})
	_ask(who["name"], list, func(id: String) -> void: claim(id))


func _tale_choice(id: String) -> Dictionary:
	var ctx: Dictionary = main.quest_ctx()
	var d: Dictionary = data()["tales"]
	return {"id": id, "name": Tales.title(d, id), "text": "%s   ·   %s   ·   Reward: %s" % [Tales.describe(d, id), Tales.how_far(d, id, ctx), AdRewards.text(Tales.step(d, id)["reward"])],
		"button": "Done!", "off": not Tales.ready(d, id, ctx)}


## Village tales on offer: those already begun, and the next one for this age, told by someone who lives here.
func village_tales() -> Array:
	var names: Array = main.tribe.village.villagers.map(func(v) -> String: return v["name"])
	return Tales.open(data()["tales"], main.age, names, main.quest_ctx())


## Hands in the step of a tale you've finished.
func claim(id: String) -> bool:
	var d: Dictionary = data()["tales"]
	var step := Tales.step(d, id)
	if step.is_empty() or not Tales.ready(d, id, main.quest_ctx()):
		main.hud.toasts.show_text("Not done yet")
		return false
	if step["kind"] == "fetch" and not Cost.pay({step["target"]: int(step["amount"])}, main.inventory, main.state):
		return false
	main.adventure.give(step["reward"], "Thank you!")
	main.audio.play("coin", 0.9)
	Tales.advance(d, id, main.quest_ctx())
	if Tales.over(d, id):
		later("\"%s\"" % Tales.find(id)["end"])
		main.audio.play("level_up", 0.8, 0.0)
		main.hud.toasts.show_text("%s: the end" % Tales.find(id)["title"], Color(1.0, 0.85, 0.4))
	else:
		later("\"%s\"" % Tales.words(d, id))
	main.save_game()
	return true


# --- Silas Crane ---

## Which visit is due now, or -1. He comes once in each of his ages, once the part there is under way.
func rival_due() -> int:
	for i in StoryText.RIVAL.size():
		if int(StoryText.RIVAL[i]["age"]) == main.age and not data()["rival"].has(str(i)):
			var tm: Dictionary = main.time_machine()
			if Ages.part_step(tm, Ages.part_for(main.age)) > 0:
				return i
	return -1


func trust() -> int:
	var n := 0
	for k in data()["rival"]:
		n += int(data()["rival"][k])
	return n


func _place_rival() -> void:
	var i := rival_due()
	if i < 0 or main.time_machine().is_empty():
		if rival != null:
			rival.queue_free()
			rival = null
		return
	if rival != null:
		return
	rival = Bystander.new()
	var st := Humanoid.villager_style("Silas Crane", Color(0.36, 0.1, 0.16), 6)
	st.merge({"skin": Color(0.88, 0.72, 0.6), "hands": Color(0.1, 0.1, 0.12), "hair": Color(0.12, 0.11, 0.12), "hair_style": "short", "beard": true, "beard_style": "stubble", "old": false, "woman": false,
		"vest": Color(0.36, 0.1, 0.16), "arms": "long", "legs": Color(0.13, 0.13, 0.16), "boots": Color(0.06, 0.06, 0.07), "hat": "felt", "hat_colour": Color(0.1, 0.1, 0.12), "scarf": false, "tall": 1.06, "build": 0.94}, true)
	st.erase("skirt")
	st.erase("hem")
	rival.dress("Silas Crane", st)
	rival.mark = "?"
	rival.main = main
	add_child(rival)
	rival.position = _stand(main.state.structure_position(main.time_machine()) + Vector3(-4.5, 0, 3.0))
	main.hud.toasts.show_text("A stranger is looking at your time machine", Color(0.9, 0.7, 1.0))
	main.audio.play("chime", 0.7, 0.0)


func talk_rival() -> void:
	var i := rival_due()
	if i < 0:
		return
	var r: Dictionary = StoryText.RIVAL[i]
	if int(r["age"]) == 9:
		if trust() >= 2:
			_ask("Silas Crane", [{"id": "take", "name": "\"%s\"" % StoryText.RIVAL_FRIEND, "text": "He holds out a case of parts", "button": "Take it"}], func(_id: String) -> void: _settle_rival(i, 1, {"processor": 4, "light_alloy": 8, "coin": 600}))
		else:
			_ask("Silas Crane", [{"id": "fight", "name": "\"%s\"" % StoryText.RIVAL_FOE, "text": "His machines step out from behind the trees", "button": "Fight"}], func(_id: String) -> void:
				_call_hands(4)
				_settle_rival(i, 0, {})
				later(StoryText.RIVAL_BEATEN)
				main.adventure.give({"processor": 2, "light_alloy": 4}, "He drops his case."))
		return
	var need: Dictionary = r["want"]
	var short: bool = need.keys().any(func(id: String) -> bool: return main.inventory.count(id) < int(need[id]))
	_ask("Silas Crane", [
		{"id": "hear", "name": "\"%s\"" % r["say"], "text": "", "plain": true},
		{"id": "yes", "name": "Give him %s" % AdRewards.text(need), "text": "He'll pay %s%s" % [AdRewards.text(r["pay"]), "   ·   You haven't got enough yet" if short else ""], "button": "Deal", "off": short},
		{"id": "no", "name": "Send him away", "text": "He won't like it, and he doesn't travel alone", "button": "No"}],
		func(id: String) -> void:
			if id == "yes":
				for item in need:
					main.inventory.remove(item, int(need[item]))
				_settle_rival(i, 1, r["pay"])
				later("\"%s\"" % r["yes"])
			elif id == "no":
				later("\"%s\"" % r["no"])
				_settle_rival(i, 0, {})
				_call_hands(2 + i))


func _settle_rival(i: int, kind: int, pay: Dictionary) -> void:
	data()["rival"][str(i)] = kind
	if not pay.is_empty():
		main.adventure.give(pay, "Silas:")
	if rival != null:
		PixelFx.play(main, "poof", rival.position + Vector3(0, 0.3, 0), 2.4)
		rival.queue_free()
		rival = null
	main.save_game()


## The people he pays to be unpleasant.
func _call_hands(n: int) -> void:
	var type := Raids.who(main.age)
	var at: Vector3 = main.player.global_position
	for k in n:
		var a := k * TAU / n + 0.4
		var p := at + Vector3(cos(a), 0, sin(a)) * 11.0
		if main.chunks.ground_height(p.x, p.z) > WorldGen.SEA_LEVEL:
			var c: Creature = main.creatures.spawn("bandit" if type == "bandit" else type, p)
			c.mode = "chase"


# --- using things ---

func target(at: Vector3) -> Dictionary:
	if main.cave != null:
		return {}
	var best := {}
	var near := REACH
	for q in [["family", family], ["rival", rival]]:
		if q[1] != null and is_instance_valid(q[1]):
			var d := Gatherer._flat_dist(at, q[1].position)
			if d < near:
				near = d
				best = {"type": q[0], "pos": q[1].position, "label": "Talk", "name": q[1].who, "pull": 0.4}
	for k in _shown:
		var i := int(k.split(":")[1])
		var page: bool = k.begins_with(PAGE_KEY)
		var d := Gatherer._flat_dist(at, _shown[k].position)
		if d < (near if page else maxf(near, 0.0)):
			near = d
			best = {"type": "page" if page else "old_ruin", "index": i, "pos": _shown[k].position + Vector3(0, 0, 0 if page else 1.2),
				"label": "Read", "name": "A page in old ink" if page else StoryText.RUINS[i]["name"]}
	return best


func use(t: Dictionary) -> void:
	match t["type"]:
		"family":
			talk_family()
		"rival":
			talk_rival()
		"page":
			read_page(int(t["index"]))
		"old_ruin":
			read_ruin(int(t["index"]))


## Pages are read in order, whichever you find first: the wind has shuffled them, not Ada.
func read_page(at_spot: int) -> void:
	var i := at_spot
	if data()["pages"].has(i):
		return
	data()["pages"].append(i)
	var k := "%s:%d" % [PAGE_KEY, i]
	if _shown.has(k):
		_shown[k].queue_free()
		_shown.erase(k)
	main.audio.play("pick", 0.9)
	main.player.gesture("use")
	main.skills.add_xp("arcana", 40 + 15 * i)
	var p: Dictionary = StoryText.PAGES[i]
	_ask("From Ada's journal", [{"id": "", "name": p["title"], "text": p["text"], "plain": true}, {"id": "", "name": "%d of %d pages found" % [data()["pages"].size(), StoryText.PAGES.size()], "text": "They're kept in your Journal, in the menu", "plain": true}])
	found("page:%d" % i)
	if data()["pages"].size() == StoryText.PAGES.size():
		main.adventure.give({"rune_shard": 20, "ember_shard": 20}, "Ada's last gift:")
	main.save_game()


func read_ruin(i: int) -> void:
	var r: Dictionary = StoryText.RUINS[i]
	var first: bool = not data()["ruins"].has(i)
	if first:
		data()["ruins"].append(i)
		main.audio.play("glow", 1.0, 0.0)
		PowerFx.motes(main, main.player.global_position, Color(0.65, 0.5, 1.0), 40, 1.6, 3.0)
	_ask(r["name"], [{"id": "", "name": "Carved in the stone", "text": r["text"], "plain": true}])
	if first:
		main.skills.add_xp("arcana", 150 + 60 * i)
		main.adventure.give({"rune_shard": 3 + i * 2}, "Loose among the stones:")
		found("ruin:%d" % i)
		main.save_game()


# --- great enemies ---

func boss_beaten(id: String) -> void:
	later(StoryText.BOSSES[id]["after"])
	found("boss:" + id)


# --- endings ---

func ask_ending() -> void:
	_ask("The machine is whole", [
		{"id": "home", "name": "Go home", "text": "Back to the evening you left. You can still come back and build.", "button": "Go"},
		{"id": "stay", "name": "Stay with your tribe", "text": "This is home now. The machine will always be there if you change your mind.", "button": "Stay"}],
		func(id: String) -> void: ending(id))


func ending(id: String) -> void:
	if not data()["endings"].has(id):
		data()["endings"].append(id)
	main.been_home = true
	main.audio.play("age_up", 1.0, 0.0)
	var film := StoryCards.new()
	main.hud.add_child(film)
	film.play(StoryText.ENDINGS[id], StoryText.ENDING_NAME[id])
	main.hud.blocked = true
	film.finished.connect(func() -> void:
		main.hud.blocked = false
		later(StoryText.AFTER))
	main.save_game()


# --- shared ---

## A panel of words, some with buttons. done gets the id of the button pressed.
func _ask(title: String, list: Array, done := Callable()) -> void:
	var panel := ChoicePanel.new()
	main.hud.add_child(panel)
	var shut := func() -> void:
		main.hud.close_panel()
		panel.queue_free()
	panel.closed.connect(shut)
	panel.picked.connect(func(id: String) -> void:
		shut.call()
		if done.is_valid():
			done.call(id))
	panel.show_choices(title, list)
	main.hud.open_panel(panel)


func _process(delta: float) -> void:
	_quiet = 0.0 if main.hud.guide.is_open() or main.hud.blocked or main.hud.age_overlay.visible else _quiet + delta
	if not _queue.is_empty() and _quiet > 1.2:
		main.hud.guide.say(_queue.pop_front())
		_quiet = 0.0
	_t += delta
	if _t < 1.0:
		return
	_t = 0.0
	if main.cave != null:
		return
	_check_beats()
	_show_places()
	_place_family()
	_place_rival()
