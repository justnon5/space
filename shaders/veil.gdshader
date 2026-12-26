shader_type canvas_item;
render_mode unshaded;
uniform float opacity = 1.0;
uniform float cover = 0.0;
uniform bool flight = false;

void fragment() {
	vec2 uv = SCREEN_UV;
	float side = 1.0 - smoothstep(0.04, 0.64, uv.x);
	float floor_light = pow(uv.y, 6.0);
	float edges = pow(abs(uv.y * 2.0 - 1.0), 6.0);
	float a = 0.87 * side + 0.31 * floor_light + 0.08 * edges;
	if (flight) {
		a = (0.23 + 0.56 * pow(abs(uv.x * 2.0 - 1.0), 3.0)) * edges + 0.46 * floor_light;
	}
	COLOR = vec4(vec3(0.009, 0.026, 0.051), mix(clamp(a, 0.0, 0.965), 1.0, cover) * opacity);
}
