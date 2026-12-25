class_name Shaders
extends RefCounted
## The game's own shaders and the one noise picture they share. Everything here is written for the mobile
## renderer: no screen or depth reads, few texture samples.

static var _cache := {}
static var _noise: ImageTexture


## A soft, tiling 128 x 128 noise picture: r and g are two different patterns, b is fine grain.
static func noise() -> ImageTexture:
	if _noise == null:
		var layers := []
		for k in 3:
			var n := FastNoiseLite.new()
			n.seed = 11 + k * 7
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = [0.018, 0.03, 0.11][k]
			n.fractal_octaves = 4 if k < 2 else 2
			layers.append(n.get_seamless_image(128, 128))
		var bytes := PackedByteArray()
		bytes.resize(128 * 128 * 3)
		for k in 3:
			var im: Image = layers[k]
			im.convert(Image.FORMAT_L8)
			var src := im.get_data()
			for i in src.size():
				bytes[i * 3 + k] = src[i]
		var img := Image.create_from_data(128, 128, false, Image.FORMAT_RGB8, bytes)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


## One shared material per shader.
## The colours of the sky, for everything that shines it back.
static func sky(top: Color, low: Color, sun: Vector3, sun_col: Color, glow: float) -> void:
	for id in ["water", "ground"]:
		material(id).set_shader_parameter("sky_top", Vector3(top.r, top.g, top.b))
		material(id).set_shader_parameter("sky_low", Vector3(low.r, low.g, low.b))
	material("water").set_shader_parameter("sun_dir", sun)
	material("water").set_shader_parameter("sun_col", Vector3(sun_col.r, sun_col.g, sun_col.b))
	material("water").set_shader_parameter("glow", glow)


static func material(name: String) -> ShaderMaterial:
	if not _cache.has(name):
		var sh := Shader.new()
		sh.code = {"ground": GROUND.replace("MEADOW", MEADOW), "water": WATER.replace("SWELL", SWELL), "grass": GRASS.replace("MEADOW", MEADOW), "surface": SURFACE, "hide": hide_code(), "sky": SKY, "foliage": FOLIAGE,
			"evergreen": FOLIAGE, "leaves": LEAVES, "falls": FALLS, "stone": STONE, "shore": SHORE.replace("SWELL", SWELL), "fish": FISH, "leap": LEAP, "ripples": RIPPLES, "rain": RAIN, "birds": BIRDS, "butterflies": BUTTERFLIES}[name]
		var m := ShaderMaterial.new()
		m.shader = sh
		if name in ["stone", "ground", "water", "sky", "grass", "foliage", "evergreen", "falls"]:
			m.set_shader_parameter("noise_tex", noise())
		if name in ["foliage", "evergreen"]:
			m.set_shader_parameter("leaf_tex", LeafArt.texture())
		if name == "evergreen":
			m.set_shader_parameter("evergreen", 1.0)
		_cache[name] = m
	return _cache[name]


## Tells the land, plants, sea and buildings about the light and weather: daylight, cloud and rain from 0 to 1,
## and where you stand (grass leans away from your feet).
static func weather(light: float, cloud: float, rain: float, at: Vector3, soak := 0.0) -> void:
	var shade := light * (1.0 - cloud) * 0.42
	for id in ["ground", "grass", "foliage", "evergreen"]:
		material(id).set_shader_parameter("shade", shade)
	material("ground").set_shader_parameter("wet", rain)
	material("ground").set_shader_parameter("light", light)
	material("ground").set_shader_parameter("soak", soak)
	material("surface").set_shader_parameter("wet", rain)
	material("surface").set_shader_parameter("rim", 0.05 + 0.2 * light * (1.0 - cloud * 0.6))
	material("surface").set_shader_parameter("lamps", 1.0 + 1.6 * (1.0 - light))
	material("hide").set_shader_parameter("wet", rain)
	material("stone").set_shader_parameter("wet", rain)
	material("stone").set_shader_parameter("light", light)
	material("hide").set_shader_parameter("rim", 0.09 + 0.26 * light * (1.0 - cloud * 0.6))
	material("water").set_shader_parameter("rain", rain)
	material("water").set_shader_parameter("sparkle", light * (1.0 - cloud))
	material("grass").set_shader_parameter("feet", at)
	material("water").set_shader_parameter("feet", at)
	material("water").set_shader_parameter("wind", 1.0 + rain * 0.8 + cloud * 0.4)
	material("shore").set_shader_parameter("wind", 1.0 + rain * 1.2 + cloud * 0.4)
	material("ripples").set_shader_parameter("light", light)
	material("falls").set_shader_parameter("light", light)
	for id in ["grass", "foliage", "evergreen"]:
		material(id).set_shader_parameter("wind", 1.0 + rain * 1.2 + cloud * 0.4)


## The time of year, as weights from 0 to 1: blossom in spring, gold in autumn, snow lying in winter.
static func season(spring: float, autumn: float, winter: float) -> void:
	for id in ["ground", "grass", "foliage", "evergreen", "stone", "shore"]:
		material(id).set_shader_parameter("season", Vector3(spring, autumn, winter))


## Animals wear the same paint as everything else, but their skin bends. So the patterns come from where each bit
## of skin was before it moved (CUSTOM0), and a second colour (CUSTOM2) can be laid on in stripes, spots or patches.
static func hide_code() -> String:
	var s := SURFACE.replace("opos = VERTEX;", "opos = CUSTOM0.xyz;\n\tmark = vec2(CUSTOM0.w, CUSTOM1.w);\n\tcol2 = pow(CUSTOM2.rgb, vec3(2.2));")
	s = s.replace("onrm = NORMAL;", "onrm = CUSTOM1.xyz;")
	s = s.replace("varying flat vec2 kind;", "varying flat vec2 kind;\nvarying vec2 mark;\nvarying vec3 col2;\n" + HIDE_TOOLS)
	s = s.replace("void fragment() {\n\tvec3 c = col;", "void fragment() {\n\tvec3 c = col;\n" + HIDE_MARKS)
	return s.replace("\t\t// Contact shade", HIDE_KINDS + "\t\t// Contact shade")


const HIDE_TOOLS := """
float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 a = i.xy + i.z * vec2(37.0, 17.0);
	vec4 h = fract(sin(vec4(dot(a, vec2(12.9898, 78.233)), dot(a + vec2(1.0, 0.0), vec2(12.9898, 78.233)),
		dot(a + vec2(0.0, 1.0), vec2(12.9898, 78.233)), dot(a + vec2(1.0), vec2(12.9898, 78.233)))) * 43758.5453);
	a += vec2(37.0, 17.0);
	vec4 g = fract(sin(vec4(dot(a, vec2(12.9898, 78.233)), dot(a + vec2(1.0, 0.0), vec2(12.9898, 78.233)),
		dot(a + vec2(0.0, 1.0), vec2(12.9898, 78.233)), dot(a + vec2(1.0), vec2(12.9898, 78.233)))) * 43758.5453);
	h = mix(h, g, f.z);
	vec2 m = mix(h.xz, h.yw, f.x);
	return mix(m.x, m.y, f.y);
}
"""

const HIDE_MARKS := """
	int mk = int(mark.x + 0.5);
	if (mk > 0) {
		float on = 0.0;
		float n1 = grain(opos * 9.0 + 3.0);
		if (mk == 1) {          // stripes that break up and run down the sides
			float s = sin(opos.z * 46.0 + (n1 - 0.5) * 5.0 + abs(opos.x) * 7.0);
			on = smoothstep(0.35, 0.62, s + (grain(opos * 21.0) - 0.5) * 0.7);
		} else if (mk == 2) {   // pale spots in loose rows
			vec2 q = vec2(opos.z, opos.y * 1.1 + abs(opos.x) * 0.9) / 0.095;
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 id = floor(q);
			vec2 d = fract(q) - 0.5 - 0.22 * (vec2(hash(id), hash(id + 7.0)) - 0.5);
			on = 1.0 - smoothstep(0.17, 0.25, length(d) * (0.85 + 0.5 * hash(id + 3.0)));
		} else if (mk == 3) {   // big patches
			on = smoothstep(0.5, 0.53, grain(opos * 3.6 + 11.7) * 0.8 + n1 * 0.2);
		} else if (mk == 4) {   // dapples
			on = smoothstep(0.45, 0.75, grain(opos * 15.0)) * 0.6;
		}
		c = mix(c, col2, clamp(on * mark.y, 0.0, 1.0));
	}
"""

