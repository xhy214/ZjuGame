shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
uniform float night;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float mist(vec2 p) {
	vec2 q = floor(p);
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(grain(q),grain(q+vec2(1,0)),f.x),
		mix(grain(q+vec2(0,1)),grain(q+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p = floor(pos*2.0)*0.5;
	float n = mist(p*0.11)*0.67+mist(p*0.31)*0.33;
	float edge = max(abs(pos.x)-20.5,pos.y-34.5);
	vec3 day_color = mix(vec3(0.048,0.075,0.103),vec3(0.32,0.44,0.52),n);
	ALBEDO = mix(day_color,day_color*0.082,night);
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2));
	}
	ALPHA = 1.0-smoothstep(1.0,43.0,edge+n*3.0);
}
