shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Animated water / pools: layered ripples, fresnel, shallow-to-deep tint, soft shore foam (UV.x across the ribbon, 0..1).
uniform vec4 shallow_color : source_color = vec4(0.30, 0.55, 0.62, 0.75);
uniform vec4 deep_color : source_color = vec4(0.05, 0.20, 0.30, 0.95);
uniform float flow_speed = 0.6;
uniform vec2 flow_dir = vec2(1.0, 0.2);
uniform float ripple_scale = 1.0;
uniform float foam_amount = 1.0;
uniform float glow = 0.0;
varying vec3 wpos;
float h(vec2 p, float t) {
	float v = sin(p.x * 1.7 + t * 1.3) * 0.5 + sin(p.y * 2.3 - t * 1.1) * 0.5;
	v += sin((p.x + p.y) * 3.1 + t * 2.0) * 0.35 + sin((p.x - p.y) * 4.7 - t * 1.7) * 0.25;
	return v;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float t = TIME * flow_speed;
	vec2 p = (wpos.xz + flow_dir * t * 0.8) * ripple_scale;
	float e = 0.08;
	float dx = h(p + vec2(e, 0.0), t) - h(p - vec2(e, 0.0), t);
	float dz = h(p + vec2(0.0, e), t) - h(p - vec2(0.0, e), t);
	vec3 n = normalize(vec3(-dx * 0.35, 1.0, -dz * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float edge = abs(UV.x - 0.5) * 2.0;
	vec4 col = mix(shallow_color, deep_color, smoothstep(0.0, 0.8, 1.0 - edge));
	float foam = smoothstep(0.82, 1.0, edge + (h(p * 2.0, t) * 0.05)) * foam_amount;
	ALBEDO = mix(col.rgb, vec3(0.95), foam * 0.8);
	ALBEDO = mix(ALBEDO, vec3(0.8, 0.9, 1.0), fres * 0.35);
	EMISSION = col.rgb * glow;
	ALPHA = clamp(mix(col.a, 1.0, foam * 0.7), 0.0, 1.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	METALLIC = 0.1;
}
