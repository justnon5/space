shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1., .64, .22);
uniform float power = 1.;
uniform float streak = 1.;

void vertex() {
	// Billboard in eye space, retaining scale. Real foreground objects still occlude it.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float halo = .24 * exp(-r * 5.5) + .34 * exp(-r * 17.);
	float beam = exp(-abs(p.y) * 164.) * exp(-abs(p.x) * 4.7) * streak;
	float pin = exp(-r * r * 1600.);
	ALBEDO = (tint * (halo + beam + pin) + vec3(1.0, .90, .72) * pin) * power;
	ALPHA = 1. - smoothstep(.77, 1., r);
}
