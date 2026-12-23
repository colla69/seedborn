// Ice Age, over the whole planet: snow and mist, and frost at the edges of the board.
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
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		float cover = smoothstep(0.62, 0.25, lum + (fbm(q * 1.3) - 0.5) * 0.6);
		c = mix(c, mix(vec3(lum), c, 0.35) * vec3(0.72, 0.88, 1.08), a * 0.62);
		c = mix(c, vec3(0.88, 0.95, 1.0), a * (0.10 + 0.30 * (1.0 - cover)));
		float mist = fbm(vec2(q.x * 0.35 - t * 0.35, q.y * 0.7 + t * 0.06));
		c = mix(c, vec3(0.93, 0.97, 1.0), a * smoothstep(0.45, 0.8, mist) * 0.28);
		for (int k = 0; k < 4; k++) {
			float s = float(k);
			float z = 2.6 - 0.5 * s;
			vec2 sp = v * view / 100.0 * z * 0.8 + vec2(-t * (1.1 + 0.45 * s) + sin(t * 0.7 + v.y * 6.0 + s) * 0.4, -t * (1.2 + 0.4 * s)) + s * 11.0;
			c = mix(c, vec3(1.0), spots(sp, 0.45, 0.10 + 0.025 * s) * a * 0.95);
		}
		vec2 e = min(v, 1.0 - v) * view / 110.0;
		float ed = min(e.x, e.y) - 0.15 * min(1.0, max(e.x, e.y));
		float fr = 1.0 - abs(2.0 * fbm(v * view / 56.0) - 1.0);
		float fe = 1.0 - crack(v * view / 48.0);
		float frost = smoothstep(0.95, 0.0, ed + (1.0 - fr) * 1.1 - a * 0.35) * a * (1.0 - bend);
		c = mix(c, vec3(0.80, 0.92, 1.0) + 0.2 * pow(fe, 6.0), frost * (0.62 + 0.38 * pow(fe, 4.0)));
		COLOR = weathered(base, c, bend_z);
	}
}
