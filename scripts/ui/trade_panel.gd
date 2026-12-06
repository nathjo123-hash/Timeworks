class_name TradePanel
extends PanelContainer
## The travelling trader's stall: a few fair swaps, no coins.

signal closed
signal trade(index: int)

var inventory: Inventory
var day := 0
## True at the market: standing prices in coins instead of the trader's daily swaps.
var market := false
## True at the Grand Exchange: better coin prices and more goods than the market.
var exchange := false

var _header: Label
var _content: VBoxContainer


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	_header.text = "Grand Exchange" if exchange else ("Market" if market else "Travelling trader")
	_content.add_child(UiKit.label(
		"Sell goods for coins, or spend coins on what you need. You have %d coins." % inventory.count("coin") if (market or exchange)
		else "Swaps only: goods for goods. The trader moves on tomorrow.", 22, Color(0.75, 0.75, 0.75)))
	var list := Trader.EXCHANGE if exchange else (Trader.MARKET if market else Trader.offers(day))
	for i in list.size():
		_content.add_child(_row(i, list[i]))


func _text(d: Dictionary) -> String:
	var parts := []
	for id in d:
		parts.append("%d %s" % [int(d[id]), ItemDB.item_name(id)])
	return ", ".join(parts)


func _row(i: int, offer: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label("Get %s" % _text(offer["get"]), 28, Color.WHITE))
	info.add_child(UiKit.label("For %s  (you have %s)" % [_text(offer["give"]), _have(offer["give"])], 22, Color(0.85, 0.85, 0.85)))
	var b := UiKit.button("Trade" if (market or exchange) else "Swap", Vector2(170, 80))
	b.disabled = not Trader.can_trade(offer, inventory)
	b.pressed.connect(func() -> void:
		trade.emit(i)
		refresh())
	row.add_child(b)
	return panel


func _have(d: Dictionary) -> String:
	var parts := []
	for id in d:
		parts.append(str(inventory.count(id)))
	return " / ".join(parts)
