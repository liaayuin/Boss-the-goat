shader_type canvas_item;
// Cinematic finishing: soft vignette, gentle warm grade, light film grain.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float vignette = 0.32;
uniform float grain = 0.025;
uniform vec3 tint : source_color = vec3(1.02, 1.0, 0.97);
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec2 q = SCREEN_UV - 0.5;
	float v = smoothstep(0.85, 0.2, length(q * vec2(1.0, 0.9)));
	c *= mix(1.0 - vignette, 1.0, v);
	c *= tint;
	float g = fract(sin(dot(SCREEN_UV * 900.0 + vec2(TIME), vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