const HIDE_KINDS := """
		if (k == 11) {           // scales, in rows that overlap
			vec2 q = vec2(opos.z, an.y > 0.75 ? opos.x : opos.y) / vec2(0.036, 0.03);
			q.y += 0.5 * mod(floor(q.x), 2.0);
			vec2 f = fract(q) - 0.5;
			float close = 1.0 - smoothstep(0.006, 0.02, w);
			float s = smoothstep(0.62, 0.3, length(f + vec2(0.12, 0.0)));
			c *= mix(1.0, (0.62 + 0.5 * s) * (0.88 + 0.24 * hash(floor(q))), close) * (0.9 + 0.2 * grain(opos * 8.0));
			rough = 0.55;
		} else if (k == 12) {    // fleece: tight curls
			vec3 q = opos * 34.0;
			float g = grain(q) * 0.6 + grain(q * 2.1) * 0.4;
			c *= (0.74 + 0.42 * g) * (0.86 + 0.28 * grain(opos * 9.0));
			rough = 1.0;
		} else if (k == 13) {    // feathers, each with a dark edge
			vec2 q = vec2(opos.z * 0.9 + opos.y * 0.4, an.y > 0.75 ? opos.x : opos.y) / vec2(0.034, 0.026);
			q.y += 0.5 * mod(floor(q.x), 2.0);
			vec2 f = fract(q) - 0.5;
			float close = 1.0 - smoothstep(0.005, 0.016, w);
			c *= mix(1.0, (0.7 + 0.42 * smoothstep(0.6, 0.35, length(f + vec2(-0.1, 0.0)))) * (0.92 + 0.16 * hash(floor(q))), close);
			rough = 0.9;
		} else if (k == 14) {    // wet and shining: eyes and noses
			rough = 0.12;
		} else if (k == 15) {    // horn: rings along it
			c *= 0.9 + 0.12 * sin((opos.x + opos.y + opos.z) * 260.0) * near;
			rough = 0.5;
		}
"""

## The land. Vertex colours give the biome; the shader adds patches and grain, bare rock on steep slopes,
## and wet sand along the waterline.
const GROUND := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_tex : filter_linear, repeat_enable;     // where feet have worn the grass away (see Trodden)
uniform vec2 worn_mid = vec2(0.0);
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wet = 0.0;
uniform float soak = 0.0;      // how much water is lying about: fills in the rain, dries slowly after
uniform vec3 sky_top = vec3(0.2, 0.45, 0.85);
uniform vec3 sky_low = vec3(0.7, 0.8, 0.9);
uniform float light = 1.0;
uniform vec3 season = vec3(0.0);   // spring, autumn, winter
varying vec3 col;
varying vec3 wpos;
varying vec3 wnrm;
MEADOW
float trodden(vec2 p) {
	vec2 off = abs(p - worn_mid);
	return textureLod(worn_tex, p / 256.0, 0.0).r * (1.0 - smoothstep(100.0, 112.0, max(off.x, off.y)));
}
void vertex() {
	col = pow(COLOR.rgb, vec3(2.2));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
}

