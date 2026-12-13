// The ground: dark wet street metal at night, pale concrete by day. Inside the district, a faint line round every
// tile; at the district's edge a glowing border; outside it (land not yet opened) a little darker.
shader_type spatial;
uniform float half_size = 32.0; // the district's half width in world units
uniform float tile = 4.0;
uniform float day = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = max(abs(wp.x), abs(wp.z));
	float inside = step(edge, half_size);
	vec2 d = abs(fract(wp.xz / tile + 0.5) - 0.5) * tile;
	vec2 fw = fwidth(wp.xz) * 1.2;
	float line = max(1.0 - smoothstep(0.0, fw.x + 0.02, d.x), 1.0 - smoothstep(0.0, fw.y + 0.02, d.y)) * inside;
	float border = 1.0 - smoothstep(0.0, max(fwidth(edge) * 1.5, 0.08), abs(edge - half_size));
	vec3 night = vec3(0.047, 0.027, 0.094) * mix(0.6, 1.0, inside);
	vec3 dayc = vec3(0.17, 0.19, 0.24) * mix(0.7, 1.0, inside);
	ALBEDO = mix(night, dayc, day);
	METALLIC = mix(0.88, 0.35, day);
	ROUGHNESS = mix(0.2, 0.55, day);
	EMISSION = vec3(0.35, 0.24, 0.72) * line * mix(0.35, 0.12, day) + vec3(0.18, 0.89, 1.0) * border * mix(1.2, 0.6, day);
}
