// Radiation Storm: a green glow with violet arcs and falling sparks.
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
		float n = fbm(q * 0.6 + vec2(t * 0.13, -t * 0.2));
		float m = fbm(q * 0.8 - vec2(t * 0.25, t * 0.1) + n * 1.7);
		vec3 g = mix(vec3(0.25, 1.0, 0.42), vec3(0.62, 0.24, 1.0), smoothstep(0.35, 0.65, m));
		float band = 0.5 + 0.5 * sin(n * 17.0 - t * 1.6);
		c = mix(c, c * vec3(0.42, 0.5, 0.55), a * 0.8);
		c += g * a * (0.10 + 0.34 * band * smoothstep(0.25, 0.7, m));
		for (int k = 0; k < 2; k++) {
			float tk = t * 1.7 + float(k) * 0.53;
			float id = floor(tk);
			float f = fract(tk);
			vec2 o = h2(vec2(id, float(k) * 7.0)) * 40.0;
			float r = abs(fbm(q * 0.62 + o) - 0.5);
			float on = exp(-f * 5.0) * (0.6 + 0.4 * sin(f * 90.0));
			float part = smoothstep(0.5, 0.72, ns(q * 0.45 + o.yx));
			c += (vec3(0.75, 1.0, 0.85) * smoothstep(0.013, 0.0, r) + g * 0.55 * smoothstep(0.09, 0.0, r)) * on * part * a * mix(0.5, 1.0, detail);
		}
		vec2 s = q * 2.4 + vec2(sin(t * 0.4), -t * 0.35);
		c += vec3(0.7, 1.0, 0.7) * spots(s, 0.3, 0.12) * (0.5 + 0.5 * sin(t * 6.0 + h(floor(s)) * 40.0)) * a * 0.8 * detail;
		COLOR = weathered(base, c, bend_z);
	}
}
