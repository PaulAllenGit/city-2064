// From Sky Lanes. City 2064 adds `day` (0 night, 1 noon): walls lighten towards day_col and windows dim.
// Tower walls, ported from the web version's towerM: crisp, evenly sized windows drawn from the wall's position,
// about three in ten lit in warm white, cyan, pink or cream, unlit ones faintly violet, and far ones fading to an even glow.
// Works for single meshes and MultiMesh instances alike (MODEL_MATRIX includes the instance).
//
// style picks a look (concepts from 10 December, compared in the game with --buildings=N):
//   0  the web version's look (as before)
//   1  crisp edges: the same windows, plus thin lit lines on every corner and roof edge, and a little more wall contrast
//   2  glass: a glossy blue-black curtain wall; whole floors or single panes lit, the odd pane in its own colour; bright corners
//   3  framed: lighter piers and floor slabs round deep window bays, matte, so every building has a clear outline
shader_type spatial;
uniform vec3 base : source_color = vec3(0.078, 0.063, 0.188); // 0x141030
uniform vec3 roof : source_color = vec3(0.071, 0.051, 0.157); // 0x120d28
uniform float lit = 0.95;
uniform int style = 0;
uniform vec3 edge_col : source_color = vec3(0.62, 0.55, 1.0);
uniform float edge_k = 1.0; // how bright the glass style's outline is (low towers on the ladder trial: dim)
uniform float mono = 0.0; // 1 turns the building into one dim colour (the calmer city round the grid, item 31)
uniform vec3 mono_col : source_color = vec3(0.45, 0.42, 0.7);
uniform float day = 0.0;
uniform vec3 day_col : source_color = vec3(0.55, 0.6, 0.72);
uniform vec3 wall_tint : source_color = vec3(1.0, 1.0, 1.0); // multiplies the walls, so homes and work read apart by day
varying vec3 gw; // world position
varying vec3 gl; // position from the building's centre
varying vec3 gn; // object normal
varying float gh; // building height (twice the centre's height)
varying vec3 half_size; // half the building's size
float ghash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	gw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gl = gw - c;
	gn = NORMAL;
	gh = c.y * 2.0;
	half_size = 0.5 * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}
