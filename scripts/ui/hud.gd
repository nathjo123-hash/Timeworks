class_name Hud
extends CanvasLayer
## Landscape touch controls. Routes every finger itself so moving, looking and buttons work together.
## Edit mode lets the player drag any control by its middle and resize it from its corner.

signal jump_pressed
signal camera_pressed
signal looked(delta: Vector2)
signal menu_pressed
signal action_pressed
signal hotbar_pressed(slot: int)
signal build_pressed
signal build_bar_pressed(action: String)
signal guide_pressed
signal attack_pressed
signal dodge_pressed

const LAYOUT_PATH := "user://controls.cfg"
const MIN_SIZE := 64.0
const RESIZE_GRAB := 56.0
const MARGIN := 60.0

var stick: TouchStick
var look_pad: LookPad
var editing := false
## While true (a menu is open) touches go to the menu's buttons, not the game controls.
var blocked := false
var menu: MenuPanel
var bag: BagPanel
var hotbar: Hotbar
var toasts: Toasts
var build_bar: BuildBar
var chest_panel: ChestPanel
var guide: GuideBubble
var age_overlay: AgeUpOverlay
var building := false
var _hurt: ColorRect
## Set these before adding the HUD to the tree.
var inventory: Inventory
var skills: Skills
var vitals: Vitals
var research: Research
var near_campfire: Callable

var _root: Control
var _buttons := {}          # name -> TouchButton
var _editable := {}         # name -> Control
var _edit_button: TouchButton
var _menu_button: TouchButton
var _bag_button: TouchButton
var _build_button: TouchButton
var _open_panel: Control
var _vitals_bar: VitalsBar
var _fps: Label
var _held := {}             # touch index -> TouchButton
var _edit_drag := {}        # touch index -> {name, resize, start, rect}
var _last_screen := Vector2.ZERO


func _ready() -> void:
	# A layer doesn't pass a theme down, so every panel gets it as it is added.
	var look := UiKit.theme()
	child_entered_tree.connect(func(c: Node) -> void:
		if c is Control and c.theme == null:
			c.theme = look)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	look_pad = LookPad.new()
	look_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_pad.looked.connect(func(d: Vector2) -> void: looked.emit(d))
	_root.add_child(look_pad)
	stick = TouchStick.new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(stick)
	_editable["stick"] = stick
	_add_button("jump", "Jump", func() -> void: jump_pressed.emit())
	_add_button("camera", "Cam", func() -> void: camera_pressed.emit())
	_add_button("action", "Use", func() -> void: action_pressed.emit())
	_buttons["action"].enabled = false
	_add_button("attack", "Attack", func() -> void: attack_pressed.emit())
	_add_button("dodge", "Dodge", func() -> void: dodge_pressed.emit())
	_add_button("block", "Block", func() -> void: pass)
	hotbar = Hotbar.new()
	hotbar.inventory = inventory
	_root.add_child(hotbar)
	_vitals_bar = VitalsBar.new()
	_vitals_bar.vitals = vitals
	_vitals_bar.position = Vector2(24, 24)
	_root.add_child(_vitals_bar)
	toasts = Toasts.new()
	_root.add_child(toasts)
	_bag_button = TouchButton.new()
	_bag_button.label = "Bag"
	_bag_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bag_button)
	_build_button = TouchButton.new()
	_build_button.label = "Build"
	_build_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_build_button)
	build_bar = BuildBar.new()
	build_bar.inventory = inventory
	build_bar.research = research
	build_bar.visible = false
	_root.add_child(build_bar)
	_edit_button = TouchButton.new()
	_edit_button.label = "Edit"
	_edit_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_edit_button)
	_menu_button = TouchButton.new()
	_menu_button.label = "Menu"
	_menu_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_menu_button)
	menu = MenuPanel.new()
	menu.visible = false
	add_child(menu)
	menu.closed.connect(close_menu)
	bag = BagPanel.new()
	bag.inventory = inventory
	bag.skills = skills
	bag.research = research
	bag.near_campfire = near_campfire
	bag.visible = false
	add_child(bag)
	bag.closed.connect(close_bag)
	chest_panel = ChestPanel.new()
	chest_panel.visible = false
	add_child(chest_panel)
	chest_panel.closed.connect(close_panel)
	_fps = Label.new()
	_fps.position = Vector2(24, 92)
	_fps.add_theme_font_size_override("font_size", 28)
	_fps.add_theme_constant_override("outline_size", 6)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_root.add_child(_fps)
	guide = GuideBubble.new()
	guide.position = Vector2(24, 140)
	_root.add_child(guide)
	_hurt = ColorRect.new()
	_hurt.color = Color(0.8, 0.05, 0.0, 0.0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_hurt)
	age_overlay = AgeUpOverlay.new()
	add_child(age_overlay)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _add_button(name: String, text: String, action: Callable) -> void:
	var b := TouchButton.new()
	b.label = text
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(action)
	_root.add_child(b)
	_buttons[name] = b
	_editable[name] = b


func screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func default_rects(screen: Vector2) -> Dictionary:
	return {
		"stick": Rect2(MARGIN, screen.y - MARGIN - 320, 320, 320),
		"jump": Rect2(screen.x - MARGIN - 170, screen.y - MARGIN - 170, 170, 170),
		"camera": Rect2(screen.x - MARGIN - 330, screen.y - MARGIN - 120, 120, 120),
		"action": Rect2(screen.x - MARGIN - 170, screen.y - MARGIN - 380, 170, 170),
		"attack": Rect2(screen.x - MARGIN - 400, screen.y - MARGIN - 330, 150, 150),
		"dodge": Rect2(screen.x - MARGIN - 540, screen.y - MARGIN - 200, 110, 110),
		"block": Rect2(screen.x - MARGIN - 560, screen.y - MARGIN - 350, 110, 110),
	}


func _layout() -> void:
	var screen := screen_size()
	_last_screen = screen
	var rects := default_rects(screen)
	rects.merge(TouchLayout.load_layout(LAYOUT_PATH), true)
	for name in _editable:
		_place(_editable[name], TouchLayout.clamp_rect(rects[name], screen))
	_place(look_pad, Rect2(screen.x * 0.5, 0, screen.x * 0.5, screen.y))
	_place(_edit_button, Rect2(screen.x - MARGIN - 96, 24, 96, 96))
	_place(_menu_button, Rect2(screen.x - MARGIN - 216, 24, 96, 96))
	_place(_bag_button, Rect2(screen.x - MARGIN - 336, 24, 96, 96))
	_place(_build_button, Rect2(screen.x - MARGIN - 456, 24, 96, 96))
	hotbar.position = Vector2((screen.x - hotbar.size.x) * 0.5, screen.y - hotbar.size.y - 24)
	build_bar.position = Vector2((screen.x - build_bar.size.x) * 0.5, screen.y - build_bar.size.y - 24)
	toasts.position = Vector2(screen.x * 0.25, 130)
	toasts.size = Vector2(screen.x * 0.5, 320)
	for p in [menu, bag, chest_panel]:
		if p:
			p.reset_size()
			p.position = (screen - p.size) * 0.5


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	c.queue_redraw()


func _process(_delta: float) -> void:
	if screen_size() != _last_screen:
		_layout()
	_fps.text = "%d fps" % Engine.get_frames_per_second()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_press(event.index, event.position)
		else:
			_on_release(event.index)
	elif event is InputEventScreenDrag:
		_on_drag(event.index, event.position)


func open_menu() -> void:
	blocked = true
	stick.release_all()
	look_pad.release_all()
	menu.reset()
	menu.visible = true
	menu.reset_size()
	menu.position = (screen_size() - menu.size) * 0.5


func close_menu() -> void:
	menu.visible = false
	blocked = false


func open_bag() -> void:
	blocked = true
	stick.release_all()
	look_pad.release_all()
	bag.visible = true
	bag.show_tab("bag")
	bag.reset_size()
	bag.position = (screen_size() - bag.size) * 0.5


func close_bag() -> void:
	bag.visible = false
	blocked = false


func open_chest(bag_inv: Inventory, chest_inv: Inventory) -> void:
	chest_panel.open(bag_inv, chest_inv)
	open_panel(chest_panel)


## Shows a full-screen panel; game controls ignore touches until it closes.
func open_panel(p: Control, on_left := false) -> void:
	blocked = true
	stick.release_all()
	look_pad.release_all()
	_open_panel = p
	p.visible = true
	_center(p, on_left)
	get_tree().process_frame.connect(_center.bind(p, on_left), CONNECT_ONE_SHOT)


