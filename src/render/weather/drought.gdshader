// Drought: the land bleaches and cracks under shimmering heat.
shader_type canvas_item;

#include "res://src/render/weather/weather.gdshaderinc"

void fragment() {
	vec2 q = place;
	float a = amount(q, clamp(q.x / (2.0 * reach) + 0.5, 0.0, 1.0), COLOR.r);
	vec3 base = textureLod(land, SCREEN_UV, 0.0).rgb;
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		vec2 shift = vec2(sin(q.y * 9.0 + t * 5.0) * 0.025, sin(q.x * 3.0 - t * 3.0) * 0.012) * a * detail;
		vec3 c = textureLod(land, SCREEN_UV + shift * hex_px / view, 0.0).rgb;
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 dry = mix(vec3(0.46, 0.31, 0.17), vec3(0.83, 0.66, 0.41), smoothstep(0.15, 0.75, lum));
		c = mix(c, dry, a * 0.78);
		float k = crack(q * 2.1 + (vec2(ns(q * 3.0), ns(q * 3.0 + 5.0)) - 0.5) * 0.5);
		float k2 = crack(q * 4.3);
		float part = smoothstep(0.15, 0.45, ns(q * 0.5 + 2.0));
		c = mix(c, vec3(0.33, 0.20, 0.09), (smoothstep(0.07, 0.02, k) * 0.75 + smoothstep(0.06, 0.0, k2) * 0.25) * part * a * detail);
		float hz = fbm(vec2(q.x * 0.5 + sin(q.y * 2.0 + t) * 0.12, q.y * 1.5 + t * 0.8));
		c += vec3(1.0, 0.78, 0.42) * smoothstep(0.45, 0.8, hz) * a * 0.18;
		c += vec3(1.0, 0.85, 0.5) * 0.06 * a * (1.0 + sin(t * 1.2));
		COLOR = weathered(base, c, bend_z);
	}
}
