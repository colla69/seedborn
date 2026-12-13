// The planet globe, drawn from the region map: globe_map.gd unrolls the map into one
// pixel per hex, the biome color in RGB and the height in alpha. Light, haze and aurora
// come from globe_params.gd. Runs on the gl_compatibility renderer.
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

varying vec3 sphere_pos;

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
	return p * (1.0 + max(map_at(p).a - sea_level, 0.0) * relief_height * MAP_RELIEF_SCALE);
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

void fragment() {
	vec3 p = normalize(sphere_pos);
	vec4 hex = map_at(p);
	bool is_sea = hex.a < sea_level;
	vec3 color = hex.rgb;
	ALBEDO = color;
	ROUGHNESS = is_sea ? 0.35 : 0.9;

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
