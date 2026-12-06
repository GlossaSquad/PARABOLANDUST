shader_type canvas_item;

uniform float open_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_steps : hint_range(24.0, 256.0) = 96.0;

void fragment() {
	vec2 b_uv = (UV - vec2(0.06, 0.04)) / vec2(0.88, 0.92);

	if (b_uv.x < 0.0 || b_uv.x > 1.0 || b_uv.y < 0.0 || b_uv.y > 1.0) {
		if (b_uv.x >= -0.025 && b_uv.x <= 1.025 && b_uv.y >= -0.022 && b_uv.y <= 1.022) {
			COLOR = vec4(0.18, 0.19, 0.22, 0.85);
		} else {
			COLOR = vec4(0.0);
		}
	} else {
		// Hinge on the right edge so the handle side swings inward into the room
		float u_hinge = 1.0 - b_uv.x;
		float ang = clamp(open_amount, 0.0, 1.0) * 1.28;
		float door_w = max(0.14, cos(ang));

		if (u_hinge > door_w) {
			// Dark doorway gap revealed behind the swinging door
			COLOR = vec4(0.01, 0.01, 0.015, 0.95);
		} else {
			float du_hinge = u_hinge / door_w;
			float du = 1.0 - du_hinge;
			float pinch = open_amount * 0.16 * du_hinge;
			float y_span = max(0.18, 1.0 - pinch * 2.0);
			float dv = (b_uv.y - pinch) / y_span;

			if (dv < 0.0 || dv > 1.0) {
				COLOR = vec4(0.01, 0.01, 0.015, 0.95);
			} else {
				vec2 p_uv = floor(vec2(du, dv) * pixel_steps) / pixel_steps;
				vec4 tex = texture(TEXTURE, p_uv);
				float shade = mix(1.0, 0.48, open_amount * du_hinge);
				COLOR = vec4(tex.rgb * shade, tex.a);
			}
		}
	}
}
