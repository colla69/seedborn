// The planet globe, drawn from the region map: globe_map.gd unrolls the map into one
// pixel per hex, the biome color in RGB and the height in alpha. The colours read single
// hexes (painted), and only the relief reads the smoothed map (map_at). Light, haze and
// aurora come from globe_params.gd. Runs on the gl_compatibility renderer.
shader_type spatial;

uniform sampler2D biome_map : source_color, filter_linear, repeat_enable;
// Heights run from 0 to 1. Below sea_level the globe lies flat, so 0 means no sea.
uniform float sea_level = 0.5;
uniform float sea_emission = 0.0;
uniform float night_light = 0.05;
uniform vec3 haze_color : source_color = vec3(0.6, 0.8, 1.0);
uniform float haze_strength = 0.5;
uniform vec3 aurora_color : source_color = vec3(0.3, 1.0, 0.6);
uniform float aurora_strength = 0.0;
uniform float relief_height = 0.04;

const float NORMAL_STEP = 0.02;
// The map's heights step from hex to hex, so full relief makes a lumpy outline.
const float MAP_RELIEF_SCALE = 0.35;
// Where the relief starts to flatten towards a pole, and where it is gone, in abs(y).
const float POLE_FLAT_START = 0.8;
const float POLE_FLAT_END = 0.97;

const float SQRT3 = 1.7320508;
// The hex layout of map_plane.gd, in hex radii: rows lie ROW_STEP apart, and the centres
// of row 0 lie FIRST_ROW below the map's top edge.
const float ROW_STEP = 1.5;
const float FIRST_ROW = 1.0;
// In hex radii: how far a border strays from the hex sides.
const float WOBBLE = 0.45;
const float WOBBLE_SCALE = 14.0;
// How quickly a hex's say falls with distance: the lower, the rounder the borders.
const float SAY_FALLOFF = 2.0;
// The hexes around a point that have a say in its colour: three rows of three.
const int NEAR = 9;
// How big a lead in say a colour needs to show unmixed.
const float EDGE = 0.08;
// Two hex colours closer than this count as one.
const float SAME_COLOR = 0.004;

const float SEA_ROUGHNESS = 0.6;
const float LAND_ROUGHNESS = 0.9;

// The coast, by the land's share of the say: 0 out at sea, COAST_SHARE on the coastline,
// 1 inland. The inner foam line runs from FOAM_SHARE to the coastline, the outer one from
// OUTER_FOAM_FROM to OUTER_FOAM_TO, and the beach from the coastline to BEACH_SHARE.
const float COAST_SHARE = 0.5;
const float FOAM_SHARE = 0.36;
const float FOAM_STRENGTH = 0.55;
const float OUTER_FOAM_FROM = 0.17;
const float OUTER_FOAM_TO = 0.23;
const float OUTER_FOAM_STRENGTH = 0.25;
const float BEACH_SHARE = 0.62;
const float BEACH_STRENGTH = 0.7;
const vec3 FOAM_COLOR = vec3(1.0);
const vec3 BEACH_COLOR = vec3(0.93, 0.87, 0.71);

varying vec3 sphere_pos;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 high = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	vec4 z = mix(low, high, f.z);
	vec2 y = mix(z.xy, z.zw, f.y);
	return mix(y.x, y.y, f.x);
}

// The map's point for a point on the unit sphere: columns run around the equator and
// wrap, rows run from the north pole down. Rows stop half a pixel short of each edge,
// so the texture's wrap does not blend one pole into the other.
vec4 map_at(vec3 p) {
	float rows = float(textureSize(biome_map, 0).y);
	// Seen from outside, columns run left to right as on the map, not mirrored.
	float u = atan(p.x, p.z) / (2.0 * PI) + 0.5;
	float v = clamp(acos(clamp(p.y, -1.0, 1.0)) / PI, 0.5 / rows, 1.0 - 0.5 / rows);
	return textureLod(biome_map, vec2(u, v), 0.0);
}

// A point on the unit sphere, raised by its land height. The sea stays flat.
vec3 raised(vec3 p) {
	// Flat at the poles, where the map's columns meet in one point and would make a spike.
	float relief = relief_height * MAP_RELIEF_SCALE * (1.0 - smoothstep(POLE_FLAT_START, POLE_FLAT_END, abs(p.y)));
	return p * (1.0 + max(map_at(p).a - sea_level, 0.0) * relief);
}

