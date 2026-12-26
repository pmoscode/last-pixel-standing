shader_type canvas_item;
// Dissolves the picture into growing black blocks (amount 0 = clean, 1 = gone).
uniform float amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float size = mix(1.0, 24.0, amount);
	vec2 res = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 uv = amount > 0.0 ? (floor(UV * res / size) + 0.5) * size / res : UV;
	COLOR = texture(TEXTURE, uv);
	float cell = hash(floor(UV * res / 24.0));
	COLOR.rgb *= step(amount * 1.02, cell) * (1.0 - amount * 0.6);
}
