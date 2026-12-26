shader_type canvas_item;

void fragment() {
	float d = length((UV - 0.5) * vec2(1.25, 1.1));
	COLOR = vec4(0.01, 0.0, 0.03, smoothstep(0.42, 0.85, d) * 0.75);
}
