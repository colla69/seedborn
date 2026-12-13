// Gives each biome's hex fills a texture made from noise, laid out by the position on the
// board, so neighbouring hexes of one biome run into each other with no seam.
// The fill's vertex color is the biome color; UV.x carries the biome's index in
// HexBoard.BIOME_COLORS, and any other index gets a plain soft noise. The pattern only
// varies the color's value, by at most PATTERN_STRENGTH, so the biome stays known at a glance.
shader_type canvas_item;

const float PATTERN_STRENGTH = 0.15;
// Hex radii per pattern unit, so the texture sits on the land and grows with the hexes.
// As big as 40 board pixels at HexBoard.DETAIL_RADIUS: 40.0 / 28.0.
const float PATTERN_SIZE = 1.4285714;

// One offset per biome index, from the world seed, so two planets never look stamped
// from one tile. Index 10 is for biomes not in HexBoard.BIOME_COLORS.
uniform vec2 biome_offsets[11];
// Seconds that waves and lava have moved. The board stops it while the game is paused.
uniform float flow_time = 0.0;
// The board's pan in board pixels, so the pattern moves with the hexes.
uniform vec2 view_offset = vec2(0.0);
// The board's hex radius in pixels, so the pattern grows with the hexes when they zoom.
uniform float zoom_radius = 1.0;
// From 0 to 1, how strong the pattern shows: the board fades it in as it zooms closer.
uniform float detail = 1.0;

// The point on the map's plane, in hex radii.
varying vec2 board_position;

void vertex() {
	board_position = (VERTEX + view_offset) / zoom_radius;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + vec2(37.0, 17.0)));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float bottom = mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x);
	float top = mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x);
	return mix(bottom, top, u.y);
}

// From about 0 to 1.
float fbm(vec2 p) {
	float sum = 0.0;
	float weight = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		sum += weight * noise(p);
		p *= 2.0;
		weight *= 0.5;
	}
	return sum / 0.9375;
}

// x: distance to the nearest cell point, y: the gap to the second nearest,
// zw: the nearest cell's id.
vec4 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	vec2 nearest_id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_to = vec2(float(x), float(y));
			float d = length(step_to + hash2(i + step_to) - f);
			if (d < nearest) {
				second = nearest;
				nearest = d;
				nearest_id = i + step_to;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec4(nearest, second - nearest, nearest_id);
}

// Each pattern returns a shade from -1 (darker) to 1 (lighter).

float grass_speckle(vec2 p) {
	return (hash(floor(p * 7.0)) - 0.5) * 1.2 + (noise(p * 1.5) - 0.5) * 0.8;
}

float rocky_blotches(vec2 p) {
	return smoothstep(0.45, 0.62, fbm(p * 1.2)) * 1.6 - 0.8 + (hash(floor(p * 5.0)) - 0.5) * 0.4;
}

float dark_mottling(vec2 p) {
	return (fbm(p * 1.8) - 0.5) * 2.0;
}

float slow_waves(vec2 p, float t) {
	float wave = sin(p.y * 2.5 + p.x * 0.6 + noise(p * 0.7 + t * 0.05) * 4.0 - t * 0.8);
	return wave * 0.7 + (noise(p * 2.0 + vec2(t * 0.1, 0.0)) - 0.5) * 0.6;
}

float fine_cracks(vec2 p) {
	float gap = cells(p * 1.3).y;
	float crack = 1.0 - smoothstep(0.0, 0.07, gap);
	return 0.3 + (noise(p * 3.0) - 0.5) * 0.4 - crack * 1.3;
}

float glowing_flow(vec2 p, float t) {
	vec2 drift = vec2(t * 0.08, t * 0.05);
	float flow = fbm(p * 1.1 + drift + fbm(p * 0.8 - drift) * 1.5);
	return smoothstep(0.3, 0.75, flow) * 2.0 - 1.0;
}

float sharp_facets(vec2 p) {
	vec4 cell = cells(p * 1.1);
	float edge = 1.0 - smoothstep(0.0, 0.05, cell.y);
	return (hash(cell.zw) - 0.5) * 1.6 + edge * 0.4;
}

float drifting_ripples(vec2 p, float t) {
	return sin((p.x + p.y * 0.4) * 4.0 + noise(p * 0.8) * 3.0 - t * 0.3) * 0.7
		+ (noise(p * 3.0) - 0.5) * 0.4;
}

float soft_noise(vec2 p) {
	return (noise(p) - 0.5) * 1.6;
}

float shade(int biome, vec2 p, float t) {
	if (biome == 0) {
		return grass_speckle(p);
	} else if (biome == 1) {
		return rocky_blotches(p);
	} else if (biome == 2) {
		return dark_mottling(p);
	} else if (biome == 3 || biome == 4) {
		return slow_waves(p, t);
	} else if (biome == 5) {
		return fine_cracks(p);
	} else if (biome == 6 || biome == 7) {
		return glowing_flow(p, t);
	} else if (biome == 8) {
		return sharp_facets(p);
	} else if (biome == 9) {
		return drifting_ripples(p, t);
	}
	return soft_noise(p);
}

void fragment() {
	int biome = clamp(int(UV.x + 0.5), 0, 10);
	vec2 p = board_position / PATTERN_SIZE + biome_offsets[biome];
	float amount = clamp(shade(biome, p, flow_time), -1.0, 1.0) * PATTERN_STRENGTH * detail;
	COLOR = vec4(clamp(COLOR.rgb * (1.0 + amount), 0.0, 1.0), COLOR.a);
}
