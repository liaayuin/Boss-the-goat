shader_type spatial;
render_mode cull_disabled;
// Instanced grass blades: wind sway, bends away from up to two characters, base-to-tip gradient.
uniform float sway = 0.20;
uniform float gust = 1.0;
uniform vec3 push_a = vec3(0.0, -1000.0, 0.0);
uniform vec3 push_b = vec3(0.0, -1000.0, 0.0);
uniform float push_radius = 1.7;
uniform float blade_height = 0.55;
varying vec3 tint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float k = clamp(VERTEX.y / blade_height, 0.0, 1.0);
	k = k * k;
	float ph = dot(base.xz, vec2(0.35, 0.27));
	float w = sin(TIME * 2.0 + ph) + 0.6 * sin(TIME * 4.3 + ph * 1.7);
	vec2 off = vec2(w * sway * gust, w * sway * gust * 0.5);
	float press = 0.0;
	for (int i = 0; i < 2; i++) {
		vec3 p = (i == 0) ? push_a : push_b;
		vec2 d = base.xz - p.xz;
		float f = 1.0 - smoothstep(0.0, push_radius, length(d));
		off += normalize(d + vec2(0.0001)) * f * 0.6;
		press = max(press, f);
	}
	vec3 world_off = vec3(off.x * k, -press * 0.28 * k, off.y * k);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * world_off;
	tint = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	vec3 c = tint * mix(0.50, 1.25, UV.y);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	vec3 up_v = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up_v, 0.85));
}
