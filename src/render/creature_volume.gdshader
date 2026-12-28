// One soft creature: primitives blended into one body by a smooth minimum, ray-marched
// with a soft shadow, standing on the land of its planet. A port of the fragment shader
// FS of Beast in research/evolution-sketch.html, the drawing the owner approved on
// 23 Dec 2026. src/render/creature_volume.gd fills the uniforms.
//
// T holds one row per primitive, five texels wide (CreatureVolume.data_image()):
//   0: type (0 capsule, 1 ellipsoid, 2 triangle, 3 cut dome), blend k, material, radius
//   1: point A, and the radius at B for a capsule
//   2: point B (radii of an ellipsoid or a dome), and the tilt of an ellipsoid
//   3: point C of a triangle, or the cut height of a dome, and the turn of an ellipsoid
//   4: the colour, linear
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D T : filter_nearest;
uniform int N = 0;
// The window of the picture, as x, y, width and height in shares of the usual square
// picture, whose top left is (0, 0). The camera stays, so a window is a cut-out of one view.
uniform vec4 W = vec4(0.0, 0.0, 1.0, 1.0);
uniform float F[16];
uniform vec3 sk;
uniform vec3 be;
uniform vec3 dk;
uniform vec3 l0;
uniform vec3 l1;
uniform vec3 l2;
uniform vec3 cam = vec3(0.0, 0.8, 1.42);
// The energy of the part trees that colours the skin, by VolumeEnergies.SHADER_LOOK; 0 none.
uniform int energy = 0;
// Turns the camera and the light around the point the camera looks at. Only the full view
// of the creature sets it; every other picture keeps the identity.
uniform mat3 turn = mat3(1.0);

float h3(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float no(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(
			mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x),
			f.y
		),
		mix(
			mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x),
			f.y
		),
		f.z
	);
}

float fb(vec3 p) {
	return no(p) * 0.55 + no(p * 2.1) * 0.3 + no(p * 4.3) * 0.15;
}

float d2(vec3 v) {
	return dot(v, v);
}

float el(vec3 p, vec3 r) {
	float a = length(p / r);
	float b = length(p / (r * r));
	return a * (a - 1.0) / max(b, 1e-4);
}

float pr(int i, vec3 p) {
	vec4 h = texelFetch(T, ivec2(0, i), 0);
	vec4 A = texelFetch(T, ivec2(1, i), 0);
	vec4 B = texelFetch(T, ivec2(2, i), 0);
	if (h.x < 0.5) {
		vec3 q = p - A.xyz;
		vec3 b = B.xyz - A.xyz;
		float t = clamp(dot(q, b) / dot(b, b), 0.0, 1.0);
		return length(q - b * t) - mix(h.w, A.w, t);
	}
	vec4 C = texelFetch(T, ivec2(3, i), 0);
	if (h.x < 1.5) {
		vec3 q = p - A.xyz;
		float c = cos(C.w);
		float s = sin(C.w);
		q.xz = vec2(c * q.x + s * q.z, -s * q.x + c * q.z);
		c = cos(B.w);
		s = sin(B.w);
		q.xy = vec2(c * q.x + s * q.y, -s * q.x + c * q.y);
		return el(q, B.xyz);
	}
	if (h.x < 2.5) {
		vec3 a = A.xyz;
		vec3 b = B.xyz;
		vec3 c = C.xyz;
		vec3 ba = b - a;
		vec3 pa = p - a;
		vec3 cb = c - b;
		vec3 pb = p - b;
		vec3 ac = a - c;
		vec3 pc = p - c;
		vec3 n = cross(ba, ac);
		float sides = sign(dot(cross(ba, n), pa)) + sign(dot(cross(cb, n), pb))
				+ sign(dot(cross(ac, n), pc));
		float edge = min(
			min(
				d2(ba * clamp(dot(ba, pa) / d2(ba), 0.0, 1.0) - pa),
				d2(cb * clamp(dot(cb, pb) / d2(cb), 0.0, 1.0) - pb)
			),
			d2(ac * clamp(dot(ac, pc) / d2(ac), 0.0, 1.0) - pc)
		);
		float face = dot(n, pa) * dot(n, pa) / d2(n);
		return sqrt(sides < 2.0 ? edge : face) - h.w;
	}
	return max(el(p - A.xyz, B.xyz), C.x - p.y);
}