void fragment() {
	vec3 big = texture(noise_tex, wpos.xz * 0.021).rgb;
	vec3 fine = texture(noise_tex, wpos.xz * 0.23).rgb;
	float green = clamp((col.g - max(col.r, col.b)) * 9.0, 0.0, 1.0);
	vec3 c = col;
	// Meadows: wide sweeps of golden and deep green grass, with smaller patches inside them.
	vec3 wide = texture(noise_tex, wpos.xz * 0.0047).rgb;
	c = meadow(c, wide, big, green);
	// Worn earth showing through here and there, with crumbly edges.
	float worn = smoothstep(0.655, 0.72, big.r * 0.62 + wide.b * 0.12 + fine.g * 0.26) * green;
	c = mix(c, vec3(0.23, 0.155, 0.085) * (0.75 + 0.5 * fine.r), worn * 0.8);
	// Paths: pale trampled turf at the edges, packed earth in the middle.
	float feet = trodden(wpos.xz);
	if (feet > 0.02) {
		float rag = feet + (fine.g - 0.5) * 0.3 + (big.r - 0.5) * 0.2;
		c = mix(c, c * vec3(1.35, 1.12, 0.75), smoothstep(0.1, 0.4, rag) * green * 0.7);
		float path = smoothstep(0.42, 0.62, rag) * green;
		vec3 earth = mix(vec3(0.27, 0.19, 0.115), vec3(0.36, 0.27, 0.17), smoothstep(0.55, 0.95, rag)) * (0.82 + 0.36 * fine.r);
		c = mix(c, earth, path * 0.92);
		worn = max(worn, path);
	}
	// In the shade of the grass standing on it, as far out as the grass goes.
	c *= 1.0 - 0.2 * green * (1.0 - worn) * (1.0 - smoothstep(24.0, 52.0, -VERTEX.z)) * (1.0 - season.z);
	// Tiny pebbles, close up.
	float near = 1.0 - smoothstep(10.0, 26.0, -VERTEX.z);
	if (near > 0.01) {
		float peb = smoothstep(0.7, 0.8, textureLod(noise_tex, wpos.xz * 0.37, 0.0).b * 0.6 + textureLod(noise_tex, wpos.zx * 0.53, 0.0).b * 0.45);
		c = mix(c, vec3(0.27, 0.25, 0.22), peb * near * (0.12 + 0.5 * worn) * step(0.0, wpos.y));
	}
	c = settle(c, green * (1.0 - worn * 0.7));
	// Between the tufts: short turf, combed this way and that, and darker down among the roots.
	if (near > 0.01) {
		vec2 comb = wpos.xz + (big.rg - 0.5) * 1.4;
		float turf = textureLod(noise_tex, comb * vec2(2.3, 0.7), 0.0).b * 0.55 + textureLod(noise_tex, comb.yx * vec2(1.9, 0.55) + 0.37, 0.0).b * 0.45;
		c *= mix(1.0, 0.4 + 0.8 * turf, near * green * (1.0 - worn) * (1.0 - season.z));
	}
	c *= 0.78 + 0.44 * fine.b;
	c *= 0.9 + 0.2 * fine.r;
	// Autumn dries the grass and drops leaves in drifts; winter lays snow.
	c = mix(c, c * vec3(1.35, 0.98, 0.62), season.y * 0.6 * green);
	if (season.y > 0.01) {
		vec3 lf = textureLod(noise_tex, wpos.xz * 0.61, 0.0).rgb;
		float litter = smoothstep(0.6, 0.72, lf.b * 0.6 + big.b * 0.45) * green;
		c = mix(c, mix(vec3(0.42, 0.13, 0.03), vec3(0.55, 0.33, 0.05), lf.r), litter * season.y * 0.75);
	}
	if (season.z > 0.01) {
		float lay = smoothstep(0.75, 0.2, wide.g * 0.35 + big.r * 0.4 + fine.g * 0.25 - season.z * 0.42) * step(0.25, wpos.y);
		c = mix(c, vec3(0.8, 0.86, 0.94) * (0.92 + 0.1 * fine.r), lay * season.z * 0.92 * smoothstep(0.6, 0.85, wnrm.y));
	}
	// Steep ground is bare earth and rock.
	float steep = 1.0 - smoothstep(0.72, 0.86, wnrm.y + (fine.r - 0.5) * 0.12);
	if (steep > 0.01) {
		vec3 rock = mix(vec3(0.16, 0.13, 0.10), vec3(0.30, 0.28, 0.26), fine.g);
		rock *= 0.85 + 0.3 * textureLod(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 3.0) * 0.09, 0.0).b;
		c = mix(c, rock, steep * (1.0 - step(0.75, col.b)));
	}
	// Wet sand by the water.
	c *= mix(0.62, 1.0, smoothstep(0.05, 0.55, wpos.y + (fine.r - 0.5) * 0.3));
	// Light dancing on the sea bed.
	if (wpos.y < 0.0) {
		float w1 = textureLod(noise_tex, wpos.xz * 0.16 + TIME * 0.021, 0.0).r;
		float w2 = textureLod(noise_tex, wpos.xz * 0.19 - TIME * 0.017, 0.0).g;
		c *= 1.0 + 2.2 * light * smoothstep(0.08, 0.0, abs(w1 - w2)) * smoothstep(-3.5, -0.2, wpos.y);
	}
	// Shadows of clouds sliding over the land, and dark ground in the rain.
	c *= 1.0 - shade * smoothstep(0.47, 0.62, texture(noise_tex, wpos.xz * 0.0031 + TIME * 0.0016).r);
	float damp = max(wet, soak * 0.7);
	c *= 1.0 - damp * (0.28 + 0.2 * smoothstep(0.5, 0.7, big.g));
	// Puddles in the hollows, most of all where the ground is bare: the sky lies in them.
	if (soak > 0.02 && wnrm.y > 0.965 && wpos.y > 0.35 && season.z < 0.5) {
		float hollow = big.b * 0.5 + wide.r * 0.2 + fine.b * 0.12 + worn * 0.13 + (1.0 - green) * 0.05 + (wnrm.y - 0.985) * 3.0;
		float pool = smoothstep(0.66 - soak * 0.14, 0.7 - soak * 0.14, hollow);
		if (pool > 0.0) {
			vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec2 rip = vec2(0.0);
			if (wet > 0.05) {      // rings where the drops land
				vec2 cell = floor(wpos.xz * 2.6);
				float q = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
				float t = fract(TIME * 1.3 + q * 7.0);
				vec2 at = fract(wpos.xz * 2.6) - 0.3 - 0.4 * vec2(q, fract(q * 17.0));
				rip = normalize(at + 0.001) * smoothstep(0.07, 0.0, abs(length(at) - t * 0.4)) * (1.0 - t) * wet;
			}
			vec3 n = normalize(vec3(rip.x * 0.5, 1.0, rip.y * 0.5));
			vec3 up = reflect(-v, n);
			float fres = 0.12 + 0.88 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
			vec3 sky = mix(sky_low, sky_top, pow(clamp(up.y, 0.0, 1.0), 0.55));
			float cl = textureLod(noise_tex, up.xz / (up.y + 0.16) * 0.06 + TIME * 0.0009, 0.0).r;
			sky = mix(sky, vec3(dot(sky, vec3(0.33)) * 1.35), smoothstep(0.42, 0.62, cl) * 0.6);
			c = mix(c * mix(1.0, 0.55, pool), vec3(0.0), pool * fres * 0.85);
			EMISSION = sky * fres * pool * 0.9;
		}
	}
	ALBEDO = c;
}
"""

## Rock (see Stones). Grain, layers, cracks, lichen, moss and snow all come from where it stands in the world.
const STONE := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;
uniform float light = 1.0;
uniform vec3 season = vec3(0.0);
varying vec3 col;
varying vec3 wpos;
varying vec3 wnrm;
varying float low;
varying flat float ore;
varying flat float solid;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

vec3 three(vec3 p, vec3 b) {
	return texture(noise_tex, p.zy).rgb * b.x + texture(noise_tex, p.xz).rgb * b.y + texture(noise_tex, p.xy).rgb * b.z;
}

void vertex() {
	col = pow(COLOR.rgb, vec3(2.2));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	low = VERTEX.y;
	ore = UV.x;
	solid = UV2.y;
}

void fragment() {
	vec3 b = pow(abs(wnrm), vec3(4.0));
	b /= b.x + b.y + b.z;
	float far = -VERTEX.z;
	float near = 1.0 - smoothstep(14.0, 34.0, far);
	vec3 big = three(wpos * 0.13, b);
	vec3 fine = three(wpos * 0.71 + 0.3, b);
	vec3 c = col;
	float rough = 0.92;
	float metal = 0.0;
	float h = big.r * 0.6 + fine.g * 0.35 + fine.b * 0.12;
	vec3 glow = vec3(0.0);
	int kind = int(ore + 0.5);
	if (solid < 0.5) {
		// Warm and cool patches, faint layers, and cracks that wander across.
		c *= mix(vec3(0.8, 0.79, 0.78), vec3(1.25, 1.14, 0.98), smoothstep(0.32, 0.68, big.r));
		float band = sin(wpos.y * 13.0 + big.g * 9.0 + wpos.x * 1.3);
		c *= 1.0 + 0.09 * band * near;
		c *= 0.78 + 0.44 * fine.b;
		float crack = min(abs(big.g - 0.5) * 1.0, abs(fine.r - 0.52) * 1.7);
		float line = 1.0 - smoothstep(0.004, 0.022, crack);
		c *= 1.0 - 0.6 * line * near;
		h -= line * 0.35;
		// Lichen: pale rings and a few in mustard.
		float spot = smoothstep(0.66, 0.7, fine.g * 0.7 + big.b * 0.35);
		c = mix(c, mix(vec3(0.42, 0.45, 0.36), vec3(0.5, 0.36, 0.09), step(0.52, big.r)), spot * 0.6 * step(ore, 0.5) * near);
		if (kind > 0 && UV.y > 0.0) {
			// Seams of ore threading through the stone.
			float seam = 1.0 - smoothstep(0.0, 0.05, abs(big.b * 0.55 + fine.r * 0.45 - 0.5));
			seam *= smoothstep(0.42, 0.6, big.r + 0.12) * UV.y;
			vec3 vein = kind == 1 ? vec3(0.66, 0.25, 0.08) : (kind == 2 ? vec3(0.62, 0.67, 0.74) : (kind == 3 ? vec3(0.42, 0.13, 0.05) : (kind == 4 ? vec3(0.018, 0.018, 0.022) : (kind == 5 ? vec3(1.0, 0.3, 0.03) : vec3(0.4, 0.62, 1.0)))));
			if (kind == 1) { vein = mix(vein, vec3(0.1, 0.42, 0.31), smoothstep(0.5, 0.62, fine.g)); }
			c = mix(c, vein, seam * 0.9);
			metal = seam * (kind < 4 ? 0.5 : 0.0);
			rough = mix(rough, 0.35, seam);
			if (kind == 5) { glow += vein * seam * (1.5 + 0.6 * sin(TIME * 1.4 + wpos.x * 2.0)); }
			if (kind == 6) { glow += vein * seam * 0.4; }
		}
		if (kind == 7) {     // flint: smooth and glassy where it has split
			rough = 0.28;
			h *= 0.25;
		}
	} else {
		c *= 0.75 + 0.5 * fine.b;
		rough = kind == 4 ? 0.22 : 0.3;
		metal = kind < 4 ? 0.55 : 0.0;
		if (kind == 1) { c = mix(c, vec3(0.12, 0.46, 0.34), smoothstep(0.5, 0.6, big.g * 0.4 + fine.g * 0.62)); }
		if (kind == 3) { c = mix(c, vec3(0.5, 0.22, 0.05), smoothstep(0.45, 0.62, fine.g)); }
		if (kind == 5) { glow += c * (1.7 + 0.5 * sin(TIME * 1.7 + wpos.z * 3.0)); }
		if (kind == 6) { glow += c * 0.75; }
		h *= 0.5;
	}
	// Now and then a face catches the light, so ore is easy to spot.
	if (kind > 0 && kind < 5 && far < 45.0) {
		vec3 cell = floor(wpos * 17.0);
		float r = hash(cell.xz + cell.y * 7.3);
		float wink = smoothstep(0.965, 1.0, sin(TIME * (0.7 + r) + r * 40.0 + dot(VIEW, vec3(9.0, 7.0, 5.0))));
		glow += vec3(1.0, 0.95, 0.85) * wink * step(0.72, r) * (solid > 0.5 ? 0.85 : 0.0) * light;
	}
	// Moss gathers on top, in the cracks first; snow lies over everything in winter.
	float top = wnrm.y + (big.r - 0.5) * 0.9 + (fine.g - 0.5) * 0.35;
	float moss = smoothstep(0.5, 0.72, top) * UV2.x;
	vec3 green = mix(vec3(0.06, 0.12, 0.022), vec3(0.17, 0.26, 0.05), fine.b);
	c = mix(c, mix(green, green * vec3(1.5, 0.95, 0.5), season.y * 0.6), moss * 0.92);
	h += moss * (0.15 + 0.3 * fine.b);
	rough = mix(rough, 1.0, moss);
	if (season.z > 0.01 && wpos.y > -50.0) {
		float snow = smoothstep(0.52, 0.66, top + season.z * 0.12) * season.z;
		c = mix(c, vec3(0.8, 0.86, 0.94), snow);
		glow *= 1.0 - snow;
		rough = mix(rough, 1.0, snow);
		metal *= 1.0 - snow;
	}
	// Damp and dirty at the foot.
	c *= mix(0.5, 1.0, smoothstep(-0.05, 0.32, low));
	c *= 1.0 - 0.35 * wet;
	// Relief, from how the pattern changes across the screen.
	if (near > 0.01) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.16 * near;
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.25, wet * 0.7);
	METALLIC = metal;
	SPECULAR = 0.35;
	EMISSION = glow;
}
"""

## How the sea rises and falls, shared by the water and whatever floats on it.
const SWELL := """
float swell(vec2 p) {
	return sin(p.x * 0.35 + TIME * 1.1) * 0.5 + sin(p.y * 0.28 - TIME * 0.9) * 0.5 + sin((p.x + p.y) * 0.71 + TIME * 1.7) * 0.22;
}
"""

## The sea. COLOR.r is how deep the water is there (0 at the shore, 1 at 6 m).
const WATER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float light = 1.0;
uniform vec3 sky_top = vec3(0.2, 0.45, 0.85);
uniform vec3 sky_low = vec3(0.7, 0.8, 0.9);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_col = vec3(1.0, 0.95, 0.8);
uniform float glow = 0.0;
uniform float sparkle = 1.0;
uniform float rain = 0.0;
uniform float wind = 1.0;
uniform vec3 feet = vec3(0.0, 100.0, 0.0);
varying float depth;
varying vec3 wpos;
varying float crest;
SWELL
void vertex() {
	depth = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	crest = swell(wpos.xz);
	VERTEX.y += crest * mix(0.02, 0.11, min(depth * 2.0, 1.0)) * wind;
}

