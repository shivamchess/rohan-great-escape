shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.76, 0.92, 1.0, 0.28);

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float streak = smoothstep(0.46, 0.50, UV.x + UV.y * 0.45) * (1.0 - smoothstep(0.56, 0.60, UV.x + UV.y * 0.45));
	ALBEDO = mix(glass_tint.rgb, vec3(1.0, 0.98, 0.92), fres * 0.7 + streak * 0.45);
	ROUGHNESS = 0.05;
	METALLIC = 0.15;
	SPECULAR = 1.0;
	ALPHA = clamp(glass_tint.a + fres * 0.35 + streak * 0.18, 0.18, 0.78);
}