float map(vec3 p) {
	p.z = abs(p.z);
	float d = 9.0;
	float sw = 0.0;
	for (int i = 0; i < N; i++) {
		vec4 h = texelFetch(T, ivec2(0, i), 0);
		float e = pr(i, p);
		float k = h.y;
		float t = clamp(0.5 + 0.5 * (d - e) / k, 0.0, 1.0);
		d = mix(d, e, t) - k * t * (1.0 - t);
		sw = mix(sw, h.z < 0.5 ? 1.0 : 0.0, t);
	}
	if (F[4] > 0.5 && d < 0.25) {
		float f = no(vec3(p.x * 13.0, p.y * 7.0, p.z * 13.0)) * 0.6
				+ no(vec3(p.x * 30.0, p.y * 13.0, p.z * 30.0)) * 0.4;
		d -= sw * smoothstep(0.12, 0.45, p.y - F[10] * 0.5) * (F[4] > 1.5 ? 0.17 : 0.09) * f;
	}
	return d;
}

void col(vec3 p, out vec3 c, out float m) {
	p.z = abs(p.z);
	float d = 9.0;
	c = sk;
	m = 0.0;
	for (int i = 0; i < N; i++) {
		vec4 h = texelFetch(T, ivec2(0, i), 0);
		float e = pr(i, p);
		float k = h.y;
		float t = clamp(0.5 + 0.5 * (d - e) / k, 0.0, 1.0);
		d = mix(d, e, t) - k * t * (1.0 - t);
		c = mix(c, texelFetch(T, ivec2(4, i), 0).rgb, t);
		if (t > 0.5) {
			m = h.z;
		}
	}
}

vec2 vo(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y < 2; y++) {
		for (int x = -1; x < 2; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h3(vec3(i + g, 1.0)), h3(vec3(i + g, 7.0))) * 0.6 + 0.2;
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
			} else {
				b = min(b, d);
			}
		}
	}
	return vec2(a, b);
}

// The skin colour an energy of the part trees gives, at q with normal n: a is the colour,
// isS how much of it is skin, em the light it gives and gl its shine.
vec3 hunter_stripes(vec3 q, float isS, vec3 a) {
	float st = sin(q.x * 21.0 + 3.0 * fb(q * 4.0));
	return mix(
		a,
		vec3(0.03, 0.02, 0.03),
		isS * smoothstep(0.35, 0.6, st) * smoothstep(0.45, 0.75, q.y) * step(q.x, 0.62)
	);
}

void paint_energy(vec3 q, vec3 n, vec3 rd, float isS, inout vec3 a, inout vec3 em, inout float gl) {
	if (energy == 1) {
		// Basking Blood: a warm red back that fades to the belly.
		float back = smoothstep(0.05, 0.75, n.y + 0.15 * sin(q.x * 9.0));
		a = mix(a, vec3(0.8, 0.12, 0.07), isS * back * 0.9);
		em += vec3(0.12, 0.02, 0.01) * isS * back;
	} else if (energy == 2) {
		// Long Chase: three long dark stripes along the flanks.
		float st = 0.0;
		for (int k = 0; k < 3; k++) {
			float at = F[12] + (float(k) * 0.13 - 0.02) * F[13] + 0.025 * sin(q.x * 5.0);
			st = max(st, smoothstep(0.034, 0.018, abs(q.y - at)));
		}
		st *= smoothstep(0.08, 0.2, q.z) * smoothstep(0.62, 0.48, abs(q.x - F[11]));
		a = mix(a, vec3(0.05, 0.03, 0.04), isS * st);
	} else if (energy == 3) {
		// Poison Blood: bright yellow skin with black spots.
		vec2 v = vo(vec2(q.x + q.z * 0.7, q.y) * 6.5);
		a = mix(a, vec3(1.0, 0.82, 0.05), isS * 0.92);
		a = mix(a, vec3(0.03, 0.02, 0.02), isS * smoothstep(0.26, 0.18, v.x));
	} else if (energy == 4) {
		// Winter Sleep: a pale body under frost.
		float fr = no(q * 38.0);
		a = mix(a, vec3(0.86, 0.92, 1.0), isS * 0.72);
		a = mix(a, vec3(1.0), isS * smoothstep(0.68, 0.82, fr));
		em += vec3(0.05, 0.08, 0.12) * isS * smoothstep(0.7, 0.85, fr);
	} else if (energy == 5) {
		// Metal Body: blue-grey skin with a metal shine.
		float sky = smoothstep(-0.1, 0.9, reflect(rd, n).y + 0.12 * sin(q.x * 18.0));
		a = mix(a, mix(vec3(0.24, 0.29, 0.38), vec3(0.78, 0.84, 0.92), sky), isS * 0.95);
		gl = mix(gl, 1.6, isS);
	} else if (energy == 6) {
		// Furnace Heart: dark skin; VolumeEnergies puts the glowing heart in the chest.
		a = mix(a, vec3(0.1, 0.07, 0.07), isS * 0.82);
	} else if (energy == 7) {
		// Glowing Body: the whole body glows soft yellow.
		a = mix(a, vec3(1.0, 0.9, 0.5), isS * 0.55);
		em += vec3(0.6, 0.48, 0.16) * isS;
	}
}

