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
static func material(name: String) -> ShaderMaterial:
	if not _cache.has(name):
		var sh := Shader.new()
		sh.code = {"ground": GROUND, "water": WATER, "grass": GRASS, "surface": SURFACE, "sky": SKY}[name]
		var m := ShaderMaterial.new()
		m.shader = sh
		if name in ["ground", "water", "sky"]:
			m.set_shader_parameter("noise_tex", noise())
		_cache[name] = m
	return _cache[name]


## The land. Vertex colours give the biome; the shader adds patches and grain, bare rock on steep slopes,
## and wet sand along the waterline.
const GROUND := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 col;
varying vec3 wpos;
varying vec3 wnrm;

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
	// Patches of drier and lusher grass, then fine grain close up.
	c = mix(c, c * vec3(1.35, 1.05, 0.7), smoothstep(0.5, 0.78, big.r) * 0.5 * green);
	c = mix(c, c * vec3(0.62, 0.8, 0.66), smoothstep(0.5, 0.8, big.g) * 0.6 * green);
	c = mix(c, vec3(dot(c, vec3(0.33))), 0.2 * green) * mix(vec3(1.0), vec3(0.74, 0.66, 0.7), green);
	c *= 0.78 + 0.44 * fine.b;
	c *= 0.9 + 0.2 * fine.r;
	// Steep ground is bare earth and rock.
	float steep = 1.0 - smoothstep(0.72, 0.86, wnrm.y + (fine.r - 0.5) * 0.12);
	vec3 rock = mix(vec3(0.16, 0.13, 0.10), vec3(0.30, 0.28, 0.26), fine.g);
	rock *= 0.85 + 0.3 * texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 3.0) * 0.09).b;
	c = mix(c, rock, steep * (1.0 - step(0.75, col.b)));
	// Wet sand by the water.
	c *= mix(0.62, 1.0, smoothstep(0.05, 0.55, wpos.y + (fine.r - 0.5) * 0.3));
	ALBEDO = c;
}
"""

## The sea. COLOR.r is how deep the water is there (0 at the shore, 1 at 6 m).
const WATER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float light = 1.0;
varying float depth;
varying vec3 wpos;

void vertex() {
	depth = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = min(depth * 3.0, 1.0);
	VERTEX.y += (sin(wpos.x * 0.35 + TIME * 1.1) + sin(wpos.z * 0.28 - TIME * 0.9)) * 0.05 * a;
}

void fragment() {
	vec2 uv = wpos.xz * 0.05;
	vec2 a = texture(noise_tex, uv + vec2(TIME * 0.012, TIME * 0.008)).rg;
	vec2 b = texture(noise_tex, uv * 2.3 - vec2(TIME * 0.018, -TIME * 0.011)).rg;
	vec2 bump = (a + b - 1.0);
	vec3 n = normalize(vec3(bump.x * 0.5, 1.0, bump.y * 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 shallow = vec3(0.10, 0.46, 0.46);
	vec3 deep = vec3(0.012, 0.085, 0.20);
	vec3 c = mix(shallow, deep, smoothstep(0.0, 0.6, depth));
	c *= 0.85 + 0.5 * a.x * b.y;
	// Foam: a line that breathes in and out at the shore, and a few flecks further out.
	float edge = 0.035 + 0.02 * sin(TIME * 0.8 + wpos.x * 0.3 + wpos.z * 0.2);
	float foam = 1.0 - smoothstep(edge * 0.5, edge + 0.03, depth + (a.r - 0.5) * 0.08);
	foam = max(foam, smoothstep(0.66, 0.74, b.r * 0.6 + a.g * 0.5) * 0.35 * (1.0 - smoothstep(0.1, 0.5, depth)));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	c = mix(c, vec3(0.42, 0.58, 0.72) * light, fres * 0.6);
	ALBEDO = mix(c, vec3(0.9, 0.95, 0.96), foam);
	ALPHA = clamp(mix(0.55, 0.95, smoothstep(0.0, 0.35, depth)) + foam * 0.4 + fres * 0.3, 0.0, 1.0);
	ROUGHNESS = mix(0.12, 0.8, foam);
	SPECULAR = 0.55;
}
"""