void fragment() {
	vec2 p = wpos.xz;
	float far = -VERTEX.z;
	// Slopes: the long swell, then two sheets of ripples sliding across each other.
	vec2 slope = vec2(cos(p.x * 0.35 + TIME * 1.1) * 0.35, -cos(p.y * 0.28 - TIME * 0.9) * -0.28) * 0.12;
	vec3 a = texture(noise_tex, p * 0.052 + vec2(TIME * 0.013, TIME * 0.008)).rgb;
	vec3 b = texture(noise_tex, p * 0.121 - vec2(TIME * 0.021, -TIME * 0.013)).rgb;
	vec3 e = texture(noise_tex, p * 0.37 + vec2(-TIME * 0.034, TIME * 0.027)).rgb;
	slope += (a.rg + b.gr - 1.0) * 0.42 * wind + (e.rg - 0.5) * 0.4 * (1.0 - smoothstep(18.0, 60.0, far));
	// Rings spreading from you as you wade.
	vec2 off = p - feet.xz;
	float r = length(off);
	float wade = (1.0 - smoothstep(1.2, 4.2, r)) * step(feet.y, 0.06) * step(-3.0, feet.y);
	float ring = sin(r * 7.5 - TIME * 6.5) * wade;
	slope += off / max(r, 0.05) * ring * 0.35;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	// Turquoise over the sand, then blue, then nearly black.
	vec3 c = mix(vec3(0.06, 0.31, 0.3), vec3(0.014, 0.16, 0.26), smoothstep(0.0, 0.38, depth));
	c = mix(c, vec3(0.006, 0.055, 0.14), smoothstep(0.3, 1.0, depth));
	c *= 0.82 + 0.4 * a.r;
	c += vec3(0.0, 0.07, 0.055) * smoothstep(0.1, 0.9, crest) * smoothstep(0.1, 0.4, depth);     // light through the crests
	// Foam: lines of surf rolling in, a lacy edge at the sand, and white horses out at sea when it blows.
	float lace = smoothstep(0.5, 0.64, b.g * 0.5 + e.b * 0.55);
	float roll = fract(depth * 5.5 + TIME * 0.13 + (a.g - 0.5) * 0.9);
	float surf = smoothstep(0.0, 0.05, roll) * smoothstep(0.2, 0.05, roll) * smoothstep(0.2, 0.05, depth) * smoothstep(0.42, 0.6, a.b * 0.5 + b.r * 0.5) * smoothstep(0.004, 0.03, depth);
	float edge = 1.0 - smoothstep(0.003, 0.016 + 0.006 * sin(TIME * 0.8 + p.x * 0.3 + p.y * 0.2), depth + (b.r - 0.5) * 0.02);
	float horses = smoothstep(0.66, 0.74, a.b * 0.45 + b.r * 0.62) * smoothstep(0.25, 0.6, depth) * smoothstep(0.2, 0.8, crest) * (wind - 0.7);
	float foam = clamp(max(surf * lace * 0.9, edge * (0.35 + 0.65 * lace)) + horses * lace * 0.8 + max(ring, 0.0) * wade * 0.3, 0.0, 1.0);
	// The sky in it, more the lower you look.
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 calm = normalize(vec3(-slope.x * 0.24, 1.0, -slope.y * 0.24));      // a mirror wants smaller waves than the light does
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(calm, v), 0.0, 1.0), 4.0);
	vec3 up = reflect(-v, calm);
	up.y = abs(up.y);
	vec3 sky = mix(sky_low, sky_top, pow(clamp(up.y, 0.0, 1.0), 0.55));
	// The same clouds that are overhead, and the colours round a low sun.
	float cl = textureLod(noise_tex, up.xz / (up.y + 0.16) * 0.06 + TIME * 0.0009, 0.0).r * 0.74 + textureLod(noise_tex, up.xz / (up.y + 0.16) * 0.186 + TIME * 0.0016, 0.0).g * 0.3;
	sky = mix(sky, mix(sky_low, vec3(1.0), 0.6 * light), smoothstep(0.5, 0.68, cl) * smoothstep(0.03, 0.25, up.y) * 0.7 * light);
	float sunny = max(dot(up, sun_dir), 0.0);
	sky = mix(sky, vec3(1.0, 0.42, 0.14), glow * pow(sunny, 3.0) * 0.7) + sun_col * pow(sunny, 90.0) * sparkle * 0.8;
	// The bank stands in it upside down: a dark, broken line of land and trees, close in to the shore.
	float ridge = 0.05 + 0.2 * texture(noise_tex, vec2(atan(up.x, up.z) * 0.62, 0.31)).r + 0.05 * texture(noise_tex, vec2(atan(up.x, up.z) * 3.7, 0.7)).g;
	float bank = smoothstep(ridge + 0.03, ridge - 0.03, up.y) * (1.0 - smoothstep(0.3, 0.95, depth)) * (1.0 - smoothstep(60.0, 110.0, far));
	sky = mix(sky, mix(vec3(0.05, 0.13, 0.05), vec3(0.32, 0.27, 0.17), smoothstep(0.05, 0.0, up.y)) * (0.12 + 0.6 * light), bank * 0.85);
	sky *= 1.0 - rain * 0.35;
	// Rings from raindrops, and glints of sun on the ripples.
	if (rain > 0.01) {
		vec2 cell = floor(p * 1.6);
		float q = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float t = fract(TIME * 1.1 + q * 7.0);
		vec2 at = fract(p * 1.6) - 0.3 - 0.4 * vec2(q, fract(q * 17.0));
		c += vec3(0.35) * light * rain * (1.0 - t) * smoothstep(0.05, 0.0, abs(length(at) - t * 0.35));
	}
	vec3 g2 = texture(noise_tex, p * 0.27 - TIME * 0.026).rgb;
	float glint = smoothstep(0.5, 0.56, e.b * g2.b) * sparkle;
	ALBEDO = mix(c * (1.0 - fres * 0.85), vec3(0.92, 0.96, 0.97), foam);
	EMISSION = sky * fres * 0.85 * (1.0 - foam) + vec3(1.0, 0.95, 0.82) * glint * 0.55;
	ALPHA = clamp(mix(0.42, 0.96, smoothstep(0.0, 0.42, depth)) * smoothstep(-0.002, 0.012, depth + 0.004) + foam * 0.5 + fres * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(0.09, 0.85, foam);
	SPECULAR = 0.5;
}
"""

## Reeds, lily pads and water weed (see Shore).

const SHORE := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform float wind = 1.0;
uniform vec3 season = vec3(0.0);
varying vec3 col;
SWELL
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	col = pow(COLOR.rgb, vec3(2.2));
	float t = TIME * 1.6 + o.x * 0.5 + o.z * 0.4;
	if (UV.x < 0.5) {
		float up = UV.y * UV.y;
		VERTEX += vec3(sin(t) * 0.09 + 0.05, 0.0, cos(t * 0.8) * 0.06) * up * wind;
		col = mix(col, col * vec3(1.7, 1.15, 0.6), max(season.y, season.z) * 0.8);
	} else if (UV.x < 1.5 || UV.x > 2.5) {
		VERTEX.y += swell(o.xz) * 0.02 + 0.012 + sin(t * 1.3 + VERTEX.x * 5.0) * 0.006;
		if (UV.x > 2.5) { VERTEX *= step(0.5, COLOR.a) * step(season.z, 0.4); }
		VERTEX *= 1.0 - 0.9 * smoothstep(0.5, 0.9, season.z);
	} else {
		VERTEX += vec3(sin(t * 0.7 + VERTEX.y * 2.4), 0.0, cos(t * 0.6 + VERTEX.y * 2.0)) * 0.16 * UV.y;
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = col;
	BACKLIGHT = col * 0.35;
}
"""

## Shoals. COLOR of each fish: where it is in its circle, how wide the circle, how fast, and which sort it is.
const FISH := """
shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
varying vec3 col;
void vertex() {
	vec4 me = COLOR;
	float u = UV.x;
	VERTEX.x += sin(TIME * 9.0 * (0.6 + abs(me.z)) + me.x * 9.0 - u * 4.5) * u * u * 0.055;
	float a = TIME * me.z + me.x + sin(TIME * 0.3 + me.x) * 0.4;
	float way = me.z > 0.0 ? 3.14159 : 0.0;
	float turn = -a + way;
	float c = cos(turn);
	float s = sin(turn);
	vec3 v = VERTEX;
	VERTEX = vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s) + vec3(cos(a), sin(TIME * 0.5 + me.x * 3.0) * 0.06, sin(a)) * vec3(me.y, 1.0, me.y);
	NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, NORMAL.z * c - NORMAL.x * s);
	vec3 tint = me.w < 0.4 ? vec3(0.75, 0.85, 0.9) : (me.w < 0.7 ? vec3(1.0, 0.45, 0.12) : vec3(0.95, 0.8, 0.25));
	col = mix(vec3(0.1, 0.14, 0.16), vec3(0.85, 0.85, 0.78), UV.y) * tint;
}
void fragment() { ALBEDO = col; ROUGHNESS = 0.35; }
"""

