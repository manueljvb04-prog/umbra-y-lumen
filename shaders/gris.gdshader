shader_type canvas_item;
// Foto de periódico: todo a grises cálidos.
void fragment() {
	float g = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = vec3(g) * vec3(1.0, 0.965, 0.9);
}
