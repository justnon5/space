shader_type canvas_item;
render_mode unshaded;

// Orthographic rays in the ship's chart frame. +Z is altitude. The transform
// to texel centers matches the CPU sampler at both boundaries of the grid.
uniform sampler3D samples : filter_linear, repeat_disable;
uniform vec3 sight;
uniform vec3 axis_x;
uniform vec3 axis_y;
uniform vec2 extent;
uniform float plane;
uniform float threshold;
uniform float thickness = .62;

float density(vec3 p) {
	vec3 uv = vec3(p.xy, p.z / thickness) + .5;
	vec3 cells = vec3(textureSize(samples, 0));
	return textureLod(samples,(clamp(uv, vec3(0.), vec3(1.)) * (cells - 1.) + .5) / cells, 0.).r;
}

void fragment() {
	vec2 chart = (UV - .5) * extent;
	vec3 origin = chart.x * axis_x - chart.y * axis_y - 2. * sight;
	vec3 half_box = vec3(.5,.5,thickness*.5);
	vec3 d = mix(sight, vec3(.00001), lessThan(abs(sight),vec3(.00001)));
	vec3 a = (-half_box - origin) / d;
	vec3 b = (half_box - origin) / d;
	vec3 near_t = min(a, b);
	vec3 far_t = max(a, b);
	float entry = max(near_t.x, max(near_t.y, near_t.z));
	float exit_t = min(far_t.x, min(far_t.y, far_t.z));
	vec3 ink = vec3(.012,.037,.061);
	vec3 energy = vec3(0.);
	float transmission = 1.;
	if (exit_t > entry) {
		float step_len = (exit_t - entry) / 68.;
		float plane_t = (plane - origin.z) / d.z;
		// Slice and volume share the same depth traversal, including the empty outer layers.
		float t = entry;
		for (int i = 0; i < 68; i++) {
			vec3 p = origin + (t + step_len * .5) * sight;
			float s = density(p);
			float rim = 1. - smoothstep(.002, .035, abs(s - threshold));
			float core = smoothstep(.08, .94, s);
			vec3 fog = mix(vec3(.013,.17,.27),vec3(1.,.155,.039),smoothstep(.15,.49,s));
			fog = mix(fog,vec3(1.,.87,.44),smoothstep(.48,.94,s));
			float absorb = 1. - exp(-step_len * (10.2 * core + 7.2 * rim));
			energy += transmission * (absorb * fog + 2.1 * rim * step_len * vec3(.92,.51,.11));
			transmission *= 1. - absorb;
			if (plane_t >= t && plane_t < t + step_len) {
				vec2 uv = (origin + plane_t * sight).xy;
				vec2 lattice = abs(fract(uv * 10. + .5) - .5);
				float grid = 1. - smoothstep(.005, .038, min(lattice.x,lattice.y));
				float iso = 1. - smoothstep(0., .029, abs(density(origin+plane_t*sight) - threshold));
				energy += transmission * (vec3(.036,.195,.235) * (.48 + .7 * grid) + iso * vec3(1.,.72,.25));
				transmission *= .96;
			}
			t += step_len;
		}
	}
	float mask = 1. - smoothstep(.30,.51,max(abs(UV.x - .5), abs(UV.y - .5)));
	COLOR = vec4(energy + ink * transmission, max(mask * .95, 1. - transmission));
}