const LEAP := """
shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
varying vec3 col;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * (0.21 + UV.y * 0.06) + UV.y * 0.47 + fract(o.x * 0.37 + o.z * 0.71);
	float turn = floor(t) * 2.4 + UV.y * 2.0;
	float u = fract(t) / 0.2;
	float on = step(u, 1.0);
	VERTEX *= 1.7;
	VERTEX.x += sin(TIME * 22.0 - UV.x * 4.0) * UV.x * UV.x * 0.06;
	float lean = cos(u * 3.14159) * 1.15;          // nose up, over, and down again
	float y = VERTEX.y * cos(lean) - VERTEX.z * sin(lean);
	float z = VERTEX.y * sin(lean) + VERTEX.z * cos(lean);
	vec3 v = vec3(VERTEX.x, y + sin(u * 3.14159) * 0.85 - 0.15, z + (0.5 - u) * 1.3);
	float c = cos(turn);
	float s = sin(turn);
	VERTEX = vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s) * on;
	col = pow(COLOR.rgb, vec3(2.2)) * vec3(0.8, 0.95, 1.05);
}
void fragment() { ALBEDO = col; ROUGHNESS = 0.2; SPECULAR = 0.7; }
"""

const RIPPLES := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform float light = 1.0;
void vertex() { VERTEX.y += 0.09; }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float a = 0.0;
	for (int k = 0; k < 3; k++) {
		float t = fract(TIME * 0.32 + float(k) / 3.0);
		vec2 at = q - 0.16 * vec2(sin(float(k) * 2.1), cos(float(k) * 2.1));
		a += smoothstep(0.035, 0.0, abs(length(at) - t * 0.85)) * (1.0 - t);
	}
	float bub = 0.0;
	for (int k = 0; k < 5; k++) {
		float t = fract(TIME * 0.8 + float(k) * 0.37);
		vec2 at = q - 0.34 * vec2(sin(float(k) * 2.4 + floor(TIME * 0.8 + float(k) * 0.37)), cos(float(k) * 1.7));
		bub += smoothstep(0.045 * t, 0.03 * t, length(at)) * (1.0 - t);
	}
	ALBEDO = vec3(0.86, 0.94, 0.98) * (0.12 + 0.88 * light);
	ALPHA = clamp(a * 0.7 + bub * 0.6, 0.0, 0.85) * smoothstep(1.0, 0.7, r);
}
"""

## The colours of open grassland, shared by the ground and the grass that stands on it so that one grows out of
## the other: wide sweeps of gold and deep green, with smaller patches inside them.
const MEADOW := """
vec3 meadow(vec3 c, vec3 wide, vec3 big, float green) {
	c = mix(c, c * vec3(1.75, 1.18, 0.62), smoothstep(0.48, 0.72, wide.r) * 0.55 * green);
	c = mix(c, c * vec3(0.5, 0.78, 0.72), smoothstep(0.5, 0.74, wide.g) * 0.6 * green);
	c = mix(c, c * vec3(1.4, 1.08, 0.66), smoothstep(0.5, 0.75, big.r) * 0.55 * green);
	return mix(c, c * vec3(0.55, 0.76, 0.62), smoothstep(0.5, 0.78, big.g) * 0.65 * green);
}
vec3 settle(vec3 c, float green) {
	return mix(c, vec3(dot(c, vec3(0.33))), 0.2 * green) * mix(vec3(1.0), vec3(0.74, 0.66, 0.7), green);
}
"""

## Grass and wild flowers (see Grass). COLOR (per tuft) is the ground's colour there; its alpha picks a flower
## (1 = none). VERTEX runs up the middle of each blade and NORMAL points sideways across it; UV2.x is how wide it is
## there. UV.y is how far up; UV.x says what it is: 0 a blade, 0.25 a blade only seen close by, 0.5 a seed head,
## 0.75 a petal, 1 the middle of a flower.
const GRASS := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_tex : filter_linear, repeat_enable;     // where feet have worn the grass away (see Trodden)
uniform vec2 worn_mid = vec2(0.0);
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wind = 1.0;
uniform vec3 feet = vec3(0.0);
uniform vec3 season = vec3(0.0);
varying vec3 col;
varying float thin;
MEADOW
float trodden(vec2 p) {
	vec2 off = abs(p - worn_mid);
	return textureLod(worn_tex, p / 256.0, 0.0).r * (1.0 - smoothstep(100.0, 112.0, max(off.x, off.y)));
}
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float far = distance(origin, CAMERA_POSITION_WORLD);
	float keep = 1.0 - smoothstep(38.0, 54.0, far);
	float mine = fract(origin.x * 7.31 + origin.z * 3.17);      // each tuft a little different
	if (UV.x > 0.2 && UV.x < 0.3) { keep *= 1.0 - smoothstep(11.0, 17.0, far); }
	if (UV.x > 0.4 && UV.x < 0.6 && mine > 0.16) { keep = 0.0; }
	if (UV.x > 0.4) { keep *= step(season.z, 0.5); }
	// Trodden down along the edges of paths, and gone where most feet go.
	float trod = trodden(origin.xz);
	keep *= 1.0 - smoothstep(0.3, 0.42, trod + (mine - 0.5) * 0.16);
	if (UV.x > 0.4) { keep *= step(trod, 0.12); }
	// What is left further off is broader, so a field looks as full as it does at your feet.
	float broad = UV.x < 0.3 ? 1.0 + 1.5 * smoothstep(8.0, 30.0, far) : 1.0;
	VERTEX = (VERTEX + NORMAL * UV2.x * broad) * keep;
	float up = UV.y * UV.y;
	// Gusts roll across the field in long waves, and every blade shivers on its own.
	float gust = textureLod(noise_tex, origin.xz * 0.011 - vec2(TIME * 0.055, TIME * 0.031), 0.0).r;
	gust = smoothstep(0.35, 0.72, gust);
	float t = TIME * 2.3 + origin.x * 0.6 + origin.z * 0.45 + UV2.y * 5.0;
	vec3 blow = vec3(0.8, 0.0, 0.45) * (0.05 + 0.3 * gust) + vec3(sin(t), 0.0, cos(t * 0.83)) * (0.035 + 0.04 * gust);
	// Leans away from your feet. (The tuft is turned, so turn the push back into its own space.)
	vec2 away = origin.xz - feet.xz;
	float push = (1.0 - smoothstep(0.25, 1.1, length(away))) * step(abs(origin.y - feet.y), 1.2);
	vec2 aside = normalize(away + vec2(0.001));
	vec3 lean = blow * up * wind * keep * 0.8 + vec3(aside.x, 0.0, aside.y) * push * 0.4 * UV.y;
	VERTEX += transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz))) * lean;
	VERTEX.y *= 1.0 - 0.5 * push - 0.18 * gust * UV.y * wind;
	VERTEX.y *= 1.0 - 0.3 * season.z;
	VERTEX.y *= 1.0 - 0.65 * smoothstep(0.05, 0.36, trod);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 wide = textureLod(noise_tex, origin.xz * 0.0047, 0.0).rgb;
	vec3 big = textureLod(noise_tex, origin.xz * 0.021, 0.0).rgb;
	base = settle(meadow(base, wide, big, 1.0), 1.0);
	base *= mix(vec3(0.86, 0.95, 0.9), vec3(1.2, 1.08, 0.85), mine) * (0.88 + 0.24 * UV2.y);
	// Dark and cool among the roots, warm and bright where the light gets to it. Paler where a gust turns it over.
	float lit = mix(UV.y, 0.55, smoothstep(20.0, 50.0, far));
	col = mix(base * vec3(0.42, 0.5, 0.5), base * vec3(1.75, 1.62, 1.2), lit) * (1.0 + 0.32 * gust * UV.y);
	col = mix(col, col * vec3(1.45, 0.98, 0.5), season.y * 0.65);
	col = mix(col, mix(col * vec3(1.1, 1.0, 0.9), vec3(0.75, 0.82, 0.9), UV.y * 0.8), season.z * 0.8);
	thin = UV.y;
	if (UV.x > 0.4) {
		float sort = floor(mine * 5.0 + COLOR.a * 3.0);
		sort = mod(sort, 5.0);
		vec3 petal = sort < 1.0 ? vec3(0.86, 0.86, 0.82) : (sort < 2.0 ? vec3(0.9, 0.62, 0.05) : (sort < 3.0 ? vec3(0.75, 0.07, 0.05) : (sort < 4.0 ? vec3(0.36, 0.2, 0.7) : vec3(0.85, 0.36, 0.55))));
		vec3 heart = sort < 1.0 ? vec3(0.9, 0.6, 0.05) : (sort < 3.0 ? vec3(0.12, 0.07, 0.03) : vec3(0.92, 0.8, 0.3));
		if (UV.x < 0.6) { col = mix(base * 1.2, vec3(0.52, 0.42, 0.2), UV.y); thin = 0.4; }
		else { col = UV.x < 0.9 ? petal * (0.72 + 0.28 * UV2.y) : heart; thin = 0.2; }
	}
	col *= 1.0 - shade * smoothstep(0.47, 0.62, textureLod(noise_tex, origin.xz * 0.0031 + TIME * 0.0016, 0.0).r);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = col;
	BACKLIGHT = col * thin * 0.55;     // the low sun shines through the tips
}
"""

