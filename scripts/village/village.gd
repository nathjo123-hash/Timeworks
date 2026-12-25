class_name Village
extends RefCounted
## Village rules: who lives here, when someone new arrives, food store, jobs, quests and tiers.

const RADIUS := 40.0
const TIERS := [[200, "Metropolis"], [150, "City"], [100, "Town"], [50, "Large village"], [30, "Village"], [0, "Camp"]]
const MIN_FOOD_FOR_ARRIVAL := 10
const MAX_JOB_LEVEL := 10
const XP_PER_LEVEL := 100

## Job -> the skill Nathan must reach level 5 in by hand first ("" = always open).
## Scholar is opened by research instead (Storytelling).
const JOBS := {"gatherer": "", "woodcutter": "woodcutting", "fisher": "fishing", "farmer": "farming", "cook": "cooking", "scholar": "", "smith": "smithing", "builder": "", "guard": "combat"}
const JOB_ORDER := ["", "gatherer", "woodcutter", "fisher", "farmer", "cook", "scholar", "smith", "builder", "guard"]
## Newcomers per morning: 1, plus 1 for every ARRIVAL_STEP people already here.
const ARRIVAL_STEP := 10
## From this age the tribe's own homes give newcomers somewhere to live, so you needn't make every bed.
const HOMES_COUNT_AGE := 2
## The first people each ask you for something before they settle in. After this many, newcomers just start work.
const WELCOMED_BY_HAND := 30
const UNLOCK_LEVEL := 5

## Questlines: each step asks for items; finishing the last step lets the villager work.
const QUESTS := {
	"elder": {"steps": [{"berries": 10}, {"cooked_fish": 5}], "intro": "I've led this tribe for many winters. Show me you can feed us.", "reward": {"wheat_seeds": 5}},
	"hunter": {"steps": [{"fishing_spear": 1}, {"raw_fish": 5}], "intro": "My spear broke in the river. Make me a new one and I'll fish for us.", "reward": {"flint": 6}},
	"crafter": {"steps": [{"log": 10}, {"flint": 5}], "intro": "Bring me wood and flint and I'll help build our camp.", "reward": {"stone": 6}},
	"welcome_berries": {"steps": [{"berries": 6}], "intro": "I walked a long way. Do you have something to eat?", "reward": {}},
	"welcome_logs": {"steps": [{"log": 5}], "intro": "Bring me some logs so I can mend my shelter.", "reward": {}},
	"welcome_fish": {"steps": [{"cooked_fish": 3}], "intro": "A warm meal would help me settle in.", "reward": {}},
	"welcome_fibre": {"steps": [{"fiber": 8}], "intro": "I need plant fibre to weave a sleeping mat.", "reward": {}},
}
const STORY_QUESTS := ["elder", "hunter", "crafter"]
const WELCOME_QUESTS := ["welcome_berries", "welcome_logs", "welcome_fish", "welcome_fibre"]

var villagers: Array = []
var last_arrival_day := -1
var _claims := {}        # prop key -> villager name


## 0 Camp, 1 Village, 2 Large village, 3 Town, 4 City, 5 Metropolis.
static func tier_index(count: int) -> int:
	for i in TIERS.size():
		if count >= TIERS[i][0]:
			return TIERS.size() - 1 - i
	return 0


static func tier_name(count: int) -> String:
	for t in TIERS:
		if count >= t[0]:
			return t[1]
	return "Camp"


static func totem(state: WorldState) -> Dictionary:
	for s in state.structures:
		if s["type"] == "totem":
			return s
	return {}


static func in_village(state: WorldState, p: Vector3) -> bool:
	var t := totem(state)
	return not t.is_empty() and Gatherer._flat_dist(state.structure_position(t), p) <= RADIUS


## Structures of a type inside the village. "chest" means every kind of storage.
static func structures_of(state: WorldState, type: String) -> Array:
	var out := []
	var t := totem(state)
	if t.is_empty():
		return out
	var middle := state.structure_position(t)
	for s in state.structures:
		if s["type"] != type and not (type == "chest" and BuildPieces.is_storage(s["type"])):
			continue
		if Gatherer._flat_dist(middle, state.structure_position(s)) <= RADIUS:
			out.append(s)
	return out


static func chest_inventory(s: Dictionary) -> Inventory:
	var inv := Inventory.new()
	inv.from_data(s.get("items", []))
	return inv


