class_name ExchangePanel
extends PanelContainer
## The Grand Exchange: a list of goods with their moving prices, one good's chart with buying and selling
## beside it, your offers, and what people in the hall are saying.

signal closed
signal traded(text: String, good: bool)

const LIST_W := 500.0
const UP := Color(0.5, 0.95, 0.55)
const DOWN := Color(1.0, 0.55, 0.48)

var market: Exchange
var inventory: Inventory
var age := 5

var _tab := "trade"
var _shelf := "Made"
var _id := "iron_bar"
var _n := 1
var _each := 0.0          # your own price, or 0 to follow the going one
var _header: Label
var _content: VBoxContainer
var _tabs := {}
var _wait := 0.0


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit(), Vector2(1360, 610))
	_header = parts[1]
	_content = parts[2]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for t in [["trade", "Trade"], ["offers", "My offers"], ["talk", "Hall talk"]]:
		var b := UiKit.button(t[1], Vector2(220, 66))
		b.toggle_mode = true
		b.pressed.connect(func() -> void: show_tab(t[0]))
		row.add_child(b)
		_tabs[t[0]] = b
	parts[0].add_child(row)
	parts[0].move_child(row, 1)


## Prices keep moving while you look.
func _process(delta: float) -> void:
	if not visible:
		return
	_wait += delta
	if _wait >= 5.0:
		_wait = 0.0
		refresh()


func show_tab(t: String) -> void:
	_tab = t
	refresh()


func refresh() -> void:
	if market == null or _content == null:
		return
	var keep := 0
	var old := _content.find_child("Goods", true, false) as ScrollContainer
	if old:
		keep = old.scroll_vertical
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	for k in _tabs:
		_tabs[k].button_pressed = k == _tab
	var ready := market.offers.filter(func(o: Dictionary) -> bool:
		var w := Exchange.waiting(o)
		return w["goods"] > 0 or w["coins"] > 0).size()
	_tabs["offers"].text = "My offers" if market.offers.is_empty() else ("My offers (%d)" % market.offers.size() if ready == 0 else "Collect (%d)" % ready)
	_header.text = "Grand Exchange      %d coins" % inventory.count("coin")
	match _tab:
		"trade":
			_fill_trade(keep)
		"offers":
			_fill_offers()
		_:
			_fill_talk()


func _fill_trade(keep: int) -> void:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 22)
	_content.add_child(both)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	both.add_child(left)
	var shelves := HBoxContainer.new()
	shelves.add_theme_constant_override("separation", 6)
	left.add_child(shelves)
	for s in Exchange.SHELVES:
		var b := UiKit.button(s, Vector2((LIST_W - 18.0) / 4.0, 58))
		b.add_theme_font_size_override("font_size", 23)
		b.toggle_mode = true
		b.button_pressed = s == _shelf
		b.pressed.connect(func() -> void:
			_shelf = s
			refresh())
		shelves.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.name = "Goods"
	scroll.custom_minimum_size = Vector2(LIST_W, 535)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for id in Exchange.traded(age):
		if Exchange.GOODS[id][2] == _shelf:
			list.add_child(_good(id))
	scroll.set_deferred("scroll_vertical", keep)
	both.add_child(_detail())


