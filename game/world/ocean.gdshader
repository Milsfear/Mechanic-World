shader_type spatial;
render_mode cull_disabled;

varying vec2 world_xz;
uniform int discovered = 0;

void vertex() {
	// Concentrate the water mesh near shore, leaving broad cells out at sea.
	vec2 v = VERTEX.xz / 600.0;
	VERTEX.xz *= 0.24 + 0.76 * v * v;
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += 0.055 * sin(world_xz.x * 1.7 + TIME) + 0.045 * sin(world_xz.y * 2.2 + TIME * 1.4);
}

void fragment() {
	vec2 p = world_xz;
	float a = atan(p.y, p.x);
	float shore = 57.0 + 5.0*sin(3.0*a) + 4.0*cos(5.0*a) + 2.0*sin(9.0*a);
	float d = length(p) - shore*3.0;
	d = mix(d, p.x-183.3, smoothstep(72.,100.,p.x)*(1.-smoothstep(15.,35.,abs(p.y))));
	if (discovered >= 1) { d = min(d, length(p-vec2(310.,-84.))-50.); }
	if (discovered >= 2) { d = min(d, length(p-vec2(310.,84.))-50.); }
	float ripple = sin(p.y*4.0 + sin(p.x*1.8 + TIME) + TIME*1.5);
	float foam = 1.0 - smoothstep(0.35, 0.75, abs(d - 0.35*sin(TIME + a*30.0) + ripple*0.13));
	float glint = smoothstep(0.93, 1.0, ripple * sin(p.x*1.3 + TIME)) * (1.0-smoothstep(35.0,120.0,d));
	float crest = 1.0 - smoothstep(0.06,0.24,abs(d-2.2-0.65*sin(a*22.0+TIME)+0.28*ripple));
	ALBEDO = mix(vec3(0.04,0.64,0.64), vec3(0.015,0.21,0.46), smoothstep(0.0,25.0,d));
	ALBEDO += vec3(0.65) * max(foam, glint) + vec3(0.23)*crest;
	ROUGHNESS = 0.38;
}
