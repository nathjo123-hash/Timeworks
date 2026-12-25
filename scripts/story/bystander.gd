class_name Bystander
extends Node3D
## Someone in the story who stands about waiting to be talked to: a member of Ada's family, or Silas Crane.

const TURN := 7.0          # turns to look at you from this near
const SEEN := 70.0

var main: Node3D
var who := ""
var mark := ""             # shown over their head until you've talked
var _model: Humanoid
var _label: Label3D
var _look := {}


func dress(name: String, look: Dictionary) -> void:
	who = name
	_look = look


func _ready() -> void:
	_model = Humanoid.new(_look, false)
	add_child(_model)
	_label = Label3D.new()
	_label.add_to_group("names")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 44
	_label.outline_size = 12
	_label.pixel_size = 0.005
	_label.position.y = 2.15
	_label.modulate = Color(1.0, 0.86, 0.5)
	add_child(_label)


func wave() -> void:
	_model.gesture("wave")


func _process(delta: float) -> void:
	var at: Vector3 = main.player.global_position
	var d := Gatherer._flat_dist(at, position)
	visible = d < SEEN
	if not visible:
		return
	_label.text = "%s%s" % [who, "  " + mark if mark != "" else ""]
	_label.visible = d < 16.0
	if d < TURN and d > 0.5:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(position.x - at.x, position.z - at.z), clampf(delta * 5.0, 0.0, 1.0))
	_model.animate(delta, 0.0)
