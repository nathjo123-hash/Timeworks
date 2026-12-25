class_name Tales
extends RefCounted
## Stories told in linked steps, by the family and by villagers. Pure rules over a saved dictionary:
## tale id -> {step, start, by}. A finished tale has step == how many there are.


static func find(id: String) -> Dictionary:
	for t in StoryText.TALES:
		if t["id"] == id:
			return t
	return {}


static func family_tale(age: int) -> Dictionary:
	for t in StoryText.TALES:
		if t.get("family", false) and int(t["age"]) == age:
			return t
	return {}


static func begin(d: Dictionary, id: String, ctx: Dictionary, by := "") -> void:
	if not d.has(id):
		d[id] = {"step": 0, "start": 0, "by": by}
		_mark(d, id, ctx)


static func over(d: Dictionary, id: String) -> bool:
	return d.has(id) and int(d[id]["step"]) >= find(id)["steps"].size()


## The step you are on, or {} when it's over or not begun.
static func step(d: Dictionary, id: String) -> Dictionary:
	if not d.has(id) or over(d, id):
		return {}
	return find(id)["steps"][int(d[id]["step"])]


static func words(d: Dictionary, id: String) -> String:
	return step(d, id).get("say", find(id)["end"])


static func title(d: Dictionary, id: String) -> String:
	return "%s, part %d of %d" % [find(id)["title"], int(d[id]["step"]) + 1, find(id)["steps"].size()]


static func _quest(d: Dictionary, id: String) -> Dictionary:
	var q := step(d, id).duplicate()
	q["start"] = int(d[id]["start"])
	return q


static func ready(d: Dictionary, id: String, ctx: Dictionary) -> bool:
	return not step(d, id).is_empty() and Quests.is_done(_quest(d, id), ctx)


static func describe(d: Dictionary, id: String) -> String:
	return Quests.describe(_quest(d, id))


static func how_far(d: Dictionary, id: String, ctx: Dictionary) -> String:
	var q := _quest(d, id)
	return "%d / %d" % [clampi(Quests.progress(q, ctx), 0, int(q["amount"])), int(q["amount"])]


static func advance(d: Dictionary, id: String, ctx: Dictionary) -> void:
	d[id]["step"] = int(d[id]["step"]) + 1
	_mark(d, id, ctx)


## Hunts count from now. A building you have already made counts, since most of these are only wanted once.
static func _mark(d: Dictionary, id: String, ctx: Dictionary) -> void:
	var s := step(d, id)
	d[id]["start"] = int((ctx["kills"] as Dictionary).get(s["target"], 0)) if s.get("kind", "") == "hunt" else 0


## Village tales to show: those under way, and one new one at a time once somebody lives here to tell it.
static func open(d: Dictionary, age: int, names: Array, ctx: Dictionary) -> Array:
	var out := []
	var waiting := ""
	for t in StoryText.TALES:
		if t.get("family", false) or int(t["age"]) > age or over(d, t["id"]):
			continue
		if d.has(t["id"]):
			out.append(t["id"])
		elif waiting == "":
			waiting = t["id"]
	if out.is_empty() and waiting != "" and not names.is_empty():
		begin(d, waiting, ctx, names[absi(hash(waiting)) % names.size()])
		out.append(waiting)
	return out
