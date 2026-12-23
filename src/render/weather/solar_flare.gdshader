// Solar Flare, over the whole planet: warm light, a passing wave and an aurora.
shader_type canvas_item;

#include "res://src/render/weather/weather.gdshaderinc"

void fragment() {
	vec2 q = place;
	vec2 v = SCREEN_UV;
	float a = amount(q, v.x * 0.6 + v.y * 0.4, COLOR.r);
	vec3 base = textureLod(land, SCREEN_UV, 0.0).rgb;
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		vec3 c = base;
		float w = fract(t * 0.19) * 2.6 - 0.6;
		float x = v.x * 0.55 + v.y * 0.65 + (fbm(v * 3.0 + t * 0.1) - 0.5) * 0.16 - w * 0.75;
		float wave = exp(-x * x * 38.0) + 0.45 * smoothstep(0.0, -0.6, x) * smoothstep(-1.0, -0.2, x);
		c = mix(c, c * vec3(1.12, 0.92, 0.68), a * 0.75);
		c += vec3(1.0, 0.62, 0.22) * wave * a * 0.34 + vec3(1.0, 0.9, 0.65) * exp(-x * x * 420.0) * a * 0.20;
		float y = min(v.y, 1.0 - v.y);
		float cur = fbm(vec2(v.x * 4.0 + sin(v.y * 5.0 + t * 0.3) * 0.5, t * 0.17));
		float ray = 0.55 + 0.45 * ns(vec2(v.x * view.x / 15.0 + cur * 14.0, t * 0.9));
		float au = smoothstep(0.36, 0.0, y - (cur - 0.5) * 0.28) * ray;
		c += mix(vec3(0.2, 1.0, 0.55), vec3(0.85, 0.3, 0.9), smoothstep(0.02, 0.26, y + cur * 0.1)) * au * a * 0.42;
		vec2 s = v * view / 72.0 - vec2(t * 0.9, t * 1.1);
		c += vec3(1.0, 0.85, 0.5) * spots(s, 0.28, 0.08) * a * (0.4 + wave);
		COLOR = weathered(base, c, bend_z);
	}
}
