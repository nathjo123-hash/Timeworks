class_name PixelFx
extends Sprite3D
## Plays one pixel art effect in the world, facing the camera, then removes itself (loops keep going).
## PixelFx.play(parent, "hit", position) is all most code needs.

static var _textures := {}

var _t := 0.0
var _delay := 0.0
var _sheet: Dictionary


static func sheet(id: String) -> Dictionary:
	return FxCombat.SHEETS.get(id, FxWorld.SHEETS.get(id, {}))


static func texture_of(id: String) -> ImageTexture:
	if not _textures.has(id):
		var img := Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(sheet(id)["png"]))
		_textures[id] = ImageTexture.create_from_image(img)
	return _textures[id]


## tall is how many metres high the whole picture is; delay holds it back (for shots still in the air).
static func make(id: String, tall: float, delay := 0.0) -> PixelFx:
	var f := PixelFx.new()
	var s := sheet(id)
	f._sheet = s
	f._delay = delay
	f.texture = texture_of(id)
	f.hframes = s["cols"]
	f.vframes = s["rows"]
	f.pixel_size = tall / float(s["h"])
	f.centered = false
	f.offset = Vector2(-s["px"], s["py"] - s["h"])
	f.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if s["loop"] else BaseMaterial3D.BILLBOARD_ENABLED
	f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visible = delay <= 0.0
	return f


static func play(parent: Node, id: String, at: Vector3, tall := 1.4, delay := 0.0) -> PixelFx:
	var f := make(id, tall, delay)
	parent.add_child(f)
	f.global_position = at
	return f


func _process(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		visible = _delay <= 0.0
		return
	_t += delta
	var i := int(_t * _sheet["fps"])
	if i >= int(_sheet["frames"]):
		if not _sheet["loop"]:
			queue_free()
			return
		i %= int(_sheet["frames"])
	frame = i
