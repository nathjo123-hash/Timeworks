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
		sh.code = {"ground": GROUND, "water": WATER, "grass": GRASS, "surface": SURFACE, "sky": SKY, "foliage": FOLIAGE,
			"rain": RAIN, "birds": BIRDS, "butterflies": BUTTERFLIES}[name]
		var m := ShaderMaterial.new()
		m.shader = sh
		if name in ["ground", "water", "sky", "grass", "foliage"]:
			m.set_shader_parameter("noise_tex", noise())
		_cache[name] = m
	return _cache[name]


## Tells the land, plants, sea and buildings about the light and weather: daylight, cloud and rain from 0 to 1,
## and where you stand (grass leans away from your feet).
static func weather(light: float, cloud: float, rain: float, at: Vector3) -> void:
	var shade := light * (1.0 - cloud) * 0.42
	for id in ["ground", "grass", "foliage"]:
		material(id).set_shader_parameter("shade", shade)
	material("ground").set_shader_parameter("wet", rain)
	material("ground").set_shader_parameter("light", light)
	material("surface").set_shader_parameter("wet", rain)
	material("surface").set_shader_parameter("rim", 0.05 + 0.2 * light * (1.0 - cloud * 0.6))
	material("surface").set_shader_parameter("lamps", 1.0 + 1.6 * (1.0 - light))
	material("water").set_shader_parameter("rain", rain)
	material("water").set_shader_parameter("sparkle", light * (1.0 - cloud))
	material("grass").set_shader_parameter("feet", at)
	for id in ["grass", "foliage"]:
		material(id).set_shader_parameter("wind", 1.0 + rain * 1.2 + cloud * 0.4)