## Buildings, machines, tools, people and animals. COLOR is the paint; UV2.x says what it is made of
## (see MeshKit.KIND) and UV2.y how much it glows. Patterns come from the model's own position, so
## planks, bricks and panels stay the right size on any part.
const SURFACE := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float wet = 0.0;
uniform float lamps = 1.0;     // windows and lamps shine brighter as it gets dark
uniform float rim = 0.1;       // a thin line of sky light round the edges of things
varying vec3 col;
varying vec3 opos;
varying vec3 onrm;
varying flat vec2 kind;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	col = pow(COLOR.rgb, vec3(2.2));
	opos = VERTEX;
	onrm = NORMAL;
	kind = UV2;
}

void fragment() {
	vec3 c = col;
	float rough = 0.85;
	float metal = 0.0;
	float shine = 1.0;
	int k = int(kind.x + 0.5);
	if (k > 0) {
		// Flatten the position onto the face we are looking at.
		vec3 an = abs(onrm);
		vec2 p = an.y > 0.7 ? opos.xz : (an.x > an.z ? opos.zy : opos.xy);
		float w = max(fwidth(p.x), fwidth(p.y));
		float near = 1.0 - smoothstep(0.02, 0.07, w);
		if (k == 1) {            // wood: planks with grain
			vec2 q = an.y > 0.7 ? p.yx : p;
			float row = floor(q.y / 0.24);
			float f = fract(q.y / 0.24);
			float gap = 1.0 - smoothstep(0.0, 0.05 + w * 4.0, min(f, 1.0 - f));
			float grain = sin((q.x * 2.0 + hash(vec2(row, 3.0)) * 9.0) * 3.0 + sin(q.y * 46.0) * 1.3);
			c *= mix(1.0, (0.86 + 0.28 * hash(vec2(row, 1.0))) * (1.0 + 0.06 * grain) * (1.0 - 0.45 * gap), near);
		} else if (k == 2) {     // brick
			float row = floor(p.y / 0.16);
			vec2 q = vec2(p.x / 0.36 + mod(row, 2.0) * 0.5, p.y / 0.16);
			vec2 f = fract(q);
			float m = min(min(f.x, 1.0 - f.x) * 0.36, min(f.y, 1.0 - f.y) * 0.16);
			float mortar = 1.0 - smoothstep(0.006, 0.014 + w, m);
			float tone = 0.8 + 0.42 * hash(floor(q));
			c = mix(c, mix(c * tone, vec3(0.42, 0.38, 0.33), mortar * 0.7), near);
		} else if (k == 3) {     // cut stone
			float row = floor(p.y / 0.42);
			vec2 q = vec2(p.x / (0.62 + 0.2 * hash(vec2(row, 5.0))) + hash(vec2(row, 2.0)), p.y / 0.42);
			vec2 f = fract(q);
			float m = min(min(f.x, 1.0 - f.x) * 0.7, min(f.y, 1.0 - f.y) * 0.42);
			float gap = 1.0 - smoothstep(0.008, 0.03 + w, m);
			c *= mix(1.0, (0.84 + 0.32 * hash(floor(q) + 7.0)) * (1.0 - 0.42 * gap), near);
		} else if (k == 4) {     // metal: panels with seams and rivets
			vec2 q = p / 0.8;
			vec2 f = fract(q);
			float m = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.8;
			float seam = 1.0 - smoothstep(0.004, 0.012 + w, m);
			vec2 r = abs(f - 0.5) * 0.8;
			float rivet = 1.0 - smoothstep(0.014, 0.02 + w, distance(r, vec2(0.34)));
			c *= mix(1.0, (0.94 + 0.12 * hash(floor(q))) * (1.0 - 0.4 * seam) * (1.0 + 0.45 * rivet), near);
			metal = 0.35;
			rough = 0.42;
		} else if (k == 5) {     // thatch: rows of straw
			float row = floor((p.y + p.x * 0.02) / 0.15);
			float f = fract((p.y + p.x * 0.02) / 0.15);
			float straw = hash(vec2(floor(p.x / 0.03), row));
			c *= mix(1.0, (0.72 + 0.45 * straw) * (0.72 + 0.4 * f), near);
			rough = 1.0;
		} else if (k == 6) {     // plaster, concrete, cloth: a little mottling
			float s = hash(floor(p * 14.0)) * 0.5 + hash(floor(p * 5.0)) * 0.5;
			c *= mix(1.0, 0.93 + 0.14 * s, near);
		} else if (k == 7) {     // fur: short strokes, in clumps
			vec2 q = an.x > 0.5 ? opos.zy : (an.y > 0.5 ? opos.zx : opos.xy);
			float close = 1.0 - smoothstep(0.003, 0.016, w);
			q.x += sin(q.y * 37.0) * 0.006;
			float col_ = floor(q.x / 0.011);
			float along = q.y / 0.055 + hash(vec2(col_, 4.0)) * 5.0;
			float tuft = hash(vec2(col_, floor(along)));
			float across = abs(fract(q.x / 0.011) - 0.5) * 2.0;    // each tuft is dark at the root and pale at the tip
			float clump = 0.5 + 0.5 * sin(q.x * 23.0 + sin(q.y * 17.0) * 2.0) * sin(q.y * 29.0 + q.x * 11.0);
			c *= mix(1.0, (0.72 + 0.5 * (1.0 - fract(along))) * (1.08 - 0.22 * across) * (0.86 + 0.28 * tuft), close) * (0.87 + 0.24 * clump);
			rough = 1.0;
		} else if (k == 8) {     // cloth: a weave, and soft folds down it
			float close = 1.0 - smoothstep(0.002, 0.009, w);
			float weave = sin(p.x * 520.0) * sin(p.y * 520.0);
			float fold = sin(atan(opos.x, opos.z) * 9.0 + sin(opos.y * 7.0) * 1.4);
			c *= 1.0 + 0.1 * weave * close + 0.09 * fold * smoothstep(0.5, -0.3, opos.y);
			rough = 0.95;
		} else if (k == 9) {     // rough rock with cracks
			vec2 cell = floor(p / 0.22);
			float d1 = 9.0;
			float d2 = 9.0;
			for (int i = -1; i <= 1; i++) {
				for (int j = -1; j <= 1; j++) {
					vec2 o = vec2(float(i), float(j));
					float d = distance(p / 0.22, cell + o + vec2(hash(cell + o), hash(cell + o + 9.0)));
					if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
				}
			}
			c *= (0.82 + 0.36 * hash(floor(p * 9.0))) * mix(0.45, 1.0, smoothstep(0.02, 0.1 + w * 3.0, d2 - d1));
			rough = 1.0;
		} else if (k == 10) {    // hair: fine strands, with a band of sheen across the crown
			float a = atan(opos.x, opos.z - 0.02);
			float close = 1.0 - smoothstep(0.004, 0.02, w);
			c *= 1.0 + 0.09 * sin(a * 46.0 + sin(opos.y * 30.0) * 1.2) * close + 0.07 * sin(a * 13.0 + opos.y * 17.0);
			c *= 1.0 + 0.3 * smoothstep(0.2, 0.0, abs(onrm.y - 0.55));
			rough = 0.6;
		} else if (k == 11) {    // a window: sky in the glass by day, lamplight behind it by night
			float lit = smoothstep(1.75, 2.35, lamps);
			float streak = smoothstep(0.35, 0.5, fract((p.x + p.y * 0.8) * 0.9)) * (1.0 - smoothstep(0.62, 0.75, fract((p.x + p.y * 0.8) * 0.9)));
			c = mix(vec3(0.07, 0.12, 0.18) + vec3(0.12, 0.17, 0.2) * streak, c, lit);
			shine = 0.05 + 0.45 * lit;
			rough = 0.15;
		}
		// Contact shade where things meet the ground.
		if (k < 7) c *= mix(0.68, 1.0, smoothstep(-0.05, 0.55, opos.y));
	}
	c *= 1.0 - 0.22 * wet;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.3, wet * 0.6);
	METALLIC = metal;
	SPECULAR = 0.4;
	EMISSION = col * kind.y * lamps * shine + (c * 0.7 + vec3(0.02, 0.03, 0.045)) * edge * rim;
}
"""

## The sky: a gradient, sun and moon, drifting clouds, and stars at night. DayNight sets the colours.
const SKY := """
shader_type sky;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.2, 0.45, 0.85);
uniform vec3 horizon : source_color = vec3(0.7, 0.8, 0.9);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform float space = 0.0;
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.8);
uniform float day = 1.0;
uniform float cloudy = 0.0;
uniform float glow = 0.0;      // how red the sky is where the sun is setting or rising

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	float s = max(dot(EYEDIR, sun_dir), 0.0);
	// At dawn and dusk the colour gathers round the sun, and the far side of the sky goes violet.
	if (glow > 0.01) {
		float side = dot(normalize(EYEDIR.xz + vec2(0.0001)), normalize(sun_dir.xz + vec2(0.0001))) * 0.5 + 0.5;
		float low = pow(1.0 - h, 3.0);
		c = mix(c, vec3(0.30, 0.24, 0.42), glow * (1.0 - side) * low * 0.75);
		c = mix(c, vec3(1.0, 0.26, 0.09), glow * pow(side, 2.0) * low * 0.85);
		c = mix(c, vec3(1.0, 0.62, 0.16), glow * pow(side, 5.0) * pow(1.0 - h, 7.0) * 0.95);
	}
	c += sun_col * (pow(s, 6.0) * 0.12 + pow(s, 48.0) * 0.25) * (0.3 + 0.7 * day);
	c += sun_col * smoothstep(0.9988, 0.9994, s) * 6.0 * (1.0 - cloudy);
	if (day < 0.9) {
		float night = 1.0 - smoothstep(0.0, 0.9, day);
		vec3 cell = floor(EYEDIR * 130.0);
		float star = step(0.994, hash(cell)) * smoothstep(0.02, 0.2, h);
		vec3 f = fract(EYEDIR * 130.0) - 0.5;
		star *= smoothstep(0.42, 0.1, length(f)) * (0.6 + 0.4 * sin(TIME * 2.0 + hash(cell + 1.0) * 40.0));
		c += vec3(0.85, 0.9, 1.0) * star * night * 1.5 * (1.0 - cloudy);
		// Fainter, closer stars gathered in a band across the sky.
		float band = 1.0 - smoothstep(0.0, 0.42, abs(dot(EYEDIR, normalize(vec3(0.55, 0.35, -0.76)))));
		float dust = texture(noise_tex, EYEDIR.xz * 0.9 + EYEDIR.y * 0.4).r * 0.7 + texture(noise_tex, EYEDIR.zx * 2.3).g * 0.5;
		c += mix(vec3(0.12, 0.15, 0.32), vec3(0.42, 0.32, 0.5), dust) * band * (1.0 - space * 0.75) * smoothstep(0.35, 0.95, dust) * night * smoothstep(0.0, 0.25, h) * (1.0 - cloudy);
		vec3 cell2 = floor(EYEDIR * 260.0);
		float dim = step(0.982 - band * 0.012, hash(cell2)) * smoothstep(0.5, 0.15, length(fract(EYEDIR * 260.0) - 0.5));
		c += vec3(0.7, 0.8, 1.0) * dim * 0.4 * night * smoothstep(0.05, 0.3, h) * (1.0 - cloudy);
		float m = max(dot(EYEDIR, moon_dir), 0.0);
		c += vec3(0.85, 0.9, 1.0) * (smoothstep(0.9990, 0.9994, m) * 1.1 + pow(m, 60.0) * 0.12) * night;
	}
	if (day < 0.35 && cloudy < 0.6 && space < 0.5) {      // now and then a star falls
		float n = floor(TIME / 6.0);
		float t = (TIME - n * 6.0) / 0.9;
		if (t < 1.0 && hash(vec3(n, 3.0, 7.0)) > 0.35) {
			float az = hash(vec3(n, 1.0, 2.0)) * 6.2832;
			vec3 a = normalize(vec3(cos(az), 0.55 + 0.4 * hash(vec3(n, 5.0, 1.0)), sin(az)));
			vec3 w = normalize(cross(a, vec3(0.0, 1.0, 0.0)) * (hash(vec3(n, 9.0, 4.0)) > 0.5 ? 1.0 : -1.0) - vec3(0.0, 0.55, 0.0));
			vec3 d = EYEDIR - a;
			float along = dot(d, w);
			float off = length(d - w * along);
			float head = t * 0.5;
			float tail = smoothstep(head - 0.2, head, along) * step(along, head);
			c += vec3(0.95, 0.97, 1.0) * tail * smoothstep(0.0035, 0.0, off) * (1.0 - t) * 2.2 * step(0.0, dot(EYEDIR, a));
		}
	}
	// Clouds on a flat ceiling, fading out towards the horizon.
	if (h > 0.02 && space < 0.5) {
		vec2 uv = EYEDIR.xz / (h + 0.16) * 0.06;
		float a = texture(noise_tex, uv + TIME * 0.0009).r;
		float b = texture(noise_tex, uv * 3.1 + TIME * 0.0016).g;
		float d = a * 0.74 + b * 0.3;
		float edge = mix(0.55, 0.26, cloudy);
		float cover = smoothstep(edge, edge + 0.15, d) * smoothstep(0.03, 0.22, h);
		vec3 cloud = mix(mix(top, horizon, 0.6) * 0.9, mix(horizon, vec3(1.0), 0.65 * day), smoothstep(0.92, 0.58, d));
		cloud *= 1.0 - 0.35 * cloudy * smoothstep(0.35, 0.75, d);
		cloud = mix(cloud, vec3(1.0, 0.45, 0.25), glow * 0.45 * smoothstep(0.85, 0.5, d));
		cloud += sun_col * pow(s, 8.0) * 0.25;
		c = mix(c, cloud, cover * mix(0.3, 0.85, day));
	}
	COLOR = c;
}
"""


## Trees and bushes. They sway more the higher up they go, each is its own shade of green, the leaves are
## mottled light and dark, the undersides are shaded, and sun shines through from behind.
const FOLIAGE := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D leaf_tex : filter_linear_mipmap;
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wind = 1.0;
varying vec3 col;
varying vec3 opos;
varying vec3 onrm;
varying float leafy;
varying float snowy;
varying float card;
varying float bare;
uniform vec3 season = vec3(0.0);
uniform float evergreen = 0.0;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.4 + origin.x * 0.31 + origin.z * 0.23;
	float bend = 0.012 * h * (h + 1.5) * wind;
	leafy = clamp((COLOR.g - COLOR.r) * 12.0, 0.0, 1.0);
	opos = VERTEX + origin * 0.37;
	onrm = NORMAL;
	bare = season.z * (1.0 - evergreen);
	VERTEX.x += sin(t) * bend;
	VERTEX.z += sin(t * 0.73 + 1.7) * bend * 0.6;
	// Leaves shiver on their own, the edges of each spray most.
	card = step(1.5, UV.x);
	VERTEX += NORMAL * sin(TIME * 3.1 + VERTEX.x * 5.0 + VERTEX.z * 4.0) * (0.018 + 0.022 * card) * leafy * wind;
	col = pow(COLOR.rgb, vec3(2.2));
	float n = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float m = fract(n * 37.0);
	vec3 tint = mix(vec3(0.72, 0.92, 0.85), vec3(1.45, 1.18, 0.62), n);
	if (m > 0.93) { tint = vec3(2.9, 1.05, 0.35); }          // now and then one is turning gold
	float leaves = leafy * (1.0 - evergreen);
	// Some trees blossom in spring; most turn in autumn, each its own colour; winter thins and frosts them.
	if (n > 0.55) { col = mix(col, vec3(0.82, 0.42, 0.52) * (0.6 + 0.5 * m), leaves * season.x * 0.85); tint = mix(tint, vec3(1.0), season.x); }
	float g = dot(col, vec3(0.3, 0.6, 0.1));
	vec3 fall = m < 0.34 ? vec3(5.2, 1.5, 0.35) : (m < 0.7 ? vec3(5.0, 2.7, 0.35) : vec3(3.4, 2.5, 0.6));
	col = mix(col, g * fall, leaves * season.y * 0.88);
	tint = mix(tint, vec3(1.0), season.y);
	col = mix(col, col * vec3(0.95, 0.7, 0.55), leaves * season.z * 0.8);
	snowy = season.z * (0.35 + 0.65 * leafy);
	col *= mix(vec3(0.9 + 0.2 * n), tint, leafy);
	col *= 1.0 - shade * smoothstep(0.47, 0.62, textureLod(noise_tex, origin.xz * 0.0031 + TIME * 0.0016, 0.0).r);
}

void fragment() {
	vec3 n = normalize(onrm);
	vec2 p = abs(n.y) > 0.6 ? opos.xz : (abs(n.x) > abs(n.z) ? opos.zy : opos.xy);
	vec3 t = texture(noise_tex, p * 0.55).rgb;
	float clump = t.b * 0.65 + t.r * 0.35;
	vec3 c = col;
	// Bark runs in ridges up the trunk; leaves are cut from the picture.
	float ridge = texture(noise_tex, vec2(p.x * 2.6, p.y * 0.32)).b;
	c *= mix(0.62 + 0.72 * ridge, 0.75 + 0.5 * clump, leafy);
	if (card > 0.5) {
		vec2 leaf = texture(leaf_tex, UV - vec2(2.0, 0.0)).rg;
		vec2 px = UV * 512.0;
		float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		// Kept as full far off as close to; in winter the leaves thin out.
		float a = texture(leaf_tex, UV - vec2(2.0, 0.0)).a * (1.0 + min(lod, 3.0) * 0.1);
		if (a < 0.45 + 0.45 * bare * step(0.35, t.g)) { discard; }
		c = col * (0.3 + 1.2 * leaf.r) * (0.88 + 0.26 * clump);
	}
	// Tops catch the sky; undersides sit in their own shade.
	c *= mix(1.0, mix(0.58, 1.18, smoothstep(-0.7, 0.8, n.y)), leafy);
	c = mix(c, vec3(0.82, 0.88, 0.96), snowy * smoothstep(0.15, 0.75, n.y + (t.b - 0.5) * 0.7));
	vec3 vn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n + (t - 0.5) * mix(0.35, 0.5, leafy), 0.0)).xyz);
	NORMAL = vn;
	ALBEDO = c;
	BACKLIGHT = c * vec3(0.7, 0.75, 0.25) * leafy;
	ROUGHNESS = 0.9;
}
"""

