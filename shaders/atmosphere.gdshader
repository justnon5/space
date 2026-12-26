shader_type spatial;
render_mode cull_front, blend_add, unshaded, depth_draw_never, shadows_disabled;
// Render the far side of the shell. The planet depth masks the inner disk.
uniform vec3 hue : source_color = vec3(.34,.70,1.);
uniform vec3 sunlight = vec3(-.7,.72,.44);
uniform float shell_ratio = 1.065;
varying vec3 world_position;
varying vec3 center;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	center = MODEL_MATRIX[3].xyz;
}
void fragment() {
	vec3 ray = normalize(world_position - CAMERA_POSITION_WORLD);
	vec3 axis = CAMERA_POSITION_WORLD - center;
	vec3 tangent = axis - ray * dot(axis, ray);
	float radius = length(world_position - center) / shell_ratio;
	float height = max(0., length(tangent) / radius - 1.);
	float day = smoothstep(-.48,.67,dot(normalize(tangent),normalize(sunlight)));
	float edge = exp(-height * 151.) * .42 + exp(-height * 53.) * .15;
	ALBEDO = mix(hue,vec3(.85,.94,1.), exp(-height * 220.)*.57) * (.22 + day * .95);
	ALPHA = edge * (1. - smoothstep(.038, shell_ratio - 1., height));
}
