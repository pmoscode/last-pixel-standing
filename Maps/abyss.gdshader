shader_type canvas_item;
render_mode unshaded;
// What lies beyond the walls: drifting void (0), black water (1) or lava (2).
uniform vec4 tint : source_color = vec4(0.1, 0.06, 0.16, 1.0);
uniform int mode = 0;
varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world / 4.0);
	vec3 col = tint.rgb * 0.25;
	if (mode == 0) {
		vec2 cell = floor((p + vec2(0.0, floor(TIME * 3.0))) / 3.0);
		float h = hash(cell);
		col += tint.rgb * step(0.985, h) * (0.6 + 1.4 * abs(sin(TIME * 0.7 + h * 900.0)));
	} else {
		float speed = mode == 1 ? 0.35 : 0.22;
		float n = noise(p * vec2(0.05, 0.11) + vec2(TIME * speed, 0.0));
		n = n * 0.6 + 0.4 * noise(p * vec2(0.13, 0.21) - vec2(TIME * speed * 0.8, TIME * 0.1));
		n = floor(n * 9.0) / 9.0;
		if (mode == 1) {
			col = tint.rgb * (0.35 + 0.5 * n) + vec3(0.1, 0.35, 0.35) * step(0.77, n);
		} else {
			col = mix(tint.rgb * vec3(0.16, 0.10, 0.2), tint.rgb * 0.8, smoothstep(0.35, 0.7, n));
			col += vec3(0.9, 0.55, 0.1) * step(0.77, n);
		}
	}
	COLOR = vec4(col, 1.0);
}
