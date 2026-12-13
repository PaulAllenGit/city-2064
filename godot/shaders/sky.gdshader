// From Sky Lanes. City 2064 adds day and night: the colours are set from world.gd, stars and the reflected neon
// fade by day (stars, neon), and a sun disc shows in the light's direction (sun).
// The web version's sky: near-black overhead, violet haze and a warm band of city glow on the horizon, with stars.
// Reflections also see a few big neon signs, so metal, glass and the wet street pick up colour (as the web version's environment map).
shader_type sky;
uniform vec3 top_col : source_color = vec3(0.027, 0.016, 0.059);
uniform vec3 mid_col : source_color = vec3(0.102, 0.043, 0.188);
uniform vec3 hor_col : source_color = vec3(0.204, 0.075, 0.29);
uniform vec3 glow_col : source_color = vec3(0.478, 0.165, 0.471);
uniform float stars = 1.0;
uniform float neon = 1.0;
uniform float sun = 0.0;
uniform vec3 sun_col : source_color = vec3(1.0, 0.92, 0.75);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float sign_at(vec3 d, vec3 c, vec2 size) {
	vec3 n = normalize(c);
	vec3 r = normalize(cross(vec3(0, 1, 0), n));
	vec3 u = cross(n, r);
	float k = dot(d, n);
	if (k < 0.5) return 0.0;
	vec2 p = vec2(dot(d, r), dot(d, u)) / k;
	vec2 q = abs(p) - size;
	return step(max(q.x, q.y), 0.0);
}
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(hor_col, mid_col, smoothstep(0.0, 0.22, y));
	c = mix(c, top_col, smoothstep(0.15, 0.7, y));
	c += glow_col * 0.3 * exp(-abs(y) * 14.0);
	if (LIGHT0_ENABLED && sun > 0.0) {
		float d = dot(EYEDIR, LIGHT0_DIRECTION);
		c += sun_col * sun * (smoothstep(0.9990, 0.9996, d) * 4.0 + pow(max(d, 0.0), 60.0) * 0.35);
	}
	if (AT_CUBEMAP_PASS) {
		vec3 n0 = c;
		c += vec3(0.18, 0.89, 1.0) * sign_at(EYEDIR, vec3(-80, 22, -40), vec2(0.38, 0.07)) * 2.0;
		c += vec3(1.0, 0.31, 0.72) * sign_at(EYEDIR, vec3(70, 26, 50), vec2(0.38, 0.07)) * 2.0;
		c += vec3(1.0, 0.64, 0.23) * sign_at(EYEDIR, vec3(20, 14, -90), vec2(0.3, 0.04)) * 2.0;
		c += vec3(0.56, 0.59, 0.85) * sign_at(EYEDIR, vec3(0, 120, 0), vec2(0.3, 0.3));
		c = mix(n0, c, neon);
	} else if (y > 0.08) {
		vec2 g = vec2(atan(EYEDIR.x, EYEDIR.z) * 120.0, asin(y) * 120.0);
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 f = fract(g) - vec2(hash(cell + 1.3), hash(cell + 2.7)) * 0.6 - 0.2;
		float star = step(0.985, h) * smoothstep(0.12, 0.0, length(f));
		c += vec3(0.91, 0.89, 1.0) * star * (0.5 + 0.5 * hash(cell + 5.0)) * stars;
	}
	COLOR = c;
}
