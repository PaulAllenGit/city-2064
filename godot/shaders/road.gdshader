// A road tile. `mask` says which sides join another road (1 north -z, 2 east +x, 4 south +z, 8 west -x). Asphalt, a
// glowing kerb on every side that does not join, and a dashed centre line along each joined direction.
shader_type spatial;
uniform int mask = 0;
uniform float day = 0.0;
uniform vec3 kerb : source_color = vec3(0.18, 0.89, 1.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
float band(float d, float w) { float f = max(fwidth(d), 0.001); return 1.0 - smoothstep(w - f, w + f, d); }
void fragment() {
	vec2 p = lp.xz; // -0.5 .. 0.5 across the tile (the mesh is one unit, scaled to the tile)
	bool n = (mask & 1) != 0, e = (mask & 2) != 0, s = (mask & 4) != 0, w = (mask & 8) != 0;
	float k = 0.0;
	if (!n) k = max(k, band(abs(p.y + 0.46), 0.025));
	if (!s) k = max(k, band(abs(p.y - 0.46), 0.025));
	if (!w) k = max(k, band(abs(p.x + 0.46), 0.025));
	if (!e) k = max(k, band(abs(p.x - 0.46), 0.025));
	// dashes: along z for north and south joins, along x for east and west
	float dash = 0.0;
	float dz = step(0.5, fract(p.y * 4.0 + 0.25));
	float dx = step(0.5, fract(p.x * 4.0 + 0.25));
	if ((n && p.y < 0.0) || (s && p.y > 0.0)) dash = max(dash, band(abs(p.x), 0.018) * dz);
	if ((w && p.x < 0.0) || (e && p.x > 0.0)) dash = max(dash, band(abs(p.y), 0.018) * dx);
	if (mask == 0) dash = band(abs(length(p) - 0.22), 0.02);
	ALBEDO = mix(vec3(0.03, 0.025, 0.06), vec3(0.07, 0.07, 0.09), day);
	ROUGHNESS = mix(0.3, 0.8, day);
	METALLIC = mix(0.7, 0.05, day);
	EMISSION = kerb * k * mix(1.1, 0.35, day) + vec3(1.0, 0.85, 0.4) * dash * mix(0.9, 0.5, day);
	ALBEDO += vec3(0.9, 0.85, 0.6) * dash * day * 0.6;
}
