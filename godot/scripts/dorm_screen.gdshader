shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	vec2 uv = UV;
	// Base dark ZJU Campus OS desktop gradient
	vec3 col = mix(vec3(0.045, 0.11, 0.20), vec3(0.025, 0.065, 0.13), uv.y);

	// Top window header bar
	if (uv.y < 0.135) {
		col = vec3(0.09, 0.24, 0.44);
		if (uv.x > 0.04 && uv.x < 0.34 && uv.y > 0.038 && uv.y < 0.098) {
			col = vec3(0.96, 0.78, 0.32);
		}
		// Pulsing live network indicator dot on top-right
		float pulse = 0.65 + 0.35 * sin(TIME * 3.6);
		if (uv.x > 0.90 && uv.x < 0.945 && uv.y > 0.042 && uv.y < 0.095) {
			col = vec3(0.25, 0.95, 0.76) * pulse;
		}
	}

	// 5 Category Tab pills (cycling active tab every 2.2s)
	int active_tab = int(mod(floor(TIME / 2.2), 5.0));
	if (uv.y > 0.16 && uv.y < 0.255 && uv.x > 0.04 && uv.x < 0.96) {
		float tx = (uv.x - 0.04) / 0.92 * 5.0;
		int tidx = int(floor(tx));
		float tf = fract(tx);
		if (tf > 0.05 && tf < 0.93) {
			col = (tidx == active_tab) ? vec3(0.95, 0.74, 0.26) : vec3(0.11, 0.23, 0.37);
		}
	}

	// 4 Hot-topic feed rows with Top-3 rank badges & animated headline bars
	if (uv.y > 0.29 && uv.y < 0.93 && uv.x > 0.04 && uv.x < 0.96) {
		float ry = (uv.y - 0.29) / 0.64 * 4.0;
		int ridx = int(floor(ry));
		float rf = fract(ry);
		int hover_row = int(mod(floor(TIME * 0.9), 4.0));
		if (rf > 0.10 && rf < 0.88) {
			col = (ridx == hover_row) ? vec3(0.10, 0.23, 0.38) : vec3(0.065, 0.15, 0.26);
			// Rank badge on left
			if (uv.x > 0.06 && uv.x < 0.115 && rf > 0.22 && rf < 0.76) {
				if (ridx == 0) col = vec3(0.98, 0.34, 0.32);
				else if (ridx == 1) col = vec3(0.99, 0.60, 0.24);
				else if (ridx == 2) col = vec3(0.96, 0.79, 0.30);
				else col = vec3(0.24, 0.44, 0.64);
			}
			// Headline bar (width varies per tab & row)
			float bar_len = 0.56 + 0.24 * fract(sin(float(ridx * 7 + active_tab * 13) * 1.37) * 43.7);
			if (uv.x > 0.14 && uv.x < 0.14 + bar_len && rf > 0.33 && rf < 0.65) {
				col = (ridx == 0) ? vec3(0.98, 0.94, 0.82) : vec3(0.76, 0.88, 0.97);
			}
			// Heat metric tag on right
			if (uv.x > 0.83 && uv.x < 0.93 && rf > 0.35 && rf < 0.63) {
				col = vec3(0.32, 0.82, 0.92);
			}
		}
	}

	// Subtle LCD scanlines & gentle screen glow
	float scan = 0.96 + 0.04 * sin(uv.y * 120.0 + TIME * 2.5);
	ALBEDO = col * scan * 1.12;
}
