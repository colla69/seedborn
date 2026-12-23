// What the weather of every planet event shares: where it lies, how strong it is there, and
// the noise it is made of. The mesh covers the event's hexes and the ring of hexes around
// them; COLOR.r is 1 inside the area and 0 at the ring's outer rim.
#include "res://src/render/bend.gdshaderinc"

// The map as drawn so far: the land, under the dots, the circles and the numbers.
uniform sampler2D land : hint_screen_texture, repeat_disable, filter_linear;
// A 256 x 256 tile of random values. One read of it replaces four hashes.
uniform sampler2D grain : repeat_enable, filter_linear;
// Seconds this weather has moved. It stands still while the game is paused.
uniform float t = 0.0;
// How far the weather has rolled in, 0 to 1, how faint it shows before that, and how far it
// has thinned out after the event, 0 to 1.
uniform float roll = 1.0;
uniform float hint = 0.0;
uniform float gone = 0.0;
// 1 close up, FAR_DETAIL far out, where fine grain would only flicker.
uniform float detail = 1.0;
// The board's size and one hex radius, both in the canvas's px.
uniform vec2 view = vec2(720.0, 1280.0);
uniform float hex_px = 28.0;
// Add it to a vertex to get the place in hex radii around the event's centre.
uniform vec2 origin = vec2(0.0);
// How far the area reaches from its centre, in hex radii.
uniform float reach = 3.7;

varying vec2 place;

float h(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

vec2 h2(vec2 p) {
	return vec2(h(p), h(p + 37.7));
}

float ns(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain, (i + f + 0.5) / 256.0, 0.0).r;
}

float fbm(vec2 p) {
	float s = 0.0;
	float w = 0.5;
	for (int i = 0; i < 4; i++) {
		s += w * ns(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		w *= 0.5;
	}
	return s / 0.94;
}

// Distance to the nearest edge between random cells: cracks in the ground.
float crack(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + h2(i + g) - f);
			if (d < near) {
				next = near;
				near = d;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return next - near;
}

// Small round spots, one in a share `keep` of the grid's cells, that move with p.
float spots(vec2 p, float keep, float size) {
	vec2 i = floor(p);
	vec2 c = 0.25 + 0.5 * h2(i);
	return step(h(i + 5.5), keep) * smoothstep(size, size * 0.35, length(fract(p) - c));
}

// How much weather is at q, 0 to 1. front is 0 where it arrives first and 1 where it
// arrives last. inside is COLOR.r.
float amount(vec2 q, float front, float inside) {
	float wob = fbm(q * 0.45 + 3.0 - vec2(gone * 1.6, 0.0));
	float in_now = smoothstep(0.0, 0.4, roll * 1.7 - front - wob * 0.3) * min(1.0, roll * 2.5);
	float left = smoothstep(gone * 1.35 - 0.35, gone * 1.35, wob + 0.02) * (1.0 - gone * gone);
	float soft = smoothstep(0.12, 0.72, inside + (wob - 0.5) * 0.35) * smoothstep(0.0, 0.1, inside);
	return max(hint, in_now) * left * soft;
}

// The weathered colour c over the land, hidden on the far side of the ball and thinned
// toward its rim.
vec4 weathered(vec3 base, vec3 c, float z) {
	vec4 seen = bend_shade(vec4(1.0), z);
	return vec4(mix(base, c, clamp(seen.r, 0.0, 1.0)), seen.a);
}

void vertex() {
	place = VERTEX + origin;
	float z;
	VERTEX = bend_vertex(VERTEX, MODEL_MATRIX, z);
	bend_z = z;
}
