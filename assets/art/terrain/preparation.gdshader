shader_type canvas_item;
render_mode unshaded, blend_disabled;


uniform vec4 ink : source_color;
varying float show_field;

void vertex() {
	show_field = mix(0.19 * 0.90, 0.19 * 0.16, VERTEX.y / 720.);
}

void fragment() {
	COLOR = vec4(mix(ink.rgb, COLOR.rgb, show_field * COLOR.a), 1.);
}
