shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/space.gdshaderinc"

// The camera crosses the dawn terminator on the return leg. All terrain and
// cloud masks live on the sphere so there is no meridian seam at the horizon.
varying vec3 globe;
varying vec3 world;
uniform vec3 daystar = vec3(-0.21, 0.64, -0.73);

void vertex() {
	globe = normalize(VERTEX);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float octave(vec3 p) {
	float f = .53 * value_noise(p);
	p = p.zxy * 2.09 + vec3(4.1,3.1,1.4);
	f += .26 * value_noise(p);
	p = p.yzx * 2.25 - vec3(3.5,4.6,7.9);
	f += .14 * value_noise(p);
	return f + .07 * value_noise(p * 2.14);
}

void fragment() {
	vec3 n = normalize(globe);
	vec3 view = normalize(CAMERA_POSITION_WORLD - world);
	vec3 sun = normalize(daystar);
	float light = dot(n,sun);
	float coast = octave(n * 5. + 1.09);
	float shelf = smoothstep(.465, .546, coast);
	float land = smoothstep(.537, .556, coast);
	float day = smoothstep(-.08, .47, light);
	float rim = 1. - clamp(dot(view,n), 0., 1.);
	float twilight = exp(-abs(light + .018) * 10.);
	vec3 sea = mix(vec3(.008,.05,.143), vec3(.035,.31,.385), shelf);
	vec3 islands = mix(vec3(.094,.254,.208), vec3(.41,.37,.25), smoothstep(.54, .75, coast));
	vec3 surface = mix(sea, islands, land);
	float spec = pow(max(0., dot(reflect(-sun, n), view)), 41.) * (1. - land);
	surface += vec3(.99,.85,.68) * spec * .56;
	vec3 air = turn_sky(n, TIME * .0016, 0.);
	vec3 wind = air * vec3(16., 24., 16.);
	float eddy = value_noise(wind * .78);
	float water = octave(wind + vec3(eddy * 1.1,coast * 3.,eddy));
	float fronts = smoothstep(.44,.67,water) * (.62 + .38 * value_noise(wind * 15.));
	vec3 cloud = vec3(.88,.92,.96) * (.61 + .62 * (water - .4));
	vec3 ocean = mix(surface, cloud, fronts);
	float sprawl = smoothstep(.48,.72,value_noise(n * 72.)) * exp(-abs(coast - .579) * 23.);
	float dots = pow(max(value_noise(n * 468.),.001), 6.);
	float cities = (sprawl * (.18 + 4.3 * dots)) * (1. - day) * (1. - fronts) * land;
	vec3 night = vec3(.002,.012,.032) + surface * .076 + cloud * fronts * .033;
	vec3 lit = mix(night, ocean, day);
	lit += vec3(1.,.48,.135) * cities;
	lit += vec3(.85,.235,.056) * twilight * (.11 + .40 * pow(rim, 3.));
	lit += vec3(.08,.43,.98) * pow(rim, 2.6) * (.26 + 1.2 * day);
	lit += vec3(.57,.88,1.) * pow(rim, 7.) * (.19 + .84 * day);
	ALBEDO = lit;
}
