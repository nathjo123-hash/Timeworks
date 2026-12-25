class_name Perks
extends RefCounted
## At levels 10, 20, 30, 40 and 50 in a skill you choose one of its two perks. The same one can be taken again,
## and gets stronger each time. Kept in Skills.perks: skill -> ["a", "b", ...].

const EVERY := 10
const ALL := {
	"woodcutting": {"a": ["Big swing", "+20% chance of a second log"], "b": ["Keen edge", "+7% chance with every chop"]},
	"mining": {"a": ["Rich seam", "+20% chance of extra ore"], "b": ["Sure strike", "+7% chance with every blow"]},
	"fishing": {"a": ["Full net", "+25% chance of another fish"], "b": ["Steady hand", "An easier fight, and more rare fish"]},
	"farming": {"a": ["Green fingers", "+25% chance of a bigger harvest"], "b": ["Seed keeper", "+25% chance of a seed back"]},
	"cooking": {"a": ["Watchful cook", "You burn 25% less"], "b": ["Hearty meals", "What a good meal does lasts 25% longer"]},
	"combat": {"a": ["Strong arm", "+6% damage"], "b": ["Thick skin", "Hits hurt 5% less"]},
	"smithing": {"a": ["Hot forge", "Your workshops run 8% faster"], "b": ["Not a scrap wasted", "+12% chance of one more from each batch"]},
	"crafting": {"a": ["Spare parts", "+12% chance to make one more of things that stack"], "b": ["Quick study", "+20% Crafting XP"]},
	"arcana": {"a": ["Deep well", "+12 power"], "b": ["Quick mind", "Powers are ready 8% sooner"]},
}


## How many you have still to choose in a skill.
static func waiting(skills: Skills, skill: String) -> int:
	return maxi(0, skills.level(skill) / EVERY - (skills.perks.get(skill, []) as Array).size())


static func any(skills: Skills) -> int:
	var n := 0
	for s in ALL:
		n += waiting(skills, s)
	return n


static func rank(skills: Skills, skill: String, which: String) -> int:
	return (skills.perks.get(skill, []) as Array).count(which)


static func choose(skills: Skills, skill: String, which: String) -> bool:
	if waiting(skills, skill) <= 0 or not ALL.get(skill, {}).has(which):
		return false
	skills.perks[skill] = (skills.perks.get(skill, []) as Array) + [which]
	return true


## "Big swing ×2, Keen edge".
static func text(skills: Skills, skill: String) -> String:
	var out := []
	for w in ["a", "b"]:
		var n := rank(skills, skill, w)
		if n > 0:
			out.append(ALL[skill][w][0] + (" ×%d" % n if n > 1 else ""))
	return ", ".join(out)


static func clean(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for s in d:
			if ALL.has(str(s)) and d[s] is Array:
				out[str(s)] = (d[s] as Array).filter(func(w) -> bool: return w is String and w in ["a", "b"]).slice(0, Skills.MAX_LEVEL / EVERY)
	return out
