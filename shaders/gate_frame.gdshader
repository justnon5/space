shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float sector;
uniform float unlock = 0.;
uniform float charge = 0.;
varying vec3 point;
void vertex() {
	point = VERTEX;
}
void fragment() {
	vec3 glow = mix(vec3(.125,.55,1.), vec3(1.,.24,.08), sector);
	float angle = atan(point.y,point.x + .00001);
	float pulse = pow(.5+.5*cos(angle*9. - TIME*3.25), 12.);
	float skin = dot(NORMAL,VIEW);
	float inside = 1. - smoothstep(28., 31.5,length(point.xy));
	float rim = pow(1. - clamp(skin,0.,1.),3.);
	ALBEDO = COLOR.rgb * .86;
	ROUGHNESS = .46;
	METALLIC = .58;
	EMISSION = glow * ((.04+charge*.13)*inside + .075*rim) + COLOR.rgb*.056;
	if (COLOR.a < .83) {
		vec3 pilot = mix(glow,vec3(.12,1.,.76),unlock);
		vec3 tint = COLOR.a < .25 ? vec3(1.,.51,.16) : pilot;
		EMISSION += tint * (.65 + .46 * unlock + pulse * 1.47);
	}
}
