shader_type canvas_item;
render_mode unshaded;

#include "res://shaders/space.gdshaderinc"

uniform float progress = 0.0;
uniform float sector = 0.0;
uniform vec2 entrance = vec2(0.5);
uniform bool extended = false;

// Each strand is fixed at a depth on a cylindrical shell. As the camera
// advances, its apparent width and angular spacing follow the projected radius.
float dust_lanes(vec2 p, float z, float travel, float cells, float seed) {
	float u = (atan(p.y, p.x + 1e-6) / TAU + .5) * cells;
	vec3 bits = hash3(vec3(floor(u),seed,9.73));
	float s = abs(fract(u) - (.23 + .54 * bits.x));
	float width = max(fwidth(u), .061);
	float gleam = 1. - smoothstep(.0, .048 + width, s);
	float t = fract(z * (.20 + .64 * bits.z) + travel * .52 + bits.y);
	float streak = smoothstep(.04,.46,t) * (1. - smoothstep(.46,.54,t));
	return gleam * streak * (.02 + .98*pow(bits.y,4.)) * min(1., .125/width);
}

void fragment() {
	vec2 origin = mix(entrance, vec2(.5), smoothstep(.08, .48, progress));
	vec2 p = (SCREEN_UV - origin) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float radius = length(p);
	vec2 ray = p / max(radius, 0.001);
	float depth = 1.0 / max(radius * 1.67, 0.038);
	float travel = progress * 17.5;
	float twist = depth * 0.19 + progress * 3.5;
	vec2 around = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * ray;
	float domain = value_noise(vec3(around * 3.1, depth * 0.30 - travel * 0.19));
	float flow = value_noise(vec3(around * (5.0 + domain * 2.5), depth * 0.47 - travel * 0.92));
	float currents = value_noise(vec3(around * 15.0 + flow * 1.7, depth * 0.32 - travel));
	float fog = exp(-depth * 0.094);
	float streaks = pow(smoothstep(0.34, 0.92, flow * 0.47 + currents * 0.53), 2.45);
	float pulse = 0.60 + 0.40 * sin(depth * 3.2 - travel * 2.4 + domain * 3.6);
	float middle = exp(-pow((progress - 0.50) * 14.0, 2.0));
	float mouth = exp(-radius * radius * 63.0);
	float envelope = smoothstep(0.08, 0.31, progress) * (1.0 - smoothstep(0.74, 0.99, progress));
	if (extended) {
		// Let the opening expand out of the portal and reveal the new sky from its center.
		float edge = smoothstep(.0, .98, radius);
		envelope = smoothstep(.045 + .10 * edge, .29 + .10 * edge, progress)
			* (1.0 - smoothstep(.62 + .12 * edge, .87 + .12 * edge, progress));
	}
	float zone = mix(sector, 1.0 - sector, smoothstep(0.43, 0.60, progress));
	vec3 ice = mix(vec3(0.10, 0.68, 1.0), vec3(1.0, 0.36, 0.14), zone);
	vec3 cloud = mix(vec3(0.17, 0.12, 0.39), vec3(0.41, 0.11, 0.20), zone);
	vec3 glow = cloud * (0.38 + 0.59 * flow) * fog
		+ ice * streaks * (0.54 + 0.80 * pulse) * fog
		+ ice * mouth * 0.37 + vec3(0.74, 0.87, 1.0) * middle * (0.27 + 0.41 * mouth);
	if (extended) {
		// Sample several coaxial shells with a shared travel parameter. The
		// outer shell bends more slowly, giving the filaments relative motion.
		vec3 corona = vec3(0.);
		float spread = 1. - smoothstep(5., 21., depth);
		for (int i = 0; i < 3; i++) {
			float band = .74 + .24*float(i);
			float z = depth * band;
			float a = .72 * log(1. + z) + progress * (2.4 - .47 * float(i));
			vec2 q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * ray;
			float fog_knot = value_noise(vec3(q*9. + domain*1.5,z*.84 + travel*.62));
			float wisp = value_noise(vec3(q*32. + fog_knot*1.5,z*1.18 + travel*.82));
			float silk = pow(smoothstep(.23,.93,.57*fog_knot+.43*wisp),3.5);
			float ring = .5 + .5*cos((z+travel*.42)*10. + domain*6. + fog_knot*2.);
			vec3 color = mix(cloud, ice, .30 + .63*fog_knot);
			corona += color * silk * (.45 + .54 * ring) * fog;
		}
		float grains = dust_lanes(around, depth, travel, 174., 2.3)
			+ .73 * dust_lanes(ray,depth*1.9,travel,277.,31.);
		float flare = exp(-abs(p.y) * 390.) * exp(-abs(p.x)*6.);
		float pupil = exp(-dot(p,p)*560.);
		glow = glow * .71 + corona * spread * 1.12 + mix(ice,vec3(1.),.42) * grains * spread;
		glow += mix(ice,vec3(1.),.55) * (mouth*.62 + pupil*1.36 + flare*.68) * (.45 + middle);
	}
	COLOR = vec4(glow + vec3(0.009, 0.015, 0.029), envelope);
}
