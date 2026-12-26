shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://shaders/space.gdshaderinc"

uniform sampler2D scene_image : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D star_atlas : filter_linear_mipmap, repeat_enable;
uniform float sector = 0.0;
uniform float charge = 0.0;
uniform sampler2D wave_height : filter_linear, repeat_enable;
uniform int wave_mode = 2;

float displacement(vec2 uv) {
	float radius = length((uv - 0.5) * 2.0);
	return texture(wave_height, uv + vec2(0.5 / 64.0)).r * (1.0 - smoothstep(0.51, 0.66, radius));
}

void vertex() {
	if (wave_mode > 0) {
		VERTEX.z += displacement(UV);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aa = max(fwidth(r), 0.001);
	vec2 direction = p / max(r, 0.0001);
	float time_angle = TIME * 0.46;
	vec2 moving = mat2(vec2(cos(time_angle), sin(time_angle)), vec2(-sin(time_angle), cos(time_angle))) * direction;
	float turbulence = value_noise(vec3(moving * 4.8, TIME * 0.19));
	float folds = value_noise(vec3(moving * 12.0, r * 26.0 - TIME * 0.9));
	float radius = 0.647 + (turbulence - 0.5) * 0.085;
	float edge = r - radius;
	float rim = exp(-pow(edge / max(aa, 0.009), 2.0));
	float bloom = exp(-abs(edge) * 11.0);
	float second = exp(-abs(edge - 0.024 - folds * 0.032) * 43.0) * folds;
	float inside = 1.0 - smoothstep(-0.026 - aa, 0.014 + aa, edge);

	float curl = 1.52 * log(max(r, 0.034)) - time_angle + (folds - 0.5) * 0.16;
	vec2 turn = mat2(vec2(cos(curl), sin(curl)), vec2(-sin(curl), cos(curl))) * direction;
	vec2 projection = turn * r * (1.1 + 0.49 * r);
	vec3 through = turn_sky(normalize(vec3(projection, -0.63)), mix(-1.7, 0.70, sector), mix(-0.45, 0.36, sector));
	vec3 linked_sky = texture(star_atlas, celestial_uv(through)).rgb + star_layer(through, 120.0, 0.63) * 0.29;
	float ribbons = pow(smoothstep(0.20, 0.91, value_noise(vec3(turn * 8.8, r * 13.0 - TIME * 0.78))), 2.6);
	float smoke = value_noise(vec3(turn * 3.8, r * 7.0 - TIME * 0.61));
	vec3 primary = mix(vec3(0.12, 0.69, 0.98), vec3(0.91, 0.39, 0.18), sector);
	vec3 secondary = mix(vec3(0.30, 0.19, 0.77), vec3(0.69, 0.20, 0.39), sector);
	vec3 throat = linked_sky * (0.49 + smoke * 0.62)
		+ vec3(0.008, 0.015, 0.028) + secondary * smoke * 0.22
		+ mix(secondary, primary, r) * ribbons * (0.40 + 0.85 * r);

	vec2 uv_scale = 1.0 / (VIEWPORT_SIZE * max(vec2(length(dFdx(p)), length(dFdy(p))), vec2(0.001)));
	vec2 offset = direction * bloom * (0.079 + charge * 0.133) * (0.82 + turbulence) * uv_scale;
	vec2 sample_uv = clamp(SCREEN_UV + offset, vec2(0.002), vec2(0.998));
	// Depth is reversed: greater depth means the displaced pixel is foreground.
	float foreground = step(FRAGCOORD.z + 0.0002, texture(scene_depth, sample_uv).r);
	vec3 refracted = texture(scene_image, mix(sample_uv, SCREEN_UV, foreground)).rgb;
	float glint = (0.18 + 0.82 * pow(folds, 2.2)) * (1.0 + charge * 0.52);
	vec3 emission = primary * (rim * (1.16 + glint * 0.54) + second * glint * 0.75 + bloom * 0.25)
		+ secondary * bloom * (0.42 + smoke * 0.38);
	// Fine streamers trace the same turning map as the large folds. The
	// opposite sector's light is visible at the far end of the throat.
	float core = 1.0 - smoothstep(.0, .105, r);
	vec3 far_sun = mix(vec3(1.,.38,.12),vec3(.17,.77,1.),sector);
	float strand = value_noise(vec3(turn * 29. + smoke * 2.6, r * 27. - TIME));
	float sparks = smoothstep(.58, .95, strand) * smoothstep(.17, .85, folds);
	vec3 filament = mix(primary, vec3(.84,.95,1.),strand * .51) * sparks * (.26 + charge*.45);
	throat += filament * (.49 + ribbons) + far_sun * core * core * (.18 + charge*.41);
	emission += vec3(.81,.90,1.) * rim * .51 + primary * second * (.13 + .39*charge);
	ALBEDO = mix(refracted, throat, inside) + emission;
	if (wave_mode == 2) {
		vec2 dx = vec2(1.0 / 64.0, 0.0);
		vec2 dy = dx.yx;
		vec3 normal = normalize(vec3(displacement(UV - dx) - displacement(UV + dx),
			displacement(UV + dy) - displacement(UV - dy), 2.0 * 76.0 / 64.0));
		float light = dot(normal, normalize(vec3(-0.55, 0.65, 0.5)));
		ALBEDO += primary * (light - 0.51) * inside * 0.58;
	}
	ALPHA = max(inside, (1.0 - smoothstep(0.75, 0.98, r)) * min(1.0, bloom + second * 0.58));
}
