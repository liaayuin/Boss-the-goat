shader_type sky;
// Procedural sky: gradient, sun disc + glow, drifting fbm clouds lit by the sun. No textures.
uniform vec3 top_color : source_color = vec3(0.16, 0.30, 0.62);
uniform vec3 horizon_color : source_color = vec3(0.93, 0.72, 0.52);
uniform vec3 ground_color : source_color = vec3(0.45, 0.40, 0.36);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.58);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.93, 0.86);
uniform vec3 cloud_shadow : source_color = vec3(0.55, 0.55, 0.65);
uniform float coverage = 0.5;
uniform float cloud_speed = 0.012;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}
void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, -1.0, 1.0);
	vec3 col = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.55));
	col = mix(col, ground_color, smoothstep(0.0, -0.25, up));
	float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
	col += sun_color * (pow(sd, 700.0) * 3.0 + pow(sd, 12.0) * 0.35 + pow(sd, 3.0) * 0.12);
	if (up > 0.0) {
		vec2 uv = dir.xz / (up + 0.18) * 0.9 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float d = fbm(uv);
		float c = smoothstep(1.0 - coverage, 1.0 - coverage + 0.25, d);
		float lit = clamp(fbm(uv + LIGHT0_DIRECTION.xz * 0.15) - d + 0.5, 0.0, 1.0);
		vec3 ccol = mix(cloud_shadow, cloud_color, lit);
		ccol += sun_color * pow(sd, 6.0) * 0.4;
		col = mix(col, ccol, c * smoothstep(0.0, 0.18, up));
	}
	COLOR = col;
}
