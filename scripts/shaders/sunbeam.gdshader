shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.91, 0.68, 0.14);

void fragment() {
	float along = smoothstep(0.0, 0.18, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	float side = 1.0 - smoothstep(0.15, 0.5, abs(UV.x - 0.5));
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.7 + UV.y * 5.0);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * along * side * shimmer;
}
