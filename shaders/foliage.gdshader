shader_type spatial;
render_mode cull_disabled;
// Tree/shrub leaf cards: alpha-cut leaf texture, wind sway, soft "rounded" lighting.
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(2.0);
uniform float sway = 0.10;
uniform float gust = 1.0;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float ph = dot(origin.xz, vec2(0.21, 0.17));
	float w = sin(TIME * 1.5 + ph + wp.y * 0.3) + 0.5 * sin(TIME * 3.1 + ph * 2.3 + wp.x * 0.5);
	float k = 0.35 + 0.65 * clamp(VERTEX.y * 0.1, 0.0, 1.0);
	VERTEX.x += w * sway * gust * k;
	VERTEX.z += w * sway * gust * k * 0.6;
}
void fragment() {
	vec4 t = texture(leaf_tex, UV * uv_scale);
	ALBEDO = t.rgb * tint.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.18;
	ROUGHNESS = 0.85;
	vec3 up_v = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up_v, 0.8));
}
