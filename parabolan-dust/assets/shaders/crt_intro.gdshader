shader_type canvas_item;

uniform float crt_strength : hint_range(0.0, 1.0) = 1.0;
uniform float curvature : hint_range(0.0, 0.25) = 0.02;
uniform float scanline_opacity : hint_range(0.0, 0.6) = 0.18;
uniform float scanline_count : hint_range(120.0, 720.0) = 360.0;
uniform float aberration : hint_range(0.0, 0.01) = 0.0014;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.24;
uniform float flicker_amount : hint_range(0.0, 0.08) = 0.01;

vec2 warp_uv(vec2 uv, float amt) {
	vec2 centered = uv * 2.0 - 1.0;
	vec2 offset = centered.yx / 4.2;
	centered += centered * offset * offset * amt * 6.0;
	return centered * 0.5 + 0.5;
}

void fragment() {
	vec2 uv = warp_uv(UV, curvature * crt_strength);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.02, 0.02, 0.02, 1.0) * COLOR.a;
	} else {
		float ab = aberration * crt_strength;
		float r = texture(TEXTURE, uv + vec2(ab, 0.0)).r;
		float g = texture(TEXTURE, uv).g;
		float b = texture(TEXTURE, uv - vec2(ab, 0.0)).b;
		vec3 col = vec3(r, g, b);

		// Horizontal scanlines
		float scan = sin(uv.y * scanline_count * 3.14159265) * 0.5 + 0.5;
		col *= mix(1.0, 1.0 - scanline_opacity * (1.0 - scan), crt_strength);

		// Subtle rolling beam + phosphor flicker
		float roll = sin(uv.y * 8.0 - TIME * 2.2) * 0.5 + 0.5;
		col += vec3(0.015, 0.022, 0.018) * roll * crt_strength;
		float flicker = 1.0 + sin(TIME * 48.0) * flicker_amount * crt_strength;
		col *= flicker;

		// Corner vignette
		vec2 vig = uv * (1.0 - uv.yx);
		float vig_factor = clamp(pow(vig.x * vig.y * 16.0, 0.25), 0.0, 1.0);
		col *= mix(1.0, mix(1.0 - vignette_strength, 1.0, vig_factor), crt_strength);

		COLOR = vec4(col, 1.0) * COLOR;
	}
}
