// The planet globe. All detail is procedural noise, with no textures, so it runs on
// old phones and on the gl_compatibility renderer. Values come from globe_params.gd.
shader_type spatial;

uniform vec3 noise_offset = vec3(0.0);
uniform vec3 land_low_color : source_color = vec3(0.3, 0.55, 0.25);
uniform vec3 land_high_color : source_color = vec3(0.55, 0.45, 0.3);
uniform vec3 sea_color : source_color = vec3(0.1, 0.3, 0.75);
// Noise heights run from 0 to 1. Below sea_level is sea, so 0 means no sea.
uniform float sea_level = 0.5;
uniform float sea_emission = 0.0;
uniform float night_light = 0.05;
uniform vec3 haze_color : source_color = vec3(0.6, 0.8, 1.0);
uniform float haze_strength = 0.5;
uniform vec3 aurora_color : source_color = vec3(0.3, 1.0, 0.6);
uniform float aurora_strength = 0.0;
uniform float relief_height = 0.04;
// How much each finer octave adds: higher is rougher.
uniform float relief_gain = 0.5;

const float CONTINENT_SCALE = 1.6;
const int OCTAVES = 4;
const float NORMAL_STEP = 0.01;

varying vec3 sphere_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x00 = mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x);
	float x10 = mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x);
	float x01 = mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x);
	float x11 = mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(x00, x10, f.y), mix(x01, x11, f.y), f.z);
}

// A height in [0, 1] for a point on the unit sphere.
float height_at(vec3 p) {
	vec3 q = p * CONTINENT_SCALE + noise_offset;
	float sum = 0.0;
	float amplitude = 1.0;
	float total = 0.0;
	for (int i = 0; i < OCTAVES; i++) {
		sum += amplitude * value_noise(q);
		total += amplitude;
		q *= 2.0;
		amplitude *= relief_gain;
	}
	return sum / total;
}

// A point on the unit sphere, raised by its land height. The sea stays flat.
vec3 raised(vec3 p) {
	return p * (1.0 + max(height_at(p) - sea_level, 0.0) * relief_height);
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
	float h = height_at(p);
	bool is_sea = h < sea_level;
	float land_t = clamp((h - sea_level) / max(1.0 - sea_level, 0.001), 0.0, 1.0);
	vec3 color = is_sea ? sea_color : mix(land_low_color, land_high_color, land_t);
	ALBEDO = color;
	ROUGHNESS = is_sea ? 0.35 : 0.9;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float pole = abs(p.y);
	float aurora_band = smoothstep(0.72, 0.82, pole) * (1.0 - smoothstep(0.9, 0.97, pole));
	float flicker = 0.75 + 0.25 * sin(TIME * 2.0 + p.x * 12.0);

	vec3 glow = color * night_light;
	glow += is_sea ? sea_color * sea_emission : vec3(0.0);
	glow += haze_color * rim * haze_strength;
	glow += aurora_color * aurora_band * flicker * aurora_strength * 0.6;
	EMISSION = glow;
}
