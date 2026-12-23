class_name Look
extends RefCounted
## The player's chosen appearance: an index into each option list. Saved as "look".

const OPTIONS := {
	"skin": [
		["Light", Color(0.93, 0.76, 0.62)], ["Fair", Color(0.86, 0.65, 0.5)], ["Tan", Color(0.76, 0.55, 0.4)],
		["Olive", Color(0.64, 0.46, 0.32)], ["Brown", Color(0.5, 0.34, 0.23)], ["Dark", Color(0.36, 0.24, 0.16)],
	],
	"hair_style": [["Short", "short"], ["Long", "long"], ["Ponytail", "ponytail"], ["Mohawk", "mohawk"], ["Buzz cut", "buzz"], ["Bald", "bald"]],
	"hair": [
		["Black", Color(0.08, 0.06, 0.05)], ["Dark brown", Color(0.28, 0.17, 0.09)], ["Brown", Color(0.45, 0.29, 0.15)],
		["Auburn", Color(0.5, 0.2, 0.1)], ["Ginger", Color(0.8, 0.42, 0.15)], ["Blonde", Color(0.86, 0.72, 0.42)],
		["Grey", Color(0.6, 0.6, 0.6)], ["Blue", Color(0.2, 0.45, 0.85)], ["Pink", Color(0.9, 0.4, 0.65)],
	],
	"beard": [["None", "none"], ["Stubble", "stubble"], ["Beard", "beard"], ["Long beard", "long"]],
	"suit": [
		["Blue", Color(0.2, 0.34, 0.52)], ["Red", Color(0.6, 0.16, 0.14)], ["Green", Color(0.18, 0.42, 0.26)],
		["Purple", Color(0.38, 0.22, 0.52)], ["Black", Color(0.12, 0.12, 0.14)], ["Orange", Color(0.8, 0.42, 0.12)],
		["White", Color(0.85, 0.86, 0.88)],
	],
	"body": [["Broad", false], ["Slim", true]],
	"scarf": [
		["Red", Color(0.68, 0.13, 0.11)], ["Gold", Color(0.85, 0.6, 0.16)], ["Green", Color(0.2, 0.46, 0.28)], ["Purple", Color(0.45, 0.24, 0.6)],
		["White", Color(0.88, 0.87, 0.84)], ["Pink", Color(0.9, 0.45, 0.65)], ["None", Color.TRANSPARENT],
	],
	"glow": [
		["Cyan", Color(0.3, 0.9, 1.0)], ["Green", Color(0.35, 1.0, 0.45)], ["Pink", Color(1.0, 0.4, 0.8)],
		["Gold", Color(1.0, 0.8, 0.25)], ["Purple", Color(0.7, 0.45, 1.0)], ["Red", Color(1.0, 0.3, 0.25)],
	],
}
const ORDER := ["body", "skin", "hair_style", "hair", "beard", "suit", "scarf", "glow"]
const TITLES := {"skin": "Skin", "hair_style": "Hair", "hair": "Hair colour", "beard": "Beard", "suit": "Suit", "body": "Build", "scarf": "Scarf", "glow": "Glow"}
const DEFAULT := {"skin": 1, "hair_style": 0, "hair": 1, "beard": 0, "suit": 0, "body": 0, "scarf": 0, "glow": 0}


## A full, valid look from saved data (missing or bad values fall back to the default).
static func normalize(d) -> Dictionary:
	var out := DEFAULT.duplicate()
	if d is Dictionary:
		for k in ORDER:
			if d.has(k) and (d[k] is int or d[k] is float):
				out[k] = posmod(int(d[k]), OPTIONS[k].size())
	return out


static func step(look: Dictionary, key: String, by: int) -> Dictionary:
	var out := look.duplicate()
	out[key] = posmod(int(out[key]) + by, OPTIONS[key].size())
	return out


static func random(rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	for k in ORDER:
		out[k] = rng.randi_range(0, OPTIONS[k].size() - 1)
	return out


static func value_name(look: Dictionary, key: String) -> String:
	return OPTIONS[key][int(look[key])][0]


static func _v(look: Dictionary, key: String):
	return OPTIONS[key][int(look[key])][1]


## The body style for Humanoid.
static func to_style(look: Dictionary) -> Dictionary:
	var l := normalize(look)
	var suit: Color = _v(l, "suit")
	var style: Dictionary = Humanoid.PLAYER_STYLE.duplicate()
	style["skin"] = _v(l, "skin")
	style["hair"] = _v(l, "hair")
	style["hair_style"] = _v(l, "hair_style")
	style["beard"] = _v(l, "beard") != "none"
	style["beard_style"] = _v(l, "beard")
	style["top"] = suit
	style["sleeve"] = suit
	style["legs"] = suit.darkened(0.25)
	style["glow"] = _v(l, "glow")
	style["woman"] = _v(l, "body")
	style["scarf_colour"] = _v(l, "scarf")
	style["trim"] = Color(0.62, 0.65, 0.7)
	style["boots"] = Color(0.3, 0.2, 0.13)
	style["hero"] = true
	return style
