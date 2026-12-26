shader_type canvas_item;
// Eats a sprite away in 2x2 pixel blocks, with a glowing rim.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 2.0);
	float n = hash(cell) * 0.7 + UV.y * 0.3;
	float t = progress * 1.15;
	if (n < t) {
		COLOR.a = 0.0;
	} else if (n < t + 0.14 && progress > 0.0) {
		COLOR.rgb = mix(COLOR.rgb, edge_color.rgb, 0.85);
	}
}