## Centres a panel, or puts it against the left edge (to leave the player visible on the right).
func _center(p: Control, on_left := false) -> void:
	p.reset_size()
	p.position = ((screen_size() - p.size) * 0.5).max(Vector2.ZERO)
	if on_left:
		p.position.x = MARGIN


func close_panel() -> void:
	if _open_panel:
		_open_panel.visible = false
	_open_panel = null
	blocked = false


func set_building(v: bool) -> void:
	building = v
	build_bar.visible = v
	build_bar.refit()
	build_bar.position = Vector2((screen_size().x - build_bar.size.x) * 0.5, screen_size().y - build_bar.size.y - 24)
	hotbar.visible = not v
	_build_button.set_label("Done" if v else "Build", true)
	build_bar.queue_redraw()


## True while a finger is holding that button (used for Block).
func is_held(name: String) -> bool:
	return _buttons.has(name) and _buttons[name].held


## Red flash when you get hurt.
func hurt() -> void:
	_hurt.size = screen_size()
	_hurt.color.a = 0.45
	var tw := create_tween()
	tw.tween_property(_hurt, "color:a", 0.0, 0.5)


func set_action(text: String, is_enabled: bool) -> void:
	_buttons["action"].set_label(text, is_enabled)


func _on_press(index: int, pos: Vector2) -> void:
	if blocked:
		return
	if _menu_button.get_global_rect().has_point(pos) and not editing:
		open_menu()
		menu_pressed.emit()
		return
	if _bag_button.get_global_rect().has_point(pos) and not editing:
		open_bag()
		return
	if _build_button.get_global_rect().has_point(pos) and not editing:
		build_pressed.emit()
		return
	if guide.orb_rect().has_point(pos) and not editing:
		guide_pressed.emit()
		return
	if _edit_button.get_global_rect().has_point(pos):
		_set_editing(not editing)
		return
	if editing:
		for name in _editable:
			var c: Control = _editable[name]
			var r := c.get_global_rect()
			if r.has_point(pos):
				var resize := pos.distance_to(r.end) < RESIZE_GRAB
				_edit_drag[index] = {"name": name, "resize": resize, "start": pos, "rect": r}
				return
		return
	var act := build_bar.action_at(pos)
	if act != "":
		build_bar_pressed.emit(act)
		return
	var slot := hotbar.slot_at(pos) if hotbar.visible else -1
	if slot >= 0:
		hotbar_pressed.emit(slot)
		return
	for name in _buttons:
		var b: TouchButton = _buttons[name]
		if b.get_global_rect().has_point(pos):
			_held[index] = b
			b.set_held(true)
			b.pressed.emit()
			return
	if stick.press(index, pos):
		return
	look_pad.press(index, pos)


func _on_drag(index: int, pos: Vector2) -> void:
	if blocked:
		return
	if _edit_drag.has(index):
		var d: Dictionary = _edit_drag[index]
		var r: Rect2 = d["rect"]
		var delta: Vector2 = pos - d["start"]
		if d["resize"]:
			var s := maxf(MIN_SIZE, maxf(r.size.x + delta.x, r.size.y + delta.y))
			r.size = Vector2(s, s)
		else:
			r.position += delta
		_place(_editable[d["name"]], TouchLayout.clamp_rect(r, screen_size()))
		return
	stick.drag(index, pos)
	look_pad.drag(index, pos)


func _on_release(index: int) -> void:
	if _edit_drag.has(index):
		_edit_drag.erase(index)
		_save()
		return
	if _held.has(index):
		_held[index].set_held(false)
		_held.erase(index)
	stick.release(index)
	look_pad.release(index)


func _set_editing(v: bool) -> void:
	editing = v
	_edit_button.label = "Done" if v else "Edit"
	_edit_button.queue_redraw()
	stick.release_all()
	look_pad.release_all()
	for c in _editable.values():
		c.modulate = Color(1, 0.85, 0.4) if v else Color.WHITE
	if not v:
		_save()


func _save() -> void:
	var rects := {}
	for name in _editable:
		rects[name] = _editable[name].get_rect()
	TouchLayout.save_layout(LAYOUT_PATH, rects)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		for b in _held.values():
			b.set_held(false)
		_held.clear()
		_edit_drag.clear()
		if look_pad:
			look_pad.release_all()
