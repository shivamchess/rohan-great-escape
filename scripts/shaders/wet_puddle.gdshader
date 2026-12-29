shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform sampler2D noise_tex : hint_default_white;
uniform vec4 tint_color : source_color = vec4(0.62, 0.88, 1.0, 0.58);
uniform float ripple_speed : hint_range(0.05, 1.5) = 0.35;

void fragment() {
	vec2 uv_a = UV * 2.4 + vec2(TIME * ripple_speed * 0.14, TIME * ripple_speed * 0.08);
	vec2 uv_b = UV * 3.1 - vec2(TIME * ripple_speed * 0.09, -TIME * ripple_speed * 0.12);
	float n1 = texture(noise_tex, uv_a).r;
	float n2 = texture(noise_tex, uv_b).r;
	float ripple = (n1 + n2) * 0.5;

	// Radial soft puddle edge mask
	vec2 p = (UV - 0.5) * 2.0;
	float edge = 1.0 - smoothstep(0.52, 0.96, length(p) + (ripple - 0.5) * 0.18);

	// Fresnel-like glossy sheen
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(tint_color.rgb, vec3(0.95, 0.99, 1.0), fresnel * 0.65 + ripple * 0.25);
	METALLIC = 0.12;
	ROUGHNESS = 0.06;
	SPECULAR = 0.92;
	ALPHA = edge * clamp(tint_color.a + fresnel * 0.32, 0.0, 0.88);
}
