// Bends a layer of the map board as bend.gdshaderinc says: its marks, dots, borders and
// props roll up into the planet with the fills.
shader_type canvas_item;

#include "res://src/render/bend.gdshaderinc"

void vertex() {
	float z;
	VERTEX = bend_vertex(VERTEX, MODEL_MATRIX, z);
	bend_z = z;
}

void fragment() {
	COLOR = bend_shade(COLOR, bend_z);
}
