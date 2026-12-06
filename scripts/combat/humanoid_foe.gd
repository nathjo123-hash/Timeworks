class_name HumanoidFoe
extends Node3D
## A two-legged enemy (bandit or troll) built on the player's body. It answers to the same calls
## as CreatureModel: windup, lunge() and animate(delta, speed).

const LOOKS := {
	"bandit": {"scale": 1.0, "held": "wooden_club",
		"style": {"skin": Color(0.7, 0.52, 0.4), "hair": Color(0.12, 0.1, 0.09), "hair_style": "mohawk", "beard": true,
			"beard_style": "stubble", "top": Color(0.32, 0.2, 0.17), "sleeve": Color(0.26, 0.17, 0.14),
			"legs": Color(0.22, 0.2, 0.17), "boots": Color(0.12, 0.1, 0.09), "hands": Color(0.2, 0.15, 0.12),
			"belt": Color(0.5, 0.2, 0.15), "glow": Color(1.0, 0.35, 0.15), "trim": Color(0.55, 0.2, 0.15), "pack": false}},
	"troll": {"scale": 1.55, "held": "stone_club",
		"style": {"skin": Color(0.42, 0.52, 0.38), "hair": Color(0.2, 0.22, 0.15), "hair_style": "bald", "beard": false,
			"top": Color(0.38, 0.33, 0.25), "sleeve": Color(0.42, 0.52, 0.38), "legs": Color(0.3, 0.26, 0.2),
			"boots": Color(0.25, 0.22, 0.17), "hands": Color(0.42, 0.52, 0.38), "belt": Color(0.2, 0.15, 0.1),
			"glow": Color(1.0, 0.35, 0.15), "trim": Color(0.3, 0.3, 0.25), "pack": false}},
	"stone_golem": {"scale": 1.8, "held": "",
		"style": {"skin": Color(0.5, 0.5, 0.53), "hair": Color(0.4, 0.4, 0.43), "hair_style": "bald", "beard": false,
			"top": Color(0.45, 0.45, 0.48), "sleeve": Color(0.5, 0.5, 0.53), "legs": Color(0.4, 0.4, 0.43),
			"boots": Color(0.33, 0.33, 0.36), "hands": Color(0.5, 0.5, 0.53), "belt": Color(0.3, 0.3, 0.33),
			"glow": Color(0.65, 0.4, 1.0), "trim": Color(0.55, 0.35, 0.9), "pack": false}},
}

var windup := false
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
	_h = Humanoid.new(style)
	_h.set_held(look["held"])
	var k: float = look["scale"]
	scale = Vector3(k, k, k)
	add_child(_h)


func lunge() -> void:
	_h.swing()


func animate(delta: float, speed: float) -> void:
	_h.blocking = windup
	_h.animate(delta, speed)