## The land. Vertex colours give the biome; the shader adds patches and grain, bare rock on steep slopes,
## and wet sand along the waterline.
const GROUND := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wet = 0.0;
uniform float light = 1.0;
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
	// Meadows: wide sweeps of golden and deep green grass, with smaller patches inside them.
	vec3 wide = texture(noise_tex, wpos.xz * 0.0047).rgb;
	c = mix(c, c * vec3(1.75, 1.18, 0.62), smoothstep(0.48, 0.72, wide.r) * 0.55 * green);
	c = mix(c, c * vec3(0.5, 0.78, 0.72), smoothstep(0.5, 0.74, wide.g) * 0.6 * green);
	c = mix(c, c * vec3(1.4, 1.08, 0.66), smoothstep(0.5, 0.75, big.r) * 0.55 * green);
	c = mix(c, c * vec3(0.55, 0.76, 0.62), smoothstep(0.5, 0.78, big.g) * 0.65 * green);
	// Worn earth showing through here and there, with crumbly edges.
	float worn = smoothstep(0.655, 0.72, big.r * 0.62 + wide.b * 0.12 + fine.g * 0.26) * green;
	c = mix(c, vec3(0.23, 0.155, 0.085) * (0.75 + 0.5 * fine.r), worn * 0.8);
	// Tiny pebbles, close up.
	float near = 1.0 - smoothstep(10.0, 26.0, -VERTEX.z);
	if (near > 0.01) {
		float peb = smoothstep(0.7, 0.8, textureLod(noise_tex, wpos.xz * 0.37, 0.0).b * 0.6 + textureLod(noise_tex, wpos.zx * 0.53, 0.0).b * 0.45);
		c = mix(c, vec3(0.27, 0.25, 0.22), peb * near * (0.12 + 0.5 * worn) * step(0.0, wpos.y));
	}
	c = mix(c, vec3(dot(c, vec3(0.33))), 0.2 * green) * mix(vec3(1.0), vec3(0.74, 0.66, 0.7), green);
	c *= 0.78 + 0.44 * fine.b;
	c *= 0.9 + 0.2 * fine.r;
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
	c *= 1.0 - wet * (0.28 + 0.2 * smoothstep(0.5, 0.7, big.g));
	ALBEDO = c;
}
"""

## The sea. COLOR.r is how deep the water is there (0 at the shore, 1 at 6 m).
const WATER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float light = 1.0;
uniform float sparkle = 1.0;
uniform float rain = 0.0;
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
	// Rings from raindrops, and glints of sun on the ripples.
	if (rain > 0.01) {
		vec2 cell = floor(wpos.xz * 1.6);
		float r = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float t = fract(TIME * 1.1 + r * 7.0);
		vec2 q = fract(wpos.xz * 1.6) - 0.3 - 0.4 * vec2(r, fract(r * 17.0));
		c += vec3(0.35) * light * rain * (1.0 - t) * smoothstep(0.05, 0.0, abs(length(q) - t * 0.35));
	}
	vec3 g1 = texture(noise_tex, wpos.xz * 0.31 + TIME * 0.03).rgb;
	vec3 g2 = texture(noise_tex, wpos.xz * 0.27 - TIME * 0.026).rgb;
	c += vec3(1.0, 0.97, 0.86) * sparkle * smoothstep(0.42, 0.5, g1.b * g2.b) * 0.8;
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
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wind = 1.0;
uniform vec3 feet = vec3(0.0);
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
	VERTEX.x += sin(t) * 0.11 * UV.y * UV.y * gust * keep * wind;
	VERTEX.z += cos(t * 0.8) * 0.07 * UV.y * UV.y * gust * keep * wind;
	// Leans away from your feet. (The tuft is turned, so turn the push back into its own space.)
	vec2 away = origin.xz - feet.xz;
	float push = (1.0 - smoothstep(0.25, 1.1, length(away))) * step(abs(origin.y - feet.y), 1.2);
	vec3 lean = vec3(normalize(away + vec2(0.001)).x, 0.0, normalize(away + vec2(0.001)).y) * push * 0.45 * UV.y;
	VERTEX += transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz))) * lean;
	VERTEX.y *= 1.0 - 0.45 * push;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	// Matches the sweeps of gold and deep green in the ground under it.
	vec3 wide = textureLod(noise_tex, origin.xz * 0.0047, 0.0).rgb;
	vec3 big = textureLod(noise_tex, origin.xz * 0.021, 0.0).rgb;
	base = mix(base, base * vec3(1.75, 1.18, 0.62), smoothstep(0.48, 0.72, wide.r) * 0.7);
	base = mix(base, base * vec3(0.55, 0.8, 0.7), smoothstep(0.5, 0.74, wide.g) * 0.6);
	base = mix(base, base * vec3(1.4, 1.05, 0.6), smoothstep(0.5, 0.75, big.r) * 0.5);
	col = mix(base * 0.38, base * vec3(1.12, 1.0, 0.66), UV.y);
	if (UV.x > 0.5) {
		col = COLOR.a < 0.3 ? vec3(0.95, 0.72, 0.08) : (COLOR.a < 0.6 ? vec3(0.85, 0.85, 0.82) : (fract(origin.x * 3.7) < 0.5 ? vec3(0.62, 0.2, 0.62) : vec3(0.8, 0.12, 0.1)));
	}
	col *= 1.0 - shade * smoothstep(0.47, 0.62, textureLod(noise_tex, origin.xz * 0.0031 + TIME * 0.0016, 0.0).r);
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
	c *= 1.0 - 0.22 * wet;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.3, wet * 0.6);
	METALLIC = metal;
	SPECULAR = 0.4;
	EMISSION = col * kind.y * lamps + (c * 0.7 + vec3(0.02, 0.03, 0.045)) * edge * rim;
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
		c += mix(vec3(0.12, 0.15, 0.32), vec3(0.42, 0.32, 0.5), dust) * band * smoothstep(0.35, 0.95, dust) * night * smoothstep(0.0, 0.25, h) * (1.0 - cloudy);
		vec3 cell2 = floor(EYEDIR * 260.0);
		float dim = step(0.982 - band * 0.012, hash(cell2)) * smoothstep(0.5, 0.15, length(fract(EYEDIR * 260.0) - 0.5));
		c += vec3(0.7, 0.8, 1.0) * dim * 0.4 * night * smoothstep(0.05, 0.3, h) * (1.0 - cloudy);
		float m = max(dot(EYEDIR, moon_dir), 0.0);
		c += vec3(0.85, 0.9, 1.0) * (smoothstep(0.9990, 0.9994, m) * 1.1 + pow(m, 60.0) * 0.12) * night;
	}
	// Clouds on a flat ceiling, fading out towards the horizon.
	if (h > 0.02) {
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
uniform float shade = 0.0;     // how strong the shadows of passing clouds are
uniform float wind = 1.0;
varying vec3 col;
varying vec3 opos;
varying vec3 onrm;
varying float leafy;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.4 + origin.x * 0.31 + origin.z * 0.23;
	float bend = 0.012 * h * (h + 1.5) * wind;
	leafy = clamp((COLOR.g - COLOR.r) * 12.0, 0.0, 1.0);
	opos = VERTEX + origin * 0.37;
	onrm = NORMAL;
	VERTEX.x += sin(t) * bend;
	VERTEX.z += sin(t * 0.73 + 1.7) * bend * 0.6;
	// Leaves shiver on their own.
	VERTEX += NORMAL * sin(TIME * 3.1 + VERTEX.x * 5.0 + VERTEX.z * 4.0) * 0.018 * leafy * wind;
	col = pow(COLOR.rgb, vec3(2.2));
	float n = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float m = fract(n * 37.0);
	vec3 tint = mix(vec3(0.72, 0.92, 0.85), vec3(1.45, 1.18, 0.62), n);
	if (m > 0.93) { tint = vec3(2.9, 1.05, 0.35); }          // now and then one is turning gold
	col *= mix(vec3(0.9 + 0.2 * n), tint, leafy);
	col *= 1.0 - shade * smoothstep(0.47, 0.62, textureLod(noise_tex, origin.xz * 0.0031 + TIME * 0.0016, 0.0).r);
}

void fragment() {
	vec3 n = normalize(onrm);
	vec2 p = abs(n.y) > 0.6 ? opos.xz : (abs(n.x) > abs(n.z) ? opos.zy : opos.xy);
	vec3 t = texture(noise_tex, p * 0.55).rgb;
	float clump = t.b * 0.65 + t.r * 0.35;
	vec3 c = col;
	c *= mix(0.85 + 0.3 * t.b, 0.55 + 0.95 * clump, leafy);
	// Tops catch the sky; undersides sit in their own shade.
	c *= mix(1.0, mix(0.5, 1.2, smoothstep(-0.7, 0.8, n.y)), leafy);
	vec3 vn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n + (t - 0.5) * 0.9 * leafy, 0.0)).xyz);
	NORMAL = vn;
	ALBEDO = c;
	BACKLIGHT = c * vec3(0.7, 0.75, 0.25) * leafy;
	ROUGHNESS = 0.9;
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
