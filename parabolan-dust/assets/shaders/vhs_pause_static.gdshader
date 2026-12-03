shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float static_intensity : hint_range(0.0, 1.0) = 0.28;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.35;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	// Coarse VHS static grain
	vec2 grain_uv = floor(uv * vec2(320.0, 200.0));
	float n = hash12(grain_uv + vec2(floor(time_sec * 30.0) * 17.3, floor(time_sec * 24.0) * 9.1));

	// Moving VHS tracking noise bands (top/bottom + slow drift bar)
	float band_pos = fract(time_sec * 0.14);
	float drift_band = smoothstep(0.06, 0.0, abs(uv.y - band_pos));
	float bottom_band = smoothstep(0.90, 1.0, uv.y) * (0.5 + 0.5 * hash12(vec2(floor(uv.y * 120.0), floor(time_sec * 20.0))));
	float tracking = clamp(drift_band * 0.65 + bottom_band * 0.9, 0.0, 1.0);

	// Horizontal scanlines
	float scan = sin(uv.y * 420.0) * 0.5 + 0.5;
	float scan_darken = mix(1.0, 0.72, scan * scanline_strength);

	// Combine dark translucent freeze-wash + bright white/gray VHS snow
	float snow = mix(n * static_intensity, n * 0.85, tracking);
	vec3 col = vec3(snow * 0.95, snow * 1.0, snow * 0.98) * scan_darken;
	float alpha = clamp(0.28 + snow * 0.75 + tracking * 0.25, 0.0, 0.82);
	COLOR = vec4(col, alpha);
}
