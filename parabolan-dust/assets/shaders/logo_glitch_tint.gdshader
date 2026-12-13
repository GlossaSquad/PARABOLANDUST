shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float time_sec = 0.0;
uniform float glitch_strength : hint_range(0.0, 1.0) = 0.50;
uniform float line_thickness : hint_range(0.0, 4.0) = 1.65;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float t_step = floor(time_sec * 14.0);
	float pulse = step(0.80, hash11(t_step * 1.37)) * glitch_strength;

	// Horizontal glitch slice shift
	float slice_id = floor(uv.y * 14.0);
	float slice_rnd = hash11(slice_id * 19.7 + t_step * 7.13) - 0.5;
	float x_shift = slice_rnd * 0.055 * pulse;
	vec2 guv = vec2(clamp(uv.x + x_shift, 0.0, 1.0), uv.y);

	// RGB chromatic split with thickened strokes
	float rgb_off = (0.003 + 0.012 * pulse) * glitch_strength;
	vec2 uvr = vec2(clamp(guv.x + rgb_off, 0.0, 1.0), guv.y);
	vec2 uvg = guv;
	vec2 uvb = vec2(clamp(guv.x - rgb_off, 0.0, 1.0), guv.y);
	vec2 o = px * line_thickness;

	float mr = texture(TEXTURE, uvr).a;
	float mg = texture(TEXTURE, uvg).a;
	float mb = texture(TEXTURE, uvb).a;
	vec2 dirs[8] = vec2[8](
		vec2(o.x, 0.0), vec2(-o.x, 0.0), vec2(0.0, o.y), vec2(0.0, -o.y),
		vec2(o.x, o.y) * 0.75, vec2(-o.x, o.y) * 0.75,
		vec2(o.x, -o.y) * 0.75, vec2(-o.x, -o.y) * 0.75
	);
	for (int i = 0; i < 8; i++) {
		vec2 d = dirs[i];
		mr = max(mr, texture(TEXTURE, clamp(uvr + d, vec2(0.0), vec2(1.0))).a);
		mg = max(mg, texture(TEXTURE, clamp(uvg + d, vec2(0.0), vec2(1.0))).a);
		mb = max(mb, texture(TEXTURE, clamp(uvb + d, vec2(0.0), vec2(1.0))).a);
	}
	mr = clamp(mr * 1.95, 0.0, 1.0);
	mg = clamp(mg * 1.95, 0.0, 1.0);
	mb = clamp(mb * 1.95, 0.0, 1.0);

	float scan = mix(0.88, 1.0, sin(uv.y * 160.0 + time_sec * 6.0) * 0.5 + 0.5);
	vec3 col = vec3(mr, mg, mb) * tint_color.rgb * scan;
	float alpha = max(mg, max(mr, mb) * 0.85) * tint_color.a * COLOR.a;
	COLOR = vec4(col, alpha);
}
