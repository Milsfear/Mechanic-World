shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float along = UV.x - TIME * 1.65;
	float crossflow = UV.y + 0.045*sin(along*2.7 + UV.y*6.0);
	float bank = smoothstep(0.39, 1.0, abs(crossflow));
	float ripple = sin(along*3.4 + crossflow*7.0) * sin(crossflow*23.0 + along);
	vec3 base = mix(vec3(0.025,0.29,0.51),vec3(0.08,0.61,0.69),bank);
	ALBEDO = mix(base,vec3(0.68,0.97,1.0),smoothstep(0.88,0.97,ripple+bank*0.12));
	ROUGHNESS = 0.38;
}
