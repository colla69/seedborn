// Volcano: a glowing crater under turning ash, with embers.
shader_type canvas_item;

#include "res://src/render/weather/weather.gdshaderinc"

void fragment() {
	vec2 q = place;
	float a = amount(q, clamp(length(q) / (reach * 1.08), 0.0, 1.0), COLOR.r);
	vec3 base = textureLod(land, SCREEN_UV, 0.0).rgb;
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		vec3 c = base;
		// The crater grows with the area, up to 2.5 times.
		vec2 d = q / clamp(reach / 3.7, 1.0, 2.5);
		float r = length(d);
		float ang = atan(d.y, d.x);
		vec2 out1 = normalize(d + 0.001);
		vec2 w = q * 0.75 - out1 * t * 0.28 + vec2(-t * 0.12, t * 0.18);
		float n = fbm(w + fbm(w * 1.3 + t * 0.12) * 1.5);
		float n2 = fbm(w * 2.1 + 7.0);
		float pulse = 0.75 + 0.25 * sin(t * 2.1) + 0.2 * ns(vec2(t * 5.0, 1.0));
		c = mix(c, c * vec3(0.55, 0.42, 0.40), a);
		float ash = smoothstep(0.36, 0.68, n);
		vec3 ac = mix(vec3(0.13, 0.11, 0.12), vec3(0.50, 0.44, 0.43), smoothstep(0.3, 0.8, n * 0.6 + n2 * 0.4));
		float hot = exp(-r * r * 0.42) * pulse;
		ac += vec3(1.0, 0.28, 0.06) * hot * (1.0 - ash * 0.55) * 0.95;
		c = mix(c, ac, a * (0.30 + 0.58 * ash) * smoothstep(-0.2, 0.6, r + 0.25));
		c += vec3(1.0, 0.33, 0.06) * hot * a * 0.42;
		c += vec3(1.0, 0.75, 0.3) * exp(-r * r * 7.0) * pulse * a * 0.8;
		for (int k = 0; k < 2; k++) {
			float s = float(k);
			vec2 e = vec2(q.x * (1.9 + s) + sin(q.y * 1.3 + t + s * 2.0) * 0.35 - t * 0.3, q.y * (1.5 + s * 0.6) + t * (1.3 + s * 0.7));
			float sp = spots(e, 0.34, 0.13);
			c += vec3(1.0, 0.55, 0.14) * sp * (0.6 + 0.4 * sin(t * 9.0 + h(floor(e)) * 30.0)) * a * smoothstep(5.0, 1.0, r) * 1.2 * mix(0.35, 1.0, detail);
		}
		COLOR = weathered(base, c, bend_z);
	}
}
