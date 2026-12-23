// Dust Storm: sand streaks blown across the land.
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
		vec2 w = vec2(q.x * 0.33 - t * 0.75, q.y * 0.95);
		float n = fbm(w + vec2(0.0, fbm(w * 1.4 + t * 0.1) * 1.1));
		float n2 = fbm(vec2(q.x * 0.6 - t * 1.7, q.y * 2.3 + 4.0));
		float d = smoothstep(0.28, 0.72, n) * 0.7 + smoothstep(0.4, 0.8, n2) * 0.3;
		c *= 1.0 - 0.3 * a;
		c = mix(c, mix(vec3(0.60, 0.41, 0.21), vec3(0.95, 0.78, 0.50), d), a * (0.34 + 0.5 * d));
		float st = smoothstep(0.78, 0.95, ns(vec2(q.x * 0.7 - t * 5.0, q.y * 13.0))) * smoothstep(0.35, 0.65, n2);
		c += vec3(1.0, 0.86, 0.6) * st * 0.38 * a * detail;
		c = mix(c, vec3(0.36, 0.23, 0.11), spots(vec2(q.x * 2.2 - t * 9.0, q.y * 3.0 + sin(q.x + t) * 0.4), 0.22, 0.13) * a * 0.7 * detail);
		COLOR = weathered(base, c, bend_z);
	}
}
