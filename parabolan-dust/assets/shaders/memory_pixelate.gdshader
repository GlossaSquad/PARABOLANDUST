shader_type canvas_item;

// Low-memory world pixelation shader:
// Instead of culling/removing objects, distant/peripheral areas and high-memory rooms
// degrade into coarser pixel blocks with subtle retro color quantization.

uniform float base_pixel_size : hint_range(1.0, 8.0) = 2.0;
uniform float memory_load : hint_range(0.0, 1.0) = 0.35;
uniform float edge_degradation : hint_range(0.0, 4.0) = 2.0;
uniform float color_steps : hint_range(8.0, 64.0) = 28.0;

void fragment() {
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 centered = UV - vec2(0.5, 0.52);
	float dist_edge = clamp(length(centered) * 1.45, 0.0, 1.0);

	// Coarser pixels at periphery / higher room memory load
	float px = floor(base_pixel_size + memory_load * 1.8 + dist_edge * edge_degradation);
	px = max(px, 1.0);

	vec2 grid = max(tex_size / px, vec2(1.0));
	vec2 snapped_uv = (floor(UV * grid) + 0.5) / grid;
	vec4 col = texture(TEXTURE, snapped_uv);

	// Subtle PS1-style color quantization
	col.rgb = floor(col.rgb * color_steps + 0.5) / color_steps;
	COLOR = col;
}