static func food_in_store(state: WorldState) -> int:
	var n := 0
	for c in structures_of(state, "chest"):
		for slot in c.get("items", []):
			if slot is Dictionary and ItemDB.get_item(str(slot.get("id", ""))).has("food"):
				n += int(slot.get("count", 0))
	return n


## Takes one food item from the village chests. Returns how filling it was (0 when none).
static func take_food(state: WorldState) -> float:
	for c in structures_of(state, "chest"):
		var inv := chest_inventory(c)
		for slot in inv.slots:
			if slot != null and ItemDB.get_item(slot["id"]).has("food"):
				var food: float = ItemDB.get_item(slot["id"])["food"]
				inv.remove(slot["id"], 1)
				c["items"] = inv.to_data()
				return food
	return 0.0


## Puts items into village chests. Returns how many did not fit.
static func deliver(state: WorldState, id: String, n: int) -> int:
	var left := n
	for c in structures_of(state, "chest"):
		if left == 0:
			break
		var inv := chest_inventory(c)
		left = inv.add(id, left)
		c["items"] = inv.to_data()
	return left


## Takes up to n of an item from village chests. Returns how many were taken.
static func take(state: WorldState, id: String, n: int) -> int:
	var got := 0
	for c in structures_of(state, "chest"):
		var inv := chest_inventory(c)
		var k := mini(n - got, inv.count(id))
		if k > 0:
			inv.remove(id, k)
			c["items"] = inv.to_data()
			got += k
		if got >= n:
			break
	return got


func can_arrive(state: WorldState, day: int) -> bool:
	return arrivals_today(state, day) > 0


## How many people there is room for: beds you made, plus the homes the tribe built (from HOMES_COUNT_AGE on).
static func room(state: WorldState, age := 1) -> int:
	var n := structures_of(state, "bed").size()
	if age >= HOMES_COUNT_AGE:
		n = maxi(n, Housing.total_capacity(Housing.homes(state)))
	return n


## How many people can arrive this morning: grows with the tribe, limited by free room and food.
func arrivals_today(state: WorldState, day: int, age := 1) -> int:
	if totem(state).is_empty() or day == last_arrival_day:
		return 0
	var free_beds := room(state, age) - villagers.size()
	var fed := food_in_store(state) / MIN_FOOD_FOR_ARRIVAL
	return maxi(0, mini(1 + villagers.size() / ARRIVAL_STEP, mini(free_beds, fed)))


static func job_unlocked(job: String, skills: Skills, research: Research = null) -> bool:
	if not JOBS.has(job):
		return false
	if research != null and not research.job_unlocked(job):
		return false
	if research == null and job == "scholar":
		return false
	var skill: String = JOBS[job]
	return skill == "" or skills.level(skill) >= UNLOCK_LEVEL


## Moves a villager to a new job. They keep their name and quests and half of their job experience.
static func retrain(v: Dictionary, job: String) -> void:
	if str(v.get("job", "")) == job:
		return
	# What they learned before isn't forgotten: go back to an old job and they pick it up where they left it.
	var known: Dictionary = v.get("known", {})
	known[str(v.get("job", ""))] = int(v.get("job_xp", 0))
	v["known"] = known
	v["job"] = job
	v["job_xp"] = maxi(int(v.get("job_xp", 0)) / 2, int(known.get(job, 0)))
	v["rank"] = rank(v)


## How many people do each job ("" = no job). People still waiting for something from you aren't counted.
func job_counts() -> Dictionary:
	var out := {}
	for j in JOB_ORDER:
		out[j] = 0
	for v in villagers:
		if can_work(v):
			out[v["job"]] = int(out.get(v["job"], 0)) + 1
	return out


## Moves one person from job `from` to job `to`: the least experienced, so nobody good is lost. Returns them, or {}.
func move_worker(from: String, to: String) -> Dictionary:
	var best := {}
	for v in villagers:
		if v["job"] == from and can_work(v) and (best.is_empty() or int(v["job_xp"]) < int(best["job_xp"])):
			best = v
	if not best.is_empty():
		retrain(best, to)
		release(best["name"])
	return best


static func job_level(v: Dictionary) -> int:
	return clampi(1 + int(v.get("job_xp", 0)) / XP_PER_LEVEL, 1, MAX_JOB_LEVEL)