// The normal comes from two nearby raised points, so the light shows the relief.
// Done per vertex, not per pixel, to stay cheap on weak phones.
void vertex() {
	float radius = length(VERTEX);
	sphere_pos = VERTEX / radius;
	vec3 side = abs(sphere_pos.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 tangent = normalize(cross(side, sphere_pos));
	vec3 bitangent = cross(sphere_pos, tangent);
	vec3 here = raised(sphere_pos);
	vec3 along_t = raised(normalize(sphere_pos + tangent * NORMAL_STEP));
	vec3 along_b = raised(normalize(sphere_pos + bitangent * NORMAL_STEP));
	NORMAL = normalize(cross(along_t - here, along_b - here));
	VERTEX = here * radius;
}

bool same_color(vec3 a, vec3 b) {
	vec3 apart = a - b;
	return dot(apart, apart) < SAME_COLOR * SAME_COLOR;
}

// The colour with the most say among the sea hexes, or among the land hexes. Hexes of one
// colour add up, which rounds the borders. The runner-up blends in over a narrow edge.
vec3 strongest(vec4 hexes[NEAR], float says[NEAR], float say, bool of_sea) {
	// Away from borders all hexes share one colour. Comparing every pair there too cost
	// most of the globe's frame time.
	vec3 only = vec3(0.0);
	bool found = false;
	bool mixed = false;
	for (int i = 0; i < NEAR; i++) {
		if ((hexes[i].a < sea_level) != of_sea) {
			continue;
		}
		if (!found) {
			only = hexes[i].rgb;
			found = true;
		} else if (!same_color(only, hexes[i].rgb)) {
			mixed = true;
		}
	}
	if (!mixed) {
		return only;
	}
	vec3 first = vec3(0.0);
	vec3 second = vec3(0.0);
	float first_say = 0.0;
	float second_say = 0.0;
	for (int i = 0; i < NEAR; i++) {
		if ((hexes[i].a < sea_level) != of_sea) {
			continue;
		}
		float total = 0.0;
		bool counted = false;
		for (int j = 0; j < NEAR; j++) {
			bool same = (hexes[j].a < sea_level) == of_sea && same_color(hexes[i].rgb, hexes[j].rgb);
			total += same ? says[j] : 0.0;
			counted = counted || (same && j < i);
		}
		if (counted) {
			continue;
		}
		if (total > first_say) {
			second = first;
			second_say = first_say;
			first = hexes[i].rgb;
			first_say = total;
		} else if (total > second_say) {
			second = hexes[i].rgb;
			second_say = total;
		}
	}
	float lead = (first_say - second_say) / say;
	return mix(second, first, second_say > 0.0 ? 0.5 + 0.5 * smoothstep(0.0, EDGE, lead) : 1.0);
}

// 0 below edge and 1 above it, over a soft step as wide as about one screen pixel.
float past(float edge, float soft, float x) {
	return smoothstep(edge - soft, edge + soft, x);
}

// The painted colour at p, with the land's share in alpha: 0 out at sea, 1 inland,
// COAST_SHARE on the coast. It reads single hexes, not the smoothed map, so the borders
// stay sharp however far the globe zooms out. Hexes lie as in map_plane.gd: odd rows
// half a hex to the right.
vec4 painted(vec3 p) {
	ivec2 size = textureSize(biome_map, 0);
	float hex_size = PI / (float(size.y) * ROW_STEP);
	vec3 at = p * WOBBLE_SCALE + 40.0;
	vec3 stray = vec3(noise(at), noise(at + 17.0), noise(at + 31.0)) - 0.5;
	p = normalize(p + stray * 2.0 * WOBBLE * hex_size);
	vec2 spot = vec2(
		(atan(p.x, p.z) / (2.0 * PI) + 0.5) * float(size.x) * SQRT3,
		acos(clamp(p.y, -1.0, 1.0)) / PI * float(size.y) * ROW_STEP + 0.25
	);
	int near_row = int(round((spot.y - FIRST_ROW) / ROW_STEP));
	vec4 hexes[NEAR];
	float says[NEAR];
	float land_say = 0.0;
	float say = 0.0;
	for (int i = 0; i < NEAR; i++) {
		int row = near_row + i / 3 - 1;
		int real_row = clamp(row, 0, size.y - 1);
		float shift = 0.5 + 0.5 * float(real_row & 1);
		int column = int(round(spot.x / SQRT3 - shift)) + i % 3 - 1;
		vec2 away = spot - vec2((float(column) + shift) * SQRT3, FIRST_ROW + float(row) * ROW_STEP);
		hexes[i] = texelFetch(biome_map, ivec2((column + size.x) % size.x, real_row), 0);
		says[i] = exp(-SAY_FALLOFF * dot(away, away));
		say += says[i];
		land_say += hexes[i].a < sea_level ? 0.0 : says[i];
	}
	float share = land_say / say;
	float soft = max(fwidth(share), 0.001);
	float land = past(COAST_SHARE, soft, share);
	// Only a pixel on the coastline shows both sides, so the others pick one colour.
	vec3 water = vec3(0.0);
	if (land < 1.0) {
		water = strongest(hexes, says, say, true);
		float foam = past(FOAM_SHARE, soft, share);
		float outer = past(OUTER_FOAM_FROM, soft, share) * (1.0 - past(OUTER_FOAM_TO, soft, share));
		water = mix(water, FOAM_COLOR, FOAM_STRENGTH * foam + OUTER_FOAM_STRENGTH * outer);
	}
	vec3 ground = vec3(0.0);
	if (land > 0.0) {
		ground = strongest(hexes, says, say, false);
		ground = mix(ground, BEACH_COLOR, BEACH_STRENGTH * (1.0 - past(BEACH_SHARE, soft, share)));
	}
	return vec4(mix(water, ground, land), share);
}

void fragment() {
	vec3 p = normalize(sphere_pos);
	vec4 paint = painted(p);
	bool is_sea = paint.a < COAST_SHARE;
	vec3 color = paint.rgb;
	ALBEDO = color;
	ROUGHNESS = is_sea ? SEA_ROUGHNESS : LAND_ROUGHNESS;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float pole = abs(p.y);
	float aurora_band = smoothstep(0.72, 0.82, pole) * (1.0 - smoothstep(0.9, 0.97, pole));
	float flicker = 0.75 + 0.25 * sin(TIME * 2.0 + p.x * 12.0);

	vec3 glow = color * night_light;
	glow += is_sea ? color * sea_emission : vec3(0.0);
	glow += haze_color * rim * haze_strength;
	glow += aurora_color * aurora_band * flicker * aurora_strength * 0.6;
	EMISSION = glow;
}
