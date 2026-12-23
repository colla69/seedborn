// The flat map rolled up into the planet as the zoom nears the globe. MapBend
// (src/render/map_bend.gd) does the same sums, so a tap finds a hex where it is drawn.
// The uniforms are in the canvas's px; HexBoard sets them.

// From 0, the flat map, to 1, the ball.
uniform float bend = 0.0;
// The point that stays put: the ball's middle.
uniform vec2 bend_middle = vec2(0.0);
// Px per radian around the planet (x) and down it (y). x is also the ball's radius.
uniform vec2 bend_scale = vec2(1.0);
// The colatitude of the map point at bend_middle, in radians from the north pole.
uniform float bend_theta = 1.5708;

// How squarely the point faces the player, as bent() gives it.
varying float bend_z;

// p bent, and in z how squarely it faces the player: 1 in the middle, 0 on the ball's rim,
// below 0 on the far side, and -2 past half the map's width from the middle, where the map
// would show a second time.
vec3 bent(vec2 p) {
	vec2 a = (p - bend_middle) / bend_scale;
	float th = bend_theta + a.y;
	float s = sin(th);
	vec3 q = vec3(s * sin(a.x), cos(th), s * cos(a.x));
	vec2 tip = vec2(cos(bend_theta), sin(bend_theta));
	float up = q.y * tip.y - q.z * tip.x;
	float z = abs(a.x) > PI ? -2.0 : q.y * tip.x + q.z * tip.y;
	return vec3(mix(p, bend_middle + vec2(q.x, -up) * bend_scale.x, bend), z);
}

// The vertex, in the item's own space, bent; z gets how squarely it faces the player. With
// no bend it costs one comparison.
vec2 bend_vertex(vec2 vertex, mat4 model, out float z) {
	z = 1.0;
	if (bend <= 0.0) {
		return vertex;
	}
	vec3 b = bent((model * vec4(vertex, 0.0, 1.0)).xy);
	z = b.z;
	return (inverse(model) * vec4(b.xy, 0.0, 1.0)).xy;
}

// The colour with the far side hidden and the ball shaded toward its rim.
vec4 bend_shade(vec4 c, float z) {
	if (bend <= 0.0) {
		return c;
	}
	if (z < mix(-1.01, 0.0, smoothstep(0.0, 0.6, bend))) {
		c.a = 0.0;
	}
	c.rgb *= mix(1.0, 0.45 + 0.6 * clamp(z, 0.0, 1.0), bend);
	return c;
}