// 1 on a line of width w along an edge at distance d, smoothed by one pixel
float line(float d, float w) { float f = max(fwidth(d), 0.0005); return 1.0 - smoothstep(w - f, w + f, d); }
void fragment() {
	bool top = abs(gn.y) > 0.5;
	bool gx = abs(gn.x) > 0.5;
	// distances to the nearest vertical corner and to the roof edge
	float across = top ? min(half_size.x - abs(gl.x), half_size.z - abs(gl.z)) : (gx ? half_size.z - abs(gl.z) : half_size.x - abs(gl.x));
	float below_roof = half_size.y - gl.y;
	if (style == 0) {
		if (top) {
			ALBEDO = roof; ROUGHNESS = 0.6; METALLIC = 0.3;
		} else {
			ALBEDO = base; ROUGHNESS = 0.34; METALLIC = 0.55;
			float face = gx ? (gn.x > 0.0 ? 1.0 : 2.0) : (gn.z > 0.0 ? 3.0 : 4.0);
			vec2 g = vec2((gx ? gl.z : gl.x) / 0.55, gw.y / 0.7);
			vec2 gc = floor(g), gf = fract(g), fw = max(fwidth(g), vec2(0.001));
			float m = smoothstep(0.2 - fw.x, 0.2 + fw.x, gf.x) * (1.0 - smoothstep(0.8 - fw.x, 0.8 + fw.x, gf.x))
				* smoothstep(0.26 - fw.y, 0.26 + fw.y, gf.y) * (1.0 - smoothstep(0.76 - fw.y, 0.76 + fw.y, gf.y));
			vec2 s = floor(gw.xz - gl.xz + 0.5) + face * 17.0;
			float h1 = ghash(gc + s), h2 = ghash(gc * 1.7 + s + 3.1), h3 = ghash(gc + s + 9.4);
			float on = step(0.69, h1);
			vec3 wc = h2 < 0.46 ? vec3(1.0, 0.8, 0.52) : h2 < 0.7 ? vec3(0.5, 0.88, 1.0) : h2 < 0.88 ? vec3(1.0, 0.5, 0.82) : vec3(1.0, 0.95, 0.86);
			float near = 1.0 - smoothstep(0.3, 0.9, max(fw.x, fw.y));
			float wall = step(0.6, gw.y) * step(gw.y, gh - 0.85);
			vec3 win = wc * (m * on * (0.4 + 0.6 * h3) * near) + vec3(0.09, 0.08, 0.2) * (m * (1.0 - on) * near) + vec3(1.0, 0.78, 0.72) * (0.055 * (1.0 - near));
			EMISSION = win * lit * wall;
		}
	} else {
	float face = gx ? (gn.x > 0.0 ? 1.0 : 2.0) : (gn.z > 0.0 ? 3.0 : 4.0);
	vec2 s = floor(gw.xz - gl.xz + 0.5) + face * 17.0;
	float u = gx ? gl.z : gl.x;
	float wall = step(0.6, gw.y) * step(gw.y, gh - 0.85);
	if (style == 1) {
		// crisp edges
		float edge = max(line(across, 0.09), line(below_roof, 0.09));
		if (top) {
			ALBEDO = roof * 0.8; ROUGHNESS = 0.5; METALLIC = 0.3;
			EMISSION = edge_col * line(across, 0.09) * 0.9;
		} else {
		ALBEDO = base * 0.75; ROUGHNESS = 0.28; METALLIC = 0.6;
		vec2 g = vec2(u / 0.55, gw.y / 0.7);
		vec2 gc = floor(g), gf = fract(g), fw = max(fwidth(g), vec2(0.001));
		float m = smoothstep(0.18 - fw.x, 0.18 + fw.x, gf.x) * (1.0 - smoothstep(0.82 - fw.x, 0.82 + fw.x, gf.x))
			* smoothstep(0.22 - fw.y, 0.22 + fw.y, gf.y) * (1.0 - smoothstep(0.78 - fw.y, 0.78 + fw.y, gf.y));
		float h1 = ghash(gc + s), h2 = ghash(gc * 1.7 + s + 3.1), h3 = ghash(gc + s + 9.4);
		float on = step(0.66, h1);
		vec3 wc = h2 < 0.46 ? vec3(1.0, 0.8, 0.52) : h2 < 0.7 ? vec3(0.5, 0.88, 1.0) : h2 < 0.88 ? vec3(1.0, 0.5, 0.82) : vec3(1.0, 0.95, 0.86);
		float near = 1.0 - smoothstep(0.3, 0.9, max(fw.x, fw.y));
		vec3 win = wc * (m * on * (0.55 + 0.6 * h3) * near) + vec3(0.07, 0.06, 0.17) * (m * (1.0 - on) * near) + vec3(1.0, 0.78, 0.72) * (0.05 * (1.0 - near));
		EMISSION = win * lit * wall * (1.0 - edge) + edge_col * edge * 0.75;
		}
	} else if (style == 2) {
		// glass curtain wall. Each floor is a row of panes between thin mullions. A floor is either lit right
		// across (about one in six), has a few panes lit on their own, or is dark; lit panes vary in brightness,
		// and now and then one has a colour of its own (pink, orange or green)
		if (top) {
			ALBEDO = vec3(0.05, 0.05, 0.1); ROUGHNESS = 0.5; METALLIC = 0.4;
			EMISSION = vec3(0.4, 0.9, 1.0) * line(across, 0.08) * 0.8 * edge_k;
		} else {
		// deep enough that the sky's reflection doesn't wash the windows out on the phone's renderer
		ALBEDO = vec3(0.01, 0.015, 0.04); ROUGHNESS = 0.1; METALLIC = 0.8; SPECULAR = 0.3;
		float fy = gw.y / 0.7;
		float floor_n = floor(fy), ff = fract(fy), fwy = max(fwidth(fy), 0.001);
		float band = smoothstep(0.12 - fwy, 0.12 + fwy, ff) * (1.0 - smoothstep(0.88 - fwy, 0.88 + fwy, ff));
		float px = u / 0.9; // panes 0.9 wide
		float pane = floor(px);
		float mull = 1.0 - line(abs(fract(px) - 0.5) * 0.9, 0.025);
		float hf = ghash(vec2(floor_n, 1.0) + s); // the floor's mood
		float ht = ghash(vec2(floor_n * 1.3, 7.0) + s); // the floor's tint
		float hp = ghash(vec2(pane, floor_n) + s * 1.37); // this pane
		float hq = ghash(vec2(pane * 2.1, floor_n * 0.7) + s + 5.3); // this pane's colour and brightness
		float on;
		if (hf < 0.16) {
			on = step(0.06, hp); // a whole floor, the odd pane dark
		} else if (hf < 0.72) {
			on = step(0.8, hp); // single panes here and there
		} else {
			on = 0.0;
		}
		vec3 tint = ht < 0.55 ? vec3(0.55, 0.9, 1.0) : vec3(1.0, 0.85, 0.65);
		vec3 wc = tint;
		if (hq < 0.05) { wc = vec3(1.0, 0.3, 0.75); }
		else if (hq < 0.09) { wc = vec3(1.0, 0.55, 0.12); }
		else if (hq < 0.12) { wc = vec3(0.4, 1.0, 0.35); }
		float bright = 0.55 + 0.6 * fract(hq * 7.3);
		float near = 1.0 - smoothstep(0.3, 0.9, fwy);
		float edge = max(line(across, 0.08), line(below_roof, 0.08));
		EMISSION = wc * band * on * bright * mull * near * 1.5 * lit * wall + vec3(0.05, 0.08, 0.16) * band * (1.0 - on) * near * wall
			+ vec3(1.0, 0.85, 0.7) * (0.05 * (1.0 - near)) * wall
			+ vec3(0.4, 0.9, 1.0) * edge * 0.8 * edge_k;
		}
	} else {
		// framed: lighter piers and floor slabs, deep window bays
		vec3 frame = vec3(0.2, 0.17, 0.33);
		if (top) {
			ALBEDO = frame * 0.7; ROUGHNESS = 0.8; METALLIC = 0.0;
			EMISSION = frame * 0.25 * line(across, 0.18);
		} else {
		vec2 g = vec2(u / 0.73, gw.y / 0.7);
		vec2 gc = floor(g), gf = fract(g), fw = max(fwidth(g), vec2(0.001));
		float bay = smoothstep(0.14 - fw.x, 0.14 + fw.x, gf.x) * (1.0 - smoothstep(0.86 - fw.x, 0.86 + fw.x, gf.x))
			* smoothstep(0.2 - fw.y, 0.2 + fw.y, gf.y) * (1.0 - smoothstep(0.9 - fw.y, 0.9 + fw.y, gf.y));
		float pier = line(across, 0.16); // wider corner piers
		bay *= 1.0 - pier;
		float h1 = ghash(gc + s), h2 = ghash(gc * 1.7 + s + 3.1), h3 = ghash(gc + s + 9.4);
		float on = step(0.64, h1);
		vec3 wc = h2 < 0.46 ? vec3(1.0, 0.78, 0.48) : h2 < 0.7 ? vec3(0.45, 0.86, 1.0) : h2 < 0.88 ? vec3(1.0, 0.45, 0.8) : vec3(1.0, 0.95, 0.86);
		float near = 1.0 - smoothstep(0.3, 0.9, max(fw.x, fw.y));
		ALBEDO = mix(frame, vec3(0.015, 0.012, 0.04), bay * near);
		ROUGHNESS = mix(0.75, 0.15, bay);
		METALLIC = mix(0.0, 0.6, bay);
		// the frame catches a little light of its own so outlines stay clear at night
		EMISSION = frame * 0.18 * (1.0 - bay) + wc * (bay * on * (0.5 + 0.6 * h3) * near) * lit * wall
			+ vec3(1.0, 0.78, 0.72) * (0.05 * (1.0 - near)) * wall;
		}
	}
	}
	if (mono > 0.0) {
		EMISSION = mix(EMISSION, vec3(dot(EMISSION, vec3(0.3, 0.59, 0.11))) * mono_col, mono);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.333))) * mono_col, mono);
	}
	ALBEDO = mix(ALBEDO, day_col * wall_tint, day * 0.4);
	ROUGHNESS = mix(ROUGHNESS, 0.55, day * 0.5);
	EMISSION *= mix(1.0, 0.18, day);
}
