class_name HumanoidFoe
extends Node3D
## A two-legged enemy (bandit or troll) built on the player's body. It answers to the same calls
## as CreatureModel: windup, lunge() and animate(delta, speed).

const LOOKS := {
	"bandit": {"scale": 1.0, "held": "wooden_club",
		"style": {"skin": Color(0.7, 0.52, 0.4), "hair": Color(0.12, 0.1, 0.09), "hair_style": "mohawk", "beard": true,
			"beard_style": "stubble", "top": Color(0.32, 0.2, 0.17), "sleeve": Color(0.26, 0.17, 0.14),
			"legs": Color(0.22, 0.2, 0.17), "boots": Color(0.12, 0.1, 0.09), "hands": Color(0.2, 0.15, 0.12),
			"belt": Color(0.5, 0.2, 0.15), "outfit": "medieval", "hood": true, "skirt": Color(0.26, 0.17, 0.14), "eyes": Color(0.3, 0.2, 0.1), "pack": false}},
	"troll": {"scale": 1.55, "held": "stone_club",
		"style": {"skin": Color(0.42, 0.52, 0.38), "hair": Color(0.2, 0.22, 0.15), "hair_style": "bald", "beard": false,
			"top": Color(0.38, 0.33, 0.25), "sleeve": Color(0.42, 0.52, 0.38), "legs": Color(0.3, 0.26, 0.2),
			"boots": Color(0.38, 0.47, 0.34), "hands": Color(0.42, 0.52, 0.38), "belt": Color(0.2, 0.15, 0.1),
			"tusks": true, "build": 1.38, "skirt": Color(0.4, 0.3, 0.2), "cloth": MeshKit.FUR, "outfit": "furs", "eyes": Color(0.9, 0.45, 0.1), "pack": false}},
	"raider": {"scale": 1.04, "held": "steel_sword",
		"style": {"skin": Color(0.78, 0.6, 0.46), "hair": Color(0.18, 0.12, 0.08), "hair_style": "long", "beard": true, "beard_style": "full", "hat": "horns", "top": Color(0.42, 0.13, 0.12), "sleeve": Color(0.25, 0.2, 0.18),
			"legs": Color(0.2, 0.17, 0.16), "boots": Color(0.14, 0.1, 0.08), "hands": Color(0.3, 0.2, 0.14), "belt": Color(0.6, 0.45, 0.2), "cloth": MeshKit.CLOTH, "build": 1.12, "pack": false}},
	"rogue_bot": {"scale": 1.0, "held": "",
		"style": {"skin": Color(0.55, 0.57, 0.62), "hair": Color(0.2, 0.2, 0.2), "top": Color(0.55, 0.57, 0.62), "belt": Color(0.2, 0.2, 0.2), "boots": Color(0.2, 0.2, 0.2), "rock": true, "metal": true,
			"glow": Color(1.0, 0.2, 0.15), "pack": false}},
	"minotaur": {"scale": 2.2, "held": "bull_hammer",
		"style": {"skin": Color(0.42, 0.26, 0.17), "hair": Color(0.15, 0.09, 0.06), "hair_style": "bald", "beard": false, "bull": true, "top": Color(0.42, 0.26, 0.17), "sleeve": Color(0.42, 0.26, 0.17),
			"legs": Color(0.3, 0.18, 0.12), "boots": Color(0.1, 0.07, 0.06), "hands": Color(0.36, 0.22, 0.15), "belt": Color(0.8, 0.55, 0.25), "skirt": Color(0.75, 0.5, 0.22), "cloth": MeshKit.FUR, "build": 1.45, "pack": false}},
	"clock_knight": {"scale": 1.95, "held": "steel_sword",
		"style": {"skin": Color(0.78, 0.6, 0.3), "hair": Color(0.6, 0.45, 0.2), "hair_style": "bald", "beard": false, "helm": true, "top": Color(0.72, 0.56, 0.3), "sleeve": Color(0.45, 0.38, 0.28),
			"legs": Color(0.45, 0.38, 0.28), "boots": Color(0.6, 0.45, 0.22), "hands": Color(0.6, 0.46, 0.24), "belt": Color(0.3, 0.24, 0.18), "cloth": MeshKit.METAL, "build": 1.25,
			"glow": Color(1.0, 0.75, 0.3), "trim": Color(0.85, 0.68, 0.36), "pack": false}},
	"steam_brute": {"scale": 2.1, "held": "",
		"style": {"skin": Color(0.5, 0.34, 0.25), "hair": Color(0.2, 0.2, 0.2), "top": Color(0.5, 0.34, 0.25), "belt": Color(0.2, 0.2, 0.2), "boots": Color(0.2, 0.2, 0.2), "rock": true, "metal": true,
			"glow": Color(1.0, 0.5, 0.15), "pack": false}},
	"tesla_titan": {"scale": 2.2, "held": "",
		"style": {"skin": Color(0.45, 0.5, 0.6), "hair": Color(0.2, 0.2, 0.2), "top": Color(0.45, 0.5, 0.6), "belt": Color(0.2, 0.2, 0.2), "boots": Color(0.2, 0.2, 0.2), "rock": true, "metal": true, "coils": true,
			"glow": Color(0.35, 0.8, 1.0), "pack": false}},
	"time_warden": {"scale": 2.0, "held": "storm_spear",
		"style": {"skin": Color(0.12, 0.09, 0.2), "hair": Color(0.8, 0.8, 0.95), "hair_style": "long", "beard": true, "beard_style": "long", "hat": "crown", "eyes": Color(0.8, 0.4, 1.0), "top": Color(0.24, 0.16, 0.4),
			"sleeve": Color(0.3, 0.2, 0.48), "legs": Color(0.15, 0.1, 0.25), "boots": Color(0.1, 0.07, 0.16), "hands": Color(0.12, 0.09, 0.2), "belt": Color(0.9, 0.7, 0.3), "skirt": Color(0.24, 0.16, 0.4),
			"hem": 1.0, "accent": Color(0.85, 0.65, 0.3), "glow": Color(0.8, 0.45, 1.0), "trim": Color(0.4, 0.28, 0.6), "build": 1.15, "pack": false}},
	"stone_golem": {"scale": 1.8, "held": "",
		"style": {"skin": Color(0.5, 0.5, 0.53), "hair": Color(0.4, 0.4, 0.43), "hair_style": "bald", "beard": false,
			"top": Color(0.45, 0.45, 0.48), "sleeve": Color(0.5, 0.5, 0.53), "legs": Color(0.4, 0.4, 0.43),
			"boots": Color(0.33, 0.33, 0.36), "hands": Color(0.5, 0.5, 0.53), "belt": Color(0.3, 0.3, 0.33),
			"glow": Color(0.65, 0.4, 1.0), "rock": true, "pack": false}},
}

var windup := false
var dead := 0.0
var look := 0.0
var type := ""
var _h: Humanoid


static func handles(t: String) -> bool:
	return LOOKS.has(t)


func _init(t: String) -> void:
	type = t
	name = "Model"
	var look: Dictionary = LOOKS[t]
	var style: Dictionary = Humanoid.PLAYER_STYLE.duplicate()
	style.merge(look["style"], true)
	if not look["style"].has("glow"):
		style.erase("glow")
		style.erase("trim")
	_h = Humanoid.new(style)
	_h.set_held(look["held"])
	var k: float = look["scale"]
	scale = Vector3(k, k, k)
	add_child(_h)


func lunge() -> void:
	_h.swing()


func flinch() -> void:
	_h.flinch()


func animate(delta: float, speed: float) -> void:
	_h.raising = windup and dead == 0.0
	_h.dead = dead
	_h.rotation.y = 0.0
	_h.turned = rotation.y
	_h.animate(delta, speed / scale.y)
