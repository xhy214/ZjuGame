shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float mist(vec2 p) {
	vec2 q = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(q), grain(q+vec2(1,0)), f.x),
		mix(grain(q+vec2(0,1)), grain(q+vec2(1,1)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV*vec2(336.0,58.0))*0.125;
	float smoke = mist(p*vec2(0.42,0.9) + vec2(TIME*0.075,0.0));
	smoke += mist(p*vec2(0.96,2.0)-vec2(TIME*0.14,0.0))*0.36;
	float haze = smoothstep(0.42,1.36,UV.y+smoke*0.43);
	ALBEDO = mix(vec3(0.012,0.017,0.033),vec3(0.34,0.115,0.056),haze*haze);
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2));
	}
}