float sha(vec3 o, vec3 l) {
	float r = 1.0;
	float t = 0.04;
	for (int i = 0; i < 22; i++) {
		float h = map(o + l * t);
		r = min(r, 9.0 * h / t);
		t += clamp(h, 0.035, 0.2);
		if (r < 0.02 || t > 3.0) {
			break;
		}
	}
	return clamp(r, 0.0, 1.0);
}

// The soft glow in the air around a primitive whose colour texel has an alpha above 0,
// such as fire or light: VolumeSculpt.halo_last() sets it. It fades with the distance of
// the ray from the primitive's centre, and it stops where the ray meets the body.
vec3 halo(vec3 ro, vec3 rd, float far) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < N; i++) {
		vec4 c = texelFetch(T, ivec2(4, i), 0);
		if (c.a <= 0.0) {
			continue;
		}
		vec4 h = texelFetch(T, ivec2(0, i), 0);
		vec3 a = texelFetch(T, ivec2(1, i), 0).xyz;
		vec4 B = texelFetch(T, ivec2(2, i), 0);
		float size = h.w;
		if (h.x > 0.5 && h.x < 1.5) {
			size = max(B.x, max(B.y, B.z));
		} else if (h.x < 0.5) {
			a = (a + B.xyz) * 0.5;
		}
		float r = max(size, 0.02) * 2.4 + 0.05;
		for (int side = 0; side < 2; side++) {
			if (side == 1 && abs(a.z) < 0.01) {
				break;
			}
			vec3 at = side == 0 ? a : vec3(a.x, a.y, -a.z);
			float along = clamp(dot(at - ro, rd), 0.0, far);
			float d = length(ro + rd * along - at);
			sum += c.rgb * c.a * exp(-d * d / (r * r)) * 0.2;
		}
	}
	return sum;
}