## Specialists: "Expert" from level 5 and "Master" from level 10. They bring back more and carry more, and a
## Master teaches everyone else who does the same job.
const EXPERT := 5

static func rank(v: Dictionary) -> int:
	if str(v.get("job", "")) == "":
		return 0
	var l := job_level(v)
	return 2 if l >= MAX_JOB_LEVEL else (1 if l >= EXPERT else 0)


static func rank_name(v: Dictionary) -> String:
	return ["", "Expert ", "Master "][rank(v)]


## The chance of bringing back one more of whatever they were after.
static func knack(v: Dictionary) -> float:
	return [0.0, 0.25, 0.5][rank(v)]


## Jobs with a Master in the tribe.
var masters := {}


## Notes who has gone up a rank since last time: [[name, job, rank], ...].
func update_ranks() -> Array:
	var out := []
	masters.clear()
	for v in villagers:
		var r := rank(v)
		if r == 2:
			masters[v["job"]] = true
		if r > int(v.get("rank", r)):
			out.append([v["name"], v["job"], r])
		v["rank"] = r
	return out


## Job experience, doubled by a Master to learn from.
func learn(v: Dictionary, n: int) -> void:
	v["job_xp"] = int(v["job_xp"]) + n * (2 if masters.has(v["job"]) and rank(v) < 2 else 1)


## Each job level is 10% faster.
static func speed(v: Dictionary) -> float:
	return 1.0 + 0.1 * (job_level(v) - 1)


static func can_work(v: Dictionary) -> bool:
	var q: String = v.get("quest", "")
	return q == "" or int(v.get("quest_step", 0)) >= QUESTS[q]["steps"].size()


static func quest_needs(v: Dictionary) -> Dictionary:
	if can_work(v):
		return {}
	return QUESTS[v["quest"]]["steps"][int(v["quest_step"])]


func add_villager(name: String, pos: Vector3) -> Dictionary:
	var v := {
		"name": name, "job": "", "job_xp": 0, "food": 80.0, "happiness": 60.0,
		"quest": "", "quest_step": 0, "pos": [pos.x, pos.y, pos.z],
	}
	villagers.append(v)
	return v


## Hands in the current quest step's items if the bag has them all.
## What the reward leaves no room for goes in the village chests.
func hand_in(v: Dictionary, inv: Inventory, state: WorldState = null) -> bool:
	var needs := quest_needs(v)
	if needs.is_empty():
		return false
	for id in needs:
		if inv.count(id) < needs[id]:
			return false
	for id in needs:
		inv.remove(id, needs[id])
	v["quest_step"] = int(v["quest_step"]) + 1
	v["happiness"] = minf(100.0, float(v["happiness"]) + 10.0)
	if can_work(v):
		var reward: Dictionary = QUESTS[v["quest"]]["reward"]
		for id in reward:
			var left := inv.add(id, reward[id])
			if left > 0 and state != null:
				deliver(state, id, left)
	return true


func claim(key: String, who: String) -> bool:
	if _claims.has(key) and _claims[key] != who:
		return false
	_claims[key] = who
	return true


func release(who: String) -> void:
	for k in _claims.keys():
		if _claims[k] == who:
			_claims.erase(k)


func is_claimed(key: String) -> bool:
	return _claims.has(key)


func to_data() -> Dictionary:
	return {"villagers": villagers.duplicate(true), "last_arrival_day": last_arrival_day}


func from_data(d: Dictionary) -> void:
	villagers.clear()
	_claims.clear()
	last_arrival_day = int(d.get("last_arrival_day", -1))
	for v in d.get("villagers", []):
		if v is Dictionary and v.has("name"):
			var p = v.get("pos", [0.0, 0.0, 0.0])
			villagers.append({
				"name": str(v["name"]), "job": str(v.get("job", "")), "job_xp": int(v.get("job_xp", 0)),
				"food": float(v.get("food", 80.0)), "happiness": float(v.get("happiness", 60.0)),
				"quest": str(v.get("quest", "")), "quest_step": int(v.get("quest_step", 0)),
				"pos": p if p is Array and p.size() == 3 else [0.0, 0.0, 0.0],
				"known": v["known"].duplicate() if v.get("known") is Dictionary else {}, "rank": int(v.get("rank", 0)),
			})
