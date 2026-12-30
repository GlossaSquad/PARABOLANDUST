shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec3 holo_tint : source_color = vec3(0.22, 0.92, 1.0);
uniform float tint_mix : hint_range(0.0, 1.0) = 0.58;
uniform float opacity : hint_range(0.0, 1.0) = 0.85;
uniform float scanline_density : hint_range(10.0, 140.0) = 68.0;
uniform float glitch_strength : hint_range(0.0, 0.08) = 0.014;

void fragment() {
	vec2 uv = UV;
	// Occasional horizontal hologram scan glitch
	float band = floor(uv.y * 18.0 + floor(TIME * 6.0));
	float rnd = fract(sin(band * 127.1 + floor(TIME * 9.0) * 311.7) * 43758.5453);
	if (rnd > 0.90) {
		uv.x += (rnd - 0.95) * 2.0 * glitch_strength;
	}
	vec4 tex = texture(albedo_tex, uv);
	if (tex.a < 0.35) {
		discard;
	}
	float scan = 0.72 + 0.28 * sin(uv.y * scanline_density - TIME * 12.0);
	float flicker = 0.90 + 0.10 * sin(TIME * 31.0) * sin(TIME * 13.7);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 boosted = mix(tex.rgb, holo_tint * (0.55 + lum * 0.85), tint_mix);
	// Bright moving scan highlight bar
	float sweep = smoothstep(0.08, 0.0, abs(fract(uv.y - TIME * 0.45) - 0.5));
	ALBEDO = boosted * scan + holo_tint * sweep * 0.35;
	ALPHA = clamp(tex.a * opacity * scan * flicker, 0.0, 1.0);
}
