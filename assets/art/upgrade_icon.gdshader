shader_type canvas_item;
render_mode unshaded;


void fragment() {
	vec3 blue = vec3(0.031, 0.074, 0.132);
	float edge = distance(texture(TEXTURE, UV).rgb, blue);
	COLOR.a *= smoothstep(0.028, 0.14, edge);
}
