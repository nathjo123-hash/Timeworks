class_name Trodden
extends Node
## Paths that wear into the ground where people walk. Every step you or a villager takes presses the grass down a
## little; the most used ways go bare, and slowly grow over again when nobody uses them. New buildings in the
## village get a first faint track to the totem, which the walking then keeps open.
## How worn the ground is (0 to 1) is kept in 16 m squares; the squares round you are laid out in one picture that
## the grass and the ground both read (see Shaders).

const CELL := 0.5             # metres to a dot of the picture
const SIDE := 32              # dots along one square
const BLOCK := CELL * SIDE
const ACROSS := 16            # squares along the picture; it wraps round, so it follows you without being redrawn
const LOOK_EVERY := 0.15
const STEP := 0.5
const YOU := 4.0 / 255.0      # how much one step presses down
const THEM := 2.0 / 255.0
const MOST := 1.0
const TRACK := 0.86           # how worn a new building's first track is
const FADE_EVERY := 90.0      # seconds for the grass to win back one 255th
const HUB_REACH := 75.0       # buildings further from the totem than this get no track
const LEADS_HERE := ["home", "library", "market", "grand_exchange", "kiln", "furnace", "blast_furnace", "anvil", "windmill",
	"foundry", "factory", "trader", "animal_pen", "apartment_block", "time_machine", "watchtower"]

var state: WorldState
var chunks: ChunkManager
var player: Player
var tribe: VillageManager
## Set false while you are in a cave or on the Moon.
var outside := true

var _blocks := {}             # Vector2i -> Image
var _faded := {}              # Vector2i -> when it last grew back a little
var _picture := Image.create(SIDE * ACROSS, SIDE * ACROSS, false, Image.FORMAT_L8)
var _texture: ImageTexture
var _shown := {}              # place in the picture -> which square is drawn there
var _mid := Vector2i(1 << 20, 0)
var _changed := false
var _last := {}               # who -> where they were
var _look := 0.0
var _draw_wait := 0.0
var _survey := 1.0
var _linked := {}             # "x:z" of each building that has had its track
var _queue := []
var _walls := []              # what a track has to go round


func _ready() -> void:
	_texture = ImageTexture.create_from_image(_picture)
	for id in ["ground", "grass"]:
		Shaders.material(id).set_shader_parameter("worn_tex", _texture)


func _process(delta: float) -> void:
	_look -= delta
	_draw_wait -= delta
	_survey -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_watch()
	if _survey <= 0.0:
		_survey = 3.0
		_find_new()
		_grow_back()
	if not _queue.is_empty():
		_lead(_queue.pop_front())
	_show()


## How worn the ground is at a spot, 0 to 1.
func worn(x: float, z: float) -> float:
	var c := Vector2i(floori(x / CELL), floori(z / CELL))
	var img: Image = _blocks.get(Vector2i(floori(float(c.x) / SIDE), floori(float(c.y) / SIDE)))
	return img.get_pixel(posmod(c.x, SIDE), posmod(c.y, SIDE)).r if img != null else 0.0


## Presses the ground round a spot. With up_to, it is worn to at least that much at once instead.
func press(x: float, z: float, wide: float, by: float, up_to := 0.0) -> void:
	for j in range(floori((z - wide) / CELL), floori((z + wide) / CELL) + 1):
		for i in range(floori((x - wide) / CELL), floori((x + wide) / CELL) + 1):
			var d := Vector2((i + 0.5) * CELL - x, (j + 0.5) * CELL - z).length()
			var full := 1.0 - smoothstep(wide * 0.45, wide, d)
			if full <= 0.0:
				continue
			var b := Vector2i(floori(float(i) / SIDE), floori(float(j) / SIDE))
			var img: Image = _blocks.get(b)
			if img == null:
				img = Image.create(SIDE, SIDE, false, Image.FORMAT_L8)
				_blocks[b] = img
				_faded[b] = state.clock
			var px := posmod(i, SIDE)
			var py := posmod(j, SIDE)
			var was := img.get_pixel(px, py).r
			var now := maxf(was, up_to * full) if up_to > 0.0 else minf(MOST, was + by * full)
			if now > was:
				var c := Color(now, now, now)
				img.set_pixel(px, py, c)
				var slot := Vector2i(posmod(b.x, ACROSS), posmod(b.y, ACROSS))
				if _shown.get(slot) == b:
					_picture.set_pixel(slot.x * SIDE + px, slot.y * SIDE + py, c)
				_changed = true