## Autumn leaves drifting down round you.
const LEAVES := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
varying vec3 col;
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	vec3 box = vec3(34.0, 12.0, 34.0);
	vec3 p = vec3(hash(id), hash(id + 31.0), hash(id + 77.0)) * box;
	p.y -= TIME * (0.7 + 0.5 * hash(id + 5.0));
	p.x += TIME * 0.6 + sin(TIME * 1.3 + id) * 0.7;
	p.z += cos(TIME * 1.1 + id * 1.7) * 0.7;
	p = mod(p - CAMERA_POSITION_WORLD, box) - box * 0.5 + CAMERA_POSITION_WORLD;
	float a = TIME * 2.4 + id;
	float b = sin(TIME * 1.9 + id * 2.0) * 1.2;
	vec3 v = VERTEX * 0.15;
	v = vec3(v.x * cos(a) - v.y * sin(a) * cos(b), v.y * sin(b), v.x * sin(a) + v.y * cos(a) * cos(b));
	VERTEX = v + p;
	float k = hash(id + 3.0);
	col = k < 0.4 ? vec3(0.62, 0.16, 0.03) : (k < 0.75 ? vec3(0.75, 0.42, 0.05) : vec3(0.4, 0.2, 0.06));
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	if (length((UV - 0.5) * vec2(2.6, 2.0)) > 1.0) { discard; }
	ALBEDO = col;
}
"""

## A waterfall: white water racing down a sheet, thinner at the sides, foaming where it lands.
const FALLS := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float light = 1.0;
varying vec2 at;
void vertex() {
	at = vec2(COLOR.r, COLOR.g);           // across 0 to 1, and down 0 to 1
	VERTEX.z += sin(at.x * 9.0 + TIME * 6.0) * 0.05 * at.y;
}
void fragment() {
	float rush = texture(noise_tex, vec2(at.x * 0.9, at.y * 0.5 - TIME * 0.75)).r;
	float thread = texture(noise_tex, vec2(at.x * 2.6, at.y * 0.35 - TIME * 1.1)).b;
	float foam = smoothstep(0.38, 0.75, rush * 0.55 + thread * 0.55);
	foam = max(foam, smoothstep(0.78, 1.0, at.y));
	ALBEDO = mix(vec3(0.16, 0.42, 0.5), vec3(0.9, 0.95, 0.97), foam) * (0.35 + 0.65 * light);
	float edge = smoothstep(0.0, 0.14, at.x) * smoothstep(1.0, 0.86, at.x);
	ALPHA = clamp(edge * (0.55 + 0.45 * foam), 0.0, 1.0);
	ROUGHNESS = 0.25;
}
"""

