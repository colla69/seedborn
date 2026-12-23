// Paints each biome's hex fills in patches of its palette's tones (BiomePalettes), laid out
// by the position on the board, so neighbouring hexes of one biome run into each other with
// no seam. The fill's vertex color is the biome's base tone; UV.x carries the biome's index
// in HexBoard.BIOME_COLORS, and any other index gets a plain soft noise in greys.
// A pattern's shade picks a tone in bands, blended softly over TONE_BLEND between them, and
// fades into the base tone as the board zooms out. No pattern draws a line inside a biome.
// While the board rolls up into the planet, the fills bend as bend.gdshaderinc says, after
// the pattern is laid out on the flat board.
shader_type canvas_item;

#include "res://src/render/bend.gdshaderinc"

// BiomePalettes.MAX_TONES: the tones per biome in palettes.
const int TONES = 5;
// Hex radii per pattern unit, so the texture sits on the land and grows with the hexes.
// As big as 40 board pixels at HexBoard.DETAIL_RADIUS: 40.0 / 28.0.
const float PATTERN_SIZE = 1.4285714;
// Pattern units over which one tone blends into the next: 0.15 hex radii, 4 board pixels
// at HexBoard.DETAIL_RADIUS. 0.15 / PATTERN_SIZE.
const float TONE_BLEND = 0.105;

// One offset per biome index, from the world seed, so two planets never look stamped
// from one tile. Index 10 is for biomes not in HexBoard.BIOME_COLORS.
uniform vec2 biome_offsets[11];
// TONES tones per biome index, from darkest to lightest: BiomePalettes.shader_tones().
uniform vec4 palettes[55];
// Seconds that waves and lava have moved. The board stops it while the game is paused.
uniform float flow_time = 0.0;
// The point of the map's plane, in hex radii, that the board draws the fills around. The
// fills are drawn in hex radii, so the pattern moves and grows with the hexes.
uniform vec2 anchor = vec2(0.0);
// From 0 to 1, how strong the pattern shows: the board fades it in as it zooms closer.
uniform float detail = 1.0;

// The point on the map's plane, in hex radii.
varying vec2 board_position;

void vertex() {
	board_position = VERTEX + anchor;
	float z;
	VERTEX = bend_vertex(VERTEX, MODEL_MATRIX, z);
	bend_z = z;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + vec2(37.0, 17.0)));
}

float corner(vec2 i, vec2 to, vec2 f) {
	return dot(hash2(i + to) * 2.0 - 1.0, f - to);
}

// Gradient noise, from about 0 to 1. Value noise goes flat along its grid lines, and the
// bands would show those as straight edges.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float bottom = mix(corner(i, vec2(0.0, 0.0), f), corner(i, vec2(1.0, 0.0), f), u.x);
	float top = mix(corner(i, vec2(0.0, 1.0), f), corner(i, vec2(1.0, 1.0), f), u.x);
	return clamp(0.5 + mix(bottom, top, u.y), 0.0, 1.0);
}

// From about 0 to 1, in broad shapes with a little wobble on their rims and no grain.
// The second layer turns, so neither lines up with the grid.
float calm(vec2 p) {
	vec2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.1 + vec2(13.0, 7.0);
	return noise(p) * 0.7 + noise(turned) * 0.3;
}

// From 0 to 1: each cell of a Voronoi pattern has its own value, and the values blend into
// each other towards the cells' rims, so plates show with no line between them. A higher
// sharpness gives narrower blends.
float soft_cells(vec2 p, float sharpness) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float total = 0.0;
	float weights = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_to = vec2(float(x), float(y));
			vec2 to_point = step_to + hash2(i + step_to) - f;
			float weight = exp(-sharpness * dot(to_point, to_point));
			total += weight * hash(i + step_to);
			weights += weight;
		}
	}
	return total / max(weights, 0.0001);
}

// Each pattern returns a shade from -1 (darkest tone) to 1 (lightest tone).

float meadow_patches(vec2 p) {
	return (calm(p * 0.9) - 0.5) * 3.0;
}

float rocky_ridges(vec2 p) {
	float ridge = 1.0 - abs(calm(p * 0.7) * 2.0 - 1.0);
	return (ridge - 0.6) * 2.6;
}

float dark_mottling(vec2 p) {
	return (calm(p * 1.1) - 0.5) * 2.6;
}

float slow_waves(vec2 p, float t) {
	float wave = sin(p.y * 2.0 + p.x * 0.5 + noise(p * 0.6 + t * 0.05) * 3.0 - t * 0.8);
	return wave * 0.8 + (noise(p * 0.9 + vec2(t * 0.1, 0.0)) - 0.5) * 0.6;
}

float cracked_plates(vec2 p) {
	return 0.2 + (soft_cells(p * 1.3, 8.0) - 0.5) * 1.2;
}

float glowing_flow(vec2 p, float t) {
	vec2 drift = vec2(t * 0.08, t * 0.05);
	float flow = calm(p * 1.1 + drift + calm(p * 0.8 - drift) * 1.5);
	return smoothstep(0.35, 0.7, flow) * 2.0 - 1.0;
}

float sharp_facets(vec2 p) {
	return (soft_cells(p * 1.1, 16.0) - 0.5) * 2.0;
}

float drifting_ripples(vec2 p, float t) {
	return sin((p.x + p.y * 0.4) * 3.0 + noise(p * 0.8) * 3.0 - t * 0.3) * 0.8
		+ (noise(p * 0.9) - 0.5) * 0.5;
}

float soft_noise(vec2 p) {
	return (noise(p) - 0.5) * 2.0;
}

float shade(int biome, vec2 p, float t) {
	if (biome == 0) {
		return meadow_patches(p);
	} else if (biome == 1) {
		return rocky_ridges(p);
	} else if (biome == 2) {
		return dark_mottling(p);
	} else if (biome == 3 || biome == 4) {
		return slow_waves(p, t);
	} else if (biome == 5) {
		return cracked_plates(p);
	} else if (biome == 6 || biome == 7) {
		return glowing_flow(p, t);
	} else if (biome == 8) {
		return sharp_facets(p);
	} else if (biome == 9) {
		return drifting_ripples(p, t);
	}
	return soft_noise(p);
}

// The tone the shade falls in, blended with the next one across TONE_BLEND on the board and
// never less than a pixel. At most half a band, so one band's blend meets the next one's.
// p is the point in pattern units: it measures the blend on the board, so a phone's pixel
// density does not narrow it.
vec3 banded_tone(int biome, float shade_value, vec2 p) {
	float band = (clamp(shade_value, -1.0, 1.0) + 1.0) * 0.5 * float(TONES - 1);
	float lower = min(floor(band), float(TONES - 2));
	float band_per_pixel = length(vec2(dFdx(band), dFdy(band)));
	float band_per_unit = band_per_pixel / max(length(dFdx(p)), 0.000001);
	float edge = clamp(max(band_per_unit * TONE_BLEND, band_per_pixel) * 0.5, 0.0001, 0.5);
	float upward = smoothstep(0.5 - edge, 0.5 + edge, band - lower);
	int first = biome * TONES + int(lower);
	return mix(palettes[first].rgb, palettes[first + 1].rgb, upward);
}

void fragment() {
	int biome = clamp(int(UV.x + 0.5), 0, 10);
	vec2 p = board_position / PATTERN_SIZE + biome_offsets[biome];
	vec3 tone = banded_tone(biome, shade(biome, p, flow_time), p);
	COLOR = bend_shade(vec4(mix(COLOR.rgb, tone, detail), COLOR.a), bend_z);
}