void fragment() {
	// The sketch's u runs from -0.5 to 0.5 over the square, and its y grows upwards; UV
	// grows downwards.
	vec2 at = W.xy + UV * W.zw;
	vec2 u = vec2(at.x - 0.5, 0.5 - at.y);
	vec3 V = normalize(vec3(0.62, 0.2, 1.0));
	vec3 X = turn * normalize(cross(vec3(0.0, 1.0, 0.0), V));
	vec3 U = cross(turn * V, X);
	V = turn * V;
	vec3 ta = vec3(cam.x, cam.y, 0.0);
	vec3 ro = ta + V * 7.0;
	vec3 rd = normalize((X * u.x + U * u.y) * cam.z * 1.35 - V * 7.0);
	vec3 S = turn * normalize(vec3(-0.35, 0.95, 0.75));
	// The angle of the turn. The ground fades out over its first 25 degrees.
	float turned = acos(clamp((turn[0][0] + turn[1][1] + turn[2][2] - 1.0) * 0.5, -1.0, 1.0));
	float ground = 1.0 - smoothstep(0.0, radians(25.0), turned);
	// Turned, the ray marches through a sphere around the creature as well, since the fixed
	// start and end fit only the first view. Unturned, the picture is exactly the old one.
	float start = 4.5;
	float end = 9.8;
	vec3 oc = ro - ta;
	float along = dot(oc, rd);
	float reach = cam.z * 1.35;
	float disc = along * along - dot(oc, oc) + reach * reach;
	if (turned > 1e-4 && disc > 0.0) {
		start = max(min(start, -along - sqrt(disc)), 0.0);
		end = max(end, -along + sqrt(disc));
	}

	float br = fb(vec3(u * vec2(5.0, 16.0), 3.0));
	vec3 bg = mix(l0 * 1.08, l0 * 0.9, smoothstep(0.5, -0.1, u.y) + br * 0.3 - 0.15);
	float hl = 0.03 + 0.07 * no(vec3(u.x * 2.6, 1.0, 4.0)) + 0.05 * no(vec3(u.x * 7.0, 2.0, 4.0));
	bg = mix(bg, mix(l1, l0, 0.45), smoothstep(0.006, -0.006, u.y - hl - 0.02));
	float gy = -0.03 + 0.02 * sin(u.x * 4.0);
	vec3 gr = mix(l2, l1, 0.25) * (0.86 + 0.3 * fb(vec3(u * vec2(7.0, 26.0), 9.0)));
	bg = mix(bg, gr, smoothstep(0.012, -0.012, u.y - gy));

	float t = start;
	float d = 0.0;
	bool hit = false;
	for (int i = 0; i < 110; i++) {
		d = map(ro + rd * t);
		if (d < 0.0016) {
			hit = true;
			break;
		}
		t += d * (F[4] > 0.5 ? 0.55 : 0.82);
		if (t > end) {
			break;
		}
	}
	vec3 c = bg;
	if (hit) {
		vec3 p = ro + rd * t;
		vec2 e = vec2(1.0, -1.0) * 0.0022;
		vec3 n = normalize(
			e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy)
					+ e.xxx * map(p + e.xxx)
		);
		float m;
		vec3 a;
		col(p, a, m);
		vec3 q = vec3(p.xy - vec2(0.0, F[10]), abs(p.z));
		float gl = 0.0;
		vec3 em = vec3(0.0);
		if (m < 0.5) {
			float un = smoothstep(0.25, -0.75, n.y + 0.25 * (fb(q * 6.0) - 0.5))
					* smoothstep(0.1, 0.3, p.y);
			float isS = 1.0 - smoothstep(0.02, 0.1, length(a - sk));
			a = mix(a, be, un * 0.85 * isS);
			a = mix(a, dk, isS * 0.6 * smoothstep(0.45, 1.0, n.y + 0.35 * (fb(q * 7.0) - 0.5)));
			float sp = smoothstep(0.6, 0.72, no(q * 9.0));
			a = mix(a, mix(sk, dk, 0.65), isS * sp * 0.4 * smoothstep(-0.1, 0.5, n.y));
			if (F[0] > 0.5) {
				a = hunter_stripes(q, isS, a);
			}
			if (F[1] > 0.5) {
				vec2 v = vo(vec2(q.x, q.y + q.z * 0.9) * 5.2);
				float o = smoothstep(0.36, 0.28, v.x) * smoothstep(-0.1, 0.35, n.y + 0.3);
				a = mix(a, vec3(1.0, 0.62, 0.06), isS * o);
				em += vec3(1.0, 0.55, 0.05) * o * isS * 0.28;
			}
			if (F[2] > 0.5 || F[3] > 0.5) {
				float w = abs(no(q * 4.2 + 2.0) - 0.5) + 0.35 * abs(no(q * 9.0) - 0.5);
				float o = smoothstep(0.075, 0.03, w) * isS;
				if (F[2] > 0.5) {
					a = mix(a, vec3(0.75, 0.03, 0.04), o);
				} else {
					a = mix(a, vec3(0.1, 0.9, 0.8), o);
					em += vec3(0.05, 0.85, 0.75) * o * 0.9;
				}
			}
			// F[14]: a skin held after the coat, such as Mirror Hide, keeps its own colour.
			if (F[4] > 0.5 && F[14] < 0.5) {
				float f = no(vec3(q.x * 42.0, q.y * 14.0, q.z * 42.0));
				a = mix(mix(a, vec3(0.93, 0.96, 1.0), 0.72), sk, 0.25 * f) * (0.8 + 0.35 * f);
			}
			if (F[5] > 0.5) {
				vec3 en = mix(
					l1 * 0.8,
					vec3(1.0),
					smoothstep(-0.2, 0.8, reflect(rd, n).y + 0.15 * sin(q.x * 14.0))
				);
				a = mix(a, en, isS * 0.72);
				gl = 0.9;
			}
			if (F[6] > 0.5) {
				a = mix(vec3(0.78, 0.77, 0.88), vec3(0.93, 0.92, 0.97), fb(q * 3.0));
				vec2 v = vo(q.xy * 2.4);
				a = mix(a, vec3(0.5, 0.45, 0.75), smoothstep(0.55, 0.9, sin(v.x * 34.0)) * 0.55);
				em += vec3(0.12, 0.1, 0.2) * pow(1.0 - abs(dot(n, rd)), 2.0);
			}
			if (F[7] > 0.5) {
				float lo = smoothstep(0.85, 0.4, q.y) * smoothstep(-0.75, -0.4, q.x)
						* smoothstep(0.62, 0.3, q.x) * smoothstep(0.22, 0.4, q.y);
				if (F[7] > 1.5) {
					vec2 v = vo(q.xy * 5.0);
					float o = smoothstep(0.13, 0.03, v.y - v.x) * smoothstep(1.05, 0.6, q.y)
							* smoothstep(0.62, 0.4, abs(q.x + 0.05));
					a = mix(a, vec3(0.12, 0.05, 0.05), lo * 0.7);
					em += vec3(1.6, 0.42, 0.05) * o;
				} else {
					a = mix(a, vec3(1.0, 0.25, 0.12), lo * 0.75);
					em += vec3(0.7, 0.13, 0.04) * lo * 0.6;
				}
			}
			if (energy > 0) {
				paint_energy(q, n, rd, isS, a, em, gl);
				// Painted again on top of the energy skin, so an energy never hides them.
				if (F[0] > 0.5) {
					a = hunter_stripes(q, isS, a);
				}
			}
			if (F[8] > 0.5 && F[8] < 2.5) {
				vec2 spot = (q.xy - vec2(F[11], F[12])) / (vec2(0.36, 0.24) * F[13]);
				float o = smoothstep(0.12, -0.02, length(spot) - 1.0) * step(0.2, q.z);
				a = mix(a, F[8] < 1.5 ? vec3(0.33, 0.22, 0.16) : vec3(0.17, 0.08, 0.06), o * 0.9);
			}
		}
		if (m > 4.5 && m < 5.5) {
			vec2 v = vo(vec2(q.x * 4.3, atan(q.z, q.y - 0.6) * 3.2));
			float g = smoothstep(0.02, 0.14, v.y - v.x);
			a = mix(a * 0.28, mix(a, vec3(0.75, 0.5, 0.22), 0.5 * smoothstep(0.45, 0.05, v.x)), g);
			gl = 0.35;
		}
		if (m > 3.5 && m < 4.5) {
			em += a * 0.28 * (0.5 + 0.5 * dot(-S, n) * dot(-S, n));
			a *= 0.85 + 0.3 * fb(q * 11.0);
		}
		if (m > 0.5 && m < 1.5) {
			gl = 0.4;
		}
		if (m > 1.5 && m < 2.5) {
			gl = 1.0;
		}
		if (m > 5.5) {
			gl = 1.0;
		}
		n = normalize(
			n + 0.16 * (vec3(fb(q * 13.0), fb(q * 13.0 + 7.0), fb(q * 13.0 + 17.0)) - 0.5)
		);
		float nl = dot(n, S);
		float df = smoothstep(-0.15, 1.0, nl);
		float s = nl > -0.1 ? sha(p + n * 0.02, S) : 0.0;
		float z = 0.0;
		for (int i = 1; i < 5; i++) {
			float h = float(i) * 0.07;
			z += max(0.0, h - map(p + n * h)) / float(i);
		}
		float ao = clamp(1.0 - 1.9 * z, 0.0, 1.0);
		vec3 lt = vec3(1.45, 1.3, 1.05) * df * mix(0.25, 1.0, s)
				+ mix(l2 * 0.5 + 0.06, l0 * 0.62, 0.5 + 0.5 * n.y) * (0.35 + 0.65 * ao) * 0.85;
		lt += vec3(0.5, 0.22, 0.14) * smoothstep(-0.3, 0.2, nl) * smoothstep(0.5, 0.1, nl) * 0.35;
		float fr = pow(1.0 - max(0.0, dot(n, -rd)), 3.0);
		vec3 hv = normalize(S - rd);
		c = a * lt;
		if (m > 2.5 && m < 3.5) {
			c = a * 1.25 + 0.1;
		}
		c += em + l0 * fr * 0.35 * ao;
		float shine = m > 1.5 && m < 2.5 ? 90.0 : 38.0;
		c += vec3(1.0, 0.96, 0.88)
				* (gl * 0.75 * pow(max(0.0, dot(n, hv)), shine)
						+ 0.07 * pow(max(0.0, dot(n, hv)), 10.0))
				* s;
	} else if (rd.y < 0.0 && ground > 0.0) {
		vec3 p = ro + rd * (-ro.y / rd.y);
		float w = smoothstep(2.3, 0.9, length(p.xz * vec2(0.85, 1.0))) * ground;
		if (w > 0.0 && p.z > -3.0) {
			float s = sha(p + vec3(0.0, 0.012, 0.0), S);
			float a = clamp(map(p + vec3(0.0, 0.1, 0.0)) / 0.14, 0.0, 1.0);
			c = mix(c, c * mix(vec3(0.42, 0.42, 0.58), vec3(1.0), s), w);
			c *= mix(1.0, 0.62 + 0.38 * a, w);
		}
	}
	c += halo(ro, rd, hit ? t : end);
	c = c / (1.0 + max(0.0, max(c.r, max(c.g, c.b)) - 0.8) * 0.6);
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.08);
	// No darker than at the corner of the square, so a tall window does not turn black.
	c *= 1.0 - 0.22 * min(dot(u, u), 0.5);
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)), 1.0);
}