func _watch() -> void:
	if outside and player.is_inside_tree() and not player.is_swimming():
		_follow("you", player.global_position, YOU)
	else:
		_last.erase("you")
	for name in tribe._nodes:
		var v: Villager = tribe._nodes[name]
		_follow(name, v.position, THEM)


func _follow(who: String, at: Vector3, by: float) -> void:
	var was: Vector3 = _last.get(who, at)
	var gone := Vector2(at.x - was.x, at.z - was.z).length()
	if gone < STEP and _last.has(who):
		return
	_last[who] = at
	if gone > 6.0:            # woke up somewhere else
		return
	for k in int(gone / STEP):
		var p := was.lerp(at, (k + 1) * STEP / gone)
		press(p.x, p.z, 0.75, by)


# --- First tracks ---

## Looks for buildings that nothing leads to yet.
func _find_new() -> void:
	var totem := Village.totem(state)
	if totem.is_empty() or not _queue.is_empty():
		return
	var hub := state.structure_position(totem)
	var fresh := []
	for s in state.structures:
		if not s["type"] in LEADS_HERE or _linked.has(_name(s)):
			continue
		if state.structure_position(s).distance_to(hub) < HUB_REACH:
			fresh.append(s)
	if fresh.is_empty():
		return
	if _linked.is_empty():
		for k in 9:
			var a := TAU * k / 9.0
			press(hub.x + cos(a) * 1.3, hub.z + sin(a) * 1.3, 1.1, 0.0, TRACK)
	# Nearest first, so later ones can join the tracks of earlier ones.
	fresh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return state.structure_position(a).distance_squared_to(hub) < state.structure_position(b).distance_squared_to(hub))
	_queue = fresh            # one a frame, so a big village doesn't hold anything up
	_walls = []
	for s in state.structures:
		if s["type"] in LEADS_HERE:
			var at := state.structure_position(s)
			var size: Vector3 = BuildPieces.get_piece(s["type"]).get("size", Vector3.ONE * 4.0)
			var near := maxf(size.x, size.z)
			_walls.append(Rect2(at.x - near * 0.5, at.z - near * 0.5, near, near))


## Wears the first track to one building.
func _lead(s: Dictionary) -> void:
	var totem := Village.totem(state)
	if totem.is_empty() or _linked.has(_name(s)):
		return
	var hub := state.structure_position(totem)
	var door := _door(s, hub)
	var to := _way_in(door, hub)
	_linked[_name(s)] = [door.x, door.z]
	_lay([door, to])


static func _name(s: Dictionary) -> String:
	return "%d:%d" % [roundi(float(s["pos"][0]) * 2.0), roundi(float(s["pos"][2]) * 2.0)]


## The spot just outside a building: its own door for a home, otherwise the side towards the totem.
func _door(s: Dictionary, hub: Vector3) -> Vector3:
	var at := state.structure_position(s)
	if s["type"] == "home":
		var r := float(s.get("rot", 0.0))
		return at + Vector3(sin(r), 0, cos(r)) * 2.3
	var size: Vector3 = BuildPieces.get_piece(s["type"]).get("size", Vector3.ONE * 2.0)
	var to := Vector3(hub.x - at.x, 0, hub.z - at.z).normalized()
	return at + to * (maxf(size.x, size.z) * 0.5 + 0.2)


## Where a track from here should run to: the totem, or another track on the way there.
func _way_in(from: Vector3, hub: Vector3) -> Vector3:
	var ways := [[from.distance_to(hub), hub, 0.0]]
	var far := Vector2(from.x - hub.x, from.z - hub.z).length()
	for k in _linked:
		var p := Vector3(float(_linked[k][0]), hub.y, float(_linked[k][1]))
		var on := p.distance_to(hub)
		var here := Vector2(from.x - p.x, from.z - p.z).length()
		if here > 0.5 and on < far - 1.0:
			ways.append([here + on * 0.6, p, on * 0.6])
	ways.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := hub
	var least := INF
	for w in ways.slice(0, 6):       # going through a building costs more than going round by another way
		var cost: float = (float(w[0]) - float(w[2])) * (2.5 if _blocked(from, w[1]) else 1.0) + float(w[2])
		if cost < least:
			least = cost
			best = w[1]
	return best


