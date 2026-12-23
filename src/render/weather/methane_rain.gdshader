// Methane Rain: teal clouds with slanting rain.
shader_type canvas_item;

#include "res://src/render/weather/weather.gdshaderinc"

void fragment() {
	vec2 q = place;
	float a = amount(q, clamp(q.x / (2.0 * reach) + 0.5, 0.0, 1.0), COLOR.r);
	vec3 base = textureLod(land, SCREEN_UV, 0.0).rgb;
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		vec3 c = base;
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		float n = fbm(q * 0.5 + vec2(-t * 0.22, t * 0.05));
		float n2 = fbm(q * 1.1 + vec2(-t * 0.35, 0.0) + n);
		c = mix(c, mix(vec3(lum), c, 0.55) * vec3(0.40, 0.58, 0.66), a * 0.85);
		c = mix(c, vec3(0.50, 0.70, 0.74), a * smoothstep(0.45, 0.8, n2) * 0.42);
		// rings where drops land
		vec2 rp = q * 1.7;
		vec2 ri = floor(rp);
		float ph = t * 1.1 + h(ri) * 9.0;
		float rf = fract(ph);
		vec2 rc = 0.3 + 0.4 * h2(ri + floor(ph) * 3.1);
		vec2 rd = (fract(rp) - rc) * vec2(1.0, 1.7);
		c += vec3(0.6, 0.9, 0.95) * smoothstep(0.035, 0.0, abs(length(rd) - rf * 0.28)) * (1.0 - rf) * 0.65 * a * detail;
		for (int k = 0; k < 3; k++) {
			float s = float(k);
			vec2 u = vec2(q.x + q.y * 0.22 + s * 3.3, q.y);
			u.x *= 6.0 - s * 1.3;
			float col = floor(u.x);
			float y = u.y * (0.75 - 0.1 * s) - t * (3.6 + s * 0.9) - h(vec2(col, s)) * 20.0;
			float on = step(0.45, h(vec2(col, floor(y) + s * 9.0)));
			float f = fract(y);
			c += vec3(0.72, 0.95, 1.0) * on * smoothstep(0.5, 1.0, f) * step(f, 0.985) * smoothstep(0.16, 0.0, abs(fract(u.x) - 0.5)) * (0.28 + 0.14 * s) * a * detail;
		}
		c += vec3(0.05, 0.08, 0.09) * a * (1.0 - detail) * sin(t * 3.0 + q.x * 2.0 + q.y * 5.0);
		COLOR = weathered(base, c, bend_z);
	}
}