## Grass tufts. COLOR (per tuft) is the ground's colour there; its alpha picks a flower (1 = none).
## UV.y is height up the blade; UV.x = 1 marks the flower head, which only shows on flowering tufts.
const GRASS := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
varying vec3 col;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float far = distance(origin, CAMERA_POSITION_WORLD);
	float keep = 1.0 - smoothstep(38.0, 52.0, far);
	bool flower = COLOR.a < 0.95;
	if (UV.x > 0.5 && !flower) { keep = 0.0; }
	VERTEX *= keep;
	float t = TIME * 1.7 + origin.x * 0.35 + origin.z * 0.27;
	float gust = 0.6 + 0.4 * sin(TIME * 0.4 + origin.x * 0.05);
	VERTEX.x += sin(t) * 0.11 * UV.y * UV.y * gust * keep;
	VERTEX.z += cos(t * 0.8) * 0.07 * UV.y * UV.y * gust * keep;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	col = mix(base * 0.42, base * vec3(1.05, 0.92, 0.62), UV.y);
	if (UV.x > 0.5) {
		col = COLOR.a < 0.3 ? vec3(0.95, 0.72, 0.08) : (COLOR.a < 0.6 ? vec3(0.85, 0.85, 0.82) : vec3(0.62, 0.2, 0.62));
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = col;
}
"""

## Buildings, machines, tools, people and animals. COLOR is the paint; UV2.x says what it is made of
## (see MeshKit.KIND) and UV2.y how much it glows. Patterns come from the model's own position, so
## planks, bricks and panels stay the right size on any part.
const SURFACE := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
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
		}
		// Contact shade where things meet the ground.
		c *= mix(0.68, 1.0, smoothstep(-0.05, 0.55, opos.y));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
	EMISSION = col * kind.y;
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
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.8);
uniform float day = 1.0;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	float s = max(dot(EYEDIR, sun_dir), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.12 + pow(s, 48.0) * 0.25) * (0.3 + 0.7 * day);
	c += sun_col * smoothstep(0.9988, 0.9994, s) * 6.0;
	if (day < 0.9) {
		float night = 1.0 - smoothstep(0.0, 0.9, day);
		vec3 cell = floor(EYEDIR * 130.0);
		float star = step(0.994, hash(cell)) * smoothstep(0.02, 0.2, h);
		vec3 f = fract(EYEDIR * 130.0) - 0.5;
		star *= smoothstep(0.42, 0.1, length(f)) * (0.6 + 0.4 * sin(TIME * 2.0 + hash(cell + 1.0) * 40.0));
		c += vec3(0.85, 0.9, 1.0) * star * night;
		float m = max(dot(EYEDIR, moon_dir), 0.0);
		c += vec3(0.85, 0.9, 1.0) * (smoothstep(0.9990, 0.9994, m) * 1.1 + pow(m, 60.0) * 0.12) * night;
	}
	// Clouds on a flat ceiling, fading out towards the horizon.
	if (h > 0.02) {
		vec2 uv = EYEDIR.xz / (h + 0.16) * 0.06;
		float a = texture(noise_tex, uv + TIME * 0.0009).r;
		float b = texture(noise_tex, uv * 3.1 + TIME * 0.0016).g;
		float d = a * 0.74 + b * 0.3;
		float cover = smoothstep(0.55, 0.7, d) * smoothstep(0.03, 0.22, h);
		vec3 cloud = mix(mix(top, horizon, 0.6) * 0.9, mix(horizon, vec3(1.0), 0.65 * day), smoothstep(0.92, 0.58, d));
		cloud += sun_col * pow(s, 8.0) * 0.25;
		c = mix(c, cloud, cover * mix(0.3, 0.85, day));
	}
	COLOR = c;
}
"""