func _blocked(a: Vector3, b: Vector3) -> bool:
	var steps := int(a.distance_to(b) / 1.5)
	for k in range(1, steps):
		var p := a.lerp(b, float(k) / steps)
		for r: Rect2 in _walls:
			if r.has_point(Vector2(p.x, p.z)):
				return true
	return false


## Wears one track in, with a natural bend and ragged width.
func _lay(way: Array) -> void:
	var a: Vector3 = way[0]
	var b: Vector3 = way[1]
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var long := flat.length()
	if long < 0.5:
		return
	var across := flat.orthogonal() / long
	var bend := minf(1.4, long * 0.09) * (1.0 if hash(a) % 2 == 0 else -1.0)
	var steps := int(long / 0.35) + 1
	for k in steps + 1:
		var u := float(k) / steps
		var off := sin(u * PI) * bend + sin(u * long * 0.9 + a.x) * 0.13
		var x := a.x + flat.x * u + across.x * off
		var z := a.z + flat.y * u + across.y * off
		if chunks != null and chunks.ground_height(x, z) < WorldGen.SEA_LEVEL + 0.2:
			continue
		press(x, z, 0.92 + 0.16 * sin(u * long * 1.7 + a.z), 0.0, TRACK)


# --- Growing back ---

func _grow_back() -> void:
	for b: Vector2i in _faded:
		var due := int((state.clock - float(_faded[b])) / FADE_EVERY)
		if due < 1:
			continue
		_faded[b] = state.clock
		var img: Image = _blocks[b]
		var by := due / 255.0
		var left := false
		for y in SIDE:
			for x in SIDE:
				var v := img.get_pixel(x, y).r
				if v > 0.0:
					v = maxf(0.0, v - by)
					img.set_pixel(x, y, Color(v, v, v))
					left = left or v > 0.0
		_shown.erase(Vector2i(posmod(b.x, ACROSS), posmod(b.y, ACROSS)))      # drawn again below
		_mid = Vector2i(1 << 20, 0)
		if not left:
			_blocks.erase(b)
			_faded.erase(b)
		return                # one square at a time


# --- The picture ---

func _show() -> void:
	var at := player.global_position if player.is_inside_tree() else player.position
	var mid := Vector2i(floori(at.x / BLOCK), floori(at.z / BLOCK))
	if mid != _mid:
		_mid = mid
		var whole := Rect2i(0, 0, SIDE, SIDE)
		for j in range(mid.y - ACROSS / 2, mid.y + ACROSS / 2):
			for i in range(mid.x - ACROSS / 2, mid.x + ACROSS / 2):
				var b := Vector2i(i, j)
				var slot := Vector2i(posmod(i, ACROSS), posmod(j, ACROSS))
				if _shown.get(slot) == b:
					continue
				_shown[slot] = b
				if _blocks.has(b):
					_picture.blit_rect(_blocks[b], whole, slot * SIDE)
				else:
					_picture.fill_rect(Rect2i(slot * SIDE, whole.size), Color.BLACK)
				_changed = true
				_draw_wait = 0.0
		for id in ["ground", "grass"]:
			Shaders.material(id).set_shader_parameter("worn_mid", (Vector2(mid) + Vector2(0.5, 0.5)) * BLOCK)
	if _changed and _draw_wait <= 0.0:
		_changed = false
		_draw_wait = 0.5
		_texture.update(_picture)


# --- Saving ---

func to_data() -> Dictionary:
	var out := {}
	for b: Vector2i in _blocks:
		var raw: PackedByteArray = (_blocks[b] as Image).get_data()
		out["%d:%d" % [b.x, b.y]] = Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return {"worn": out, "linked": _linked.duplicate()}


func from_data(d: Dictionary) -> void:
	_blocks.clear()
	_faded.clear()
	_shown.clear()
	_linked = {}
	_mid = Vector2i(1 << 20, 0)
	var links = d.get("linked", {})
	if links is Dictionary:
		for k in links:
			if links[k] is Array and links[k].size() == 2:
				_linked[str(k)] = [float(links[k][0]), float(links[k][1])]
	var worn_ = d.get("worn", {})
	if not worn_ is Dictionary:
		return
	for k in worn_:
		var xz := str(k).split(":")
		var packed := Marshalls.base64_to_raw(str(worn_[k]))
		if xz.size() != 2 or packed.is_empty():
			continue
		var raw := packed.decompress(SIDE * SIDE, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == SIDE * SIDE:
			var b := Vector2i(int(xz[0]), int(xz[1]))
			_blocks[b] = Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_L8, raw)
			_faded[b] = state.clock