## Rain or snow in a box that moves with the camera: each drop falls through it and comes round again.
const RAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords, fog_disabled;
uniform float amount = 0.0;
uniform float snow = 0.0;
uniform float light = 1.0;
varying float a;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 r = fract(sin(vec3(id * 12.9898, id * 78.233, id * 37.719) + 1.0) * 43758.5453);
	vec3 box = vec3(24.0, 15.0, 24.0);
	vec3 p = r * box;
	p.y -= TIME * mix(17.0 + 5.0 * r.x, 1.1 + 0.8 * r.x, snow);
	p.x += TIME * 1.2 + snow * sin(TIME * 0.9 + r.y * 6.3) * 0.7;
	p.z += snow * cos(TIME * 0.7 + r.x * 6.3) * 0.7;
	vec3 cam = CAMERA_POSITION_WORLD;
	p = mod(p - cam, box) - box * 0.5;
	vec3 side = normalize(vec3(p.z, 0.0, -p.x) + vec3(0.0001));
	vec3 up = mix(normalize(vec3(-0.07, 1.0, 0.0)), vec3(0.0, 1.0, 0.0), snow);
	vec2 size = mix(vec2(0.02, 0.7), vec2(0.055), snow);
	float on = step(fract(r.x * 91.7), amount);
	a = smoothstep(0.8, 2.2, length(p)) * on * mix(0.5, 0.9, snow);
	VERTEX = cam + p + (side * (UV.x - 0.5) * size.x + up * (UV.y - 0.5) * size.y) * on;
}

void fragment() {
	float soft = mix(smoothstep(0.0, 0.5, UV.y), smoothstep(0.5, 0.25, distance(UV, vec2(0.5))), snow);
	ALBEDO = mix(vec3(0.72, 0.8, 0.9), vec3(1.0), snow) * light;
	ALPHA = a * soft;
}
"""

## A flock turning slow circles, wings beating then gliding.
const BIRDS := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float id = float(INSTANCE_ID);
	float r = fract(sin(id * 12.9898) * 43758.5453);
	float a = TIME * 0.16 + id * 0.085;
	float wide = 26.0 + 9.0 * sin(TIME * 0.05) + r * 7.0;
	float beat = sin(TIME * 9.0 + id * 1.9) * smoothstep(-0.3, 0.4, sin(TIME * 0.9 + id));
	VERTEX.y += abs(VERTEX.x) * (0.18 + 0.55 * beat);
	float c = cos(a);
	float s = sin(a);
	vec3 v = VERTEX;
	VERTEX = vec3(v.x * c + v.z * s, v.y, v.x * s - v.z * c);
	VERTEX += vec3(c * wide, sin(TIME * 0.3 + id) * 1.5 + r * 4.0, s * wide);
}

void fragment() { ALBEDO = vec3(0.05, 0.055, 0.07); }
"""

const BUTTERFLIES := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 col;

void vertex() {
	float id = float(INSTANCE_ID);
	float r = fract(sin(id * 12.9898) * 43758.5453);
	float t = TIME * (0.7 + 0.3 * r) + id * 3.0;
	float beat = 0.35 + 0.95 * abs(sin(TIME * 11.0 + id * 2.0));
	float x = VERTEX.x;
	VERTEX.x = x * cos(beat);
	VERTEX.y += abs(x) * sin(beat);
	float a = t * 0.9 + sin(t * 1.7);
	vec3 v = VERTEX;
	VERTEX = vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a));
	VERTEX += vec3(sin(t) * 1.6 + sin(t * 2.3) * 0.4, sin(t * 1.9) * 0.35, cos(t * 0.8) * 1.6);
	col = r < 0.35 ? vec3(0.95, 0.5, 0.06) : (r < 0.7 ? vec3(0.85, 0.88, 0.95) : vec3(0.12, 0.35, 0.9));
	col *= UV.x < 0.1 ? 0.12 : (UV.x > 0.9 ? 0.45 : 1.0);
}

void fragment() { ALBEDO = col; }
"""
