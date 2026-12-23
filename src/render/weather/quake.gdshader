// Quake: the ground shakes and cracks, and dust rings run outward.
shader_type canvas_item;

#include "res://src/render/weather/weather.gdshaderinc"

void fragment() {
	vec2 q = place;
	float a = amount(q, clamp(length(q) / (reach * 1.08), 0.0, 1.0), COLOR.r);
	vec3 base = textureLod(land, SCREEN_UV, 0.0).rgb;
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		float c0 = mod(t, 2.8);
		float burst = exp(-c0 * 1.5) * smoothstep(0.0, 0.06, c0);
		vec2 shift = vec2(sin(t * 71.0), sin(t * 57.0 + 1.0)) * burst * a * 0.075;
		vec3 c = textureLod(land, SCREEN_UV + shift * hex_px / view, 0.0).rgb;
		float r = length(q);
		vec2 cq = q * 0.8 + (vec2(fbm(q * 2.0), fbm(q * 2.0 + 9.0)) - 0.5) * 0.7;
		float k = crack(cq);
		float grow = smoothstep(0.0, 0.6, a);
		float wd = (0.05 + 0.08 * ns(q * 0.8)) * grow * mix(1.6, 1.0, detail);
		float part = smoothstep(0.18, 0.42, ns(q * 0.55 + 2.0));
		c = mix(c, c * vec3(0.74, 0.62, 0.54), a * 0.85);
		c = mix(c, vec3(0.10, 0.06, 0.04), smoothstep(wd, wd * 0.4, k) * part * a * 0.92);
		c += vec3(0.9, 0.75, 0.55) * smoothstep(0.03, 0.0, abs(k - wd * 1.35)) * part * a * 0.22 * detail;
		float cy = mod(t, 2.8);
		float rr = cy * 2.1 * max(1.0, reach / 3.7);
		float ring = smoothstep(0.75, 0.0, abs(r - rr + (fbm(q * 1.7) - 0.5) * 0.9)) * exp(-cy * 0.95);
		float puff = fbm(q * 1.5 + vec2(0.0, -t * 0.3));
		c = mix(c, vec3(0.80, 0.68, 0.52), a * clamp(ring * (0.35 + puff) * 1.0 + burst * 0.12, 0.0, 0.85));
		vec2 dq = vec2(q.x * 2.6, q.y * 2.6 - abs(sin(cy * 3.2)) * burst * 2.0);
		c = mix(c, vec3(0.28, 0.2, 0.14), spots(dq, 0.3, 0.14) * burst * 2.0 * a * detail * 0.8);
		COLOR = weathered(base, c, bend_z);
	}
}