func _good(id: String) -> Control:
	var b := UiKit.button("", Vector2(LIST_W - 16.0, 74))
	b.toggle_mode = true
	b.button_pressed = id == _id
	b.pressed.connect(func() -> void:
		_id = id
		_each = 0.0
		refresh())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	b.add_child(row)
	var pic := ItemIcon.new()
	pic.id = id
	pic.custom_minimum_size = Vector2(52, 52)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var have := inventory.count(id)
	var name := UiKit.label(ItemDB.item_name(id) + ("  ×%d" % have if have > 0 else ""), 24, Color.WHITE, 0.0)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var ch := market.change(id)
	var move := UiKit.label("%s%d%%" % ["+" if ch >= 0.005 else "", roundi(ch * 100.0)], 20, UP if ch > 0.005 else (DOWN if ch < -0.005 else Color(0.7, 0.68, 0.64)), 0.0)
	move.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(move)
	var p := UiKit.label(Exchange.coins(market.price(id)), 26, Color(1.0, 0.86, 0.45), 74.0)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(p)
	for c in row.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _detail() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	var have := inventory.count(_id)
	v.add_child(UiKit.label("%s: %s coins each. You have %d." % [ItemDB.item_name(_id), Exchange.coins(market.price(_id)), have], 28, Color.WHITE, 780.0))
	var chart := Chart.new()
	chart.points = market.past[_id] + [market.level[_id]]
	chart.fair = float(Exchange.GOODS[_id][0])
	chart.custom_minimum_size = Vector2(780, 170)
	v.add_child(chart)
	var why := ""
	for n in market.news:
		if n["ids"].has(_id):
			why = n["text"] + "."
	v.add_child(UiKit.label(why if why != "" else "Buying or selling a lot at once moves the price.", 21, Color(1.0, 0.85, 0.5) if why != "" else Color(0.72, 0.7, 0.66), 780.0))
	var many := HBoxContainer.new()
	many.add_theme_constant_override("separation", 8)
	v.add_child(many)
	many.add_child(_plain("How many", 23, 128.0))
	for n in [1, 5, 10, 25, 50, 100]:
		var b := UiKit.button(str(n), Vector2(98, 62))
		b.toggle_mode = true
		b.button_pressed = n == _n
		b.pressed.connect(func() -> void:
			_n = n
			refresh())
		many.add_child(b)
	var now := HBoxContainer.new()
	now.add_theme_constant_override("separation", 12)
	v.add_child(now)
	var cost := market.buy_cost(_id, _n)
	var value := market.sell_value(_id, _n)
	var buy := UiKit.button("Buy now for %d" % cost, Vector2(384, 76))
	buy.disabled = inventory.count("coin") < cost
	buy.pressed.connect(func() -> void: _do(market.buy(_id, _n, inventory), "Bought %d %s for %d coins" % [_n, ItemDB.item_name(_id).to_lower(), cost]))
	now.add_child(buy)
	var sell := UiKit.button("Sell now for %d" % value, Vector2(384, 76))
	sell.disabled = have < _n or value <= 0
	sell.pressed.connect(func() -> void: _do(market.sell(_id, _n, inventory), "Sold %d %s for %d coins" % [_n, ItemDB.item_name(_id).to_lower(), value]))
	now.add_child(sell)
	# Your own price.
	var each := _each if _each > 0.0 else market.price(_id)
	var own := HBoxContainer.new()
	own.add_theme_constant_override("separation", 8)
	v.add_child(own)
	own.add_child(_plain("Or name your price", 23, 236.0))
	for step in [-0.05, 0.05]:
		var b := UiKit.button("−5%" if step < 0.0 else "+5%", Vector2(96, 66))
		b.pressed.connect(func() -> void:
			_each = clampf(each * (1.0 + step), float(Exchange.GOODS[_id][0]) * 0.3, float(Exchange.GOODS[_id][0]) * 3.0)
			refresh())
		if step > 0.0:
			var l := _plain("%.2f each" % each if each < 10.0 else "%.1f each" % each, 25, 170.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			own.add_child(l)
		own.add_child(b)
	var ask := HBoxContainer.new()
	ask.add_theme_constant_override("separation", 12)
	v.add_child(ask)
	var full := market.offers.size() >= Exchange.MOST_OFFERS
	var ob := UiKit.button("Offer to buy (%d held)" % ceili(each * _n), Vector2(384, 70))
	ob.disabled = full or inventory.count("coin") < ceili(each * _n)
	ob.pressed.connect(func() -> void: _do(market.place(_id, true, _n, each, inventory), "Your offer is on the board"))
	ask.add_child(ob)
	var os := UiKit.button("Offer to sell for %d" % floori(each * _n), Vector2(384, 70))
	os.disabled = full or have < _n
	os.pressed.connect(func() -> void: _do(market.place(_id, false, _n, each, inventory), "Your offer is on the board"))
	ask.add_child(os)
	return v


func _plain(text: String, fs: int, w: float) -> Label:
	var l := UiKit.label(text, fs, Color(0.88, 0.85, 0.8), w)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _do(problem: String, done: String) -> void:
	traded.emit(done if problem == "" else problem, problem == "")
	refresh()


func _fill_offers() -> void:
	if market.offers.is_empty():
		_content.add_child(UiKit.label("No offers yet. On the Trade tab, name your own price and leave an offer: people take it when it suits them, even while you're off mining.", 26, Color(0.8, 0.78, 0.74), 1300.0))
		return
	for o in market.offers:
		var panel := PanelContainer.new()
		var w := Exchange.waiting(o)
		var something: bool = w["goods"] > 0 or w["coins"] > 0
		panel.add_theme_stylebox_override("panel", UiKit.row_style(something))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		panel.add_child(row)
		var pic := ItemIcon.new()
		pic.id = o["id"]
		pic.custom_minimum_size = Vector2(72, 72)
		row.add_child(pic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiKit.label("%s %d %s at %.2f each" % ["Buying" if o["buy"] else "Selling", o["count"], ItemDB.item_name(o["id"]).to_lower(), o["price"]], 27, Color.WHITE, 600.0))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(600, 22)
		bar.show_percentage = false
		bar.max_value = o["count"]
		bar.value = o["done"]
		info.add_child(bar)
		var bits := []
		if w["goods"] > 0:
			bits.append("%d %s" % [w["goods"], ItemDB.item_name(o["id"]).to_lower()])
		if w["coins"] > 0:
			bits.append("%d coins" % w["coins"])
		var state := "called off" if o["off"] else ("done" if Exchange.closed(o) else "going price is %s" % Exchange.coins(market.price(o["id"])))
		info.add_child(UiKit.label("%d of %d, %s%s" % [o["done"], o["count"], state, ". Waiting: " + " and ".join(bits) if not bits.is_empty() else ""], 22, Color(0.8, 0.78, 0.74), 600.0))
		var take := UiKit.button("Collect", Vector2(180, 80))
		take.disabled = not something
		take.pressed.connect(func() -> void: _do("" if market.collect(o, inventory) else "Your bag is full", "Collected"))
		row.add_child(take)
		if not Exchange.closed(o):
			var off := UiKit.button("Call off", Vector2(180, 80))
			off.pressed.connect(func() -> void:
				market.call_off(o)
				_do("" if market.collect(o, inventory) else "Your bag is full: collect it later", "Offer called off"))
			row.add_child(off)
		_content.add_child(panel)


func _fill_talk() -> void:
	for n in market.news:
		var names: Array = n["ids"].map(func(id: String) -> String: return ItemDB.item_name(id).to_lower())
		_content.add_child(UiKit.label("%s. %s: %s." % [n["text"], "Prices are climbing" if float(n["to"]) > 1.0 else "Prices are dropping", ", ".join(names)], 27, UP if float(n["to"]) > 1.0 else DOWN, 1300.0))
	if market.news.is_empty():
		_content.add_child(UiKit.label("A quiet day in the hall.", 27, Color(0.8, 0.78, 0.74), 1300.0))
	_content.add_child(HSeparator.new())
	for line in market.feed:
		_content.add_child(UiKit.label(line, 23, Color(0.82, 0.8, 0.76), 1300.0))


## A price line with its high, low and fair value.
class Chart extends Control:
	var points: Array = []
	var fair := 1.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.045, 0.04, 0.9))
		draw_rect(r, Color(0.45, 0.38, 0.28, 0.6), false, 2.0)
		if points.size() < 2:
			return
		var lo := INF
		var hi := -INF
		for p in points:
			lo = minf(lo, p)
			hi = maxf(hi, p)
		var pad := maxf(0.06, (hi - lo) * 0.18)
		lo -= pad
		hi += pad
		var inner := Rect2(14, 12, size.x - 104, size.y - 24)
		var at := func(i: int, v: float) -> Vector2:
			return Vector2(inner.position.x + inner.size.x * i / (points.size() - 1.0), inner.end.y - inner.size.y * (v - lo) / (hi - lo))
		if lo < 1.0 and hi > 1.0:
			var y: float = at.call(0, 1.0).y
			var x := inner.position.x
			while x < inner.end.x:
				draw_line(Vector2(x, y), Vector2(minf(x + 10.0, inner.end.x), y), Color(1, 1, 1, 0.22), 2.0)
				x += 20.0
		var line := PackedVector2Array()
		for i in points.size():
			line.append(at.call(i, points[i]))
		var rising: bool = float(points[-1]) >= float(points[0])
		var c := UP if rising else DOWN
		var under := line.duplicate()
		under.append(Vector2(inner.end.x, inner.end.y))
		under.append(Vector2(inner.position.x, inner.end.y))
		draw_colored_polygon(under, Color(c.r, c.g, c.b, 0.13))
		draw_polyline(line, c, 4.0, true)
		draw_circle(line[-1], 7.0, c, true, -1.0, true)
		var font := get_theme_default_font()
		for v in [hi - pad, lo + pad]:
			draw_string(font, Vector2(size.x - 82, at.call(0, v).y + 7), Exchange.coins(v * fair), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.82, 0.76))
