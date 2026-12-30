shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float wind = 0.0;


void vertex() {
	float height = UV.x;
	float bend = wind * .125 + (.055 + abs(wind) * .024) *
		(sin(clock * 3.25 - VERTEX.x * .028) + .32 * sin(clock * 7.0 + VERTEX.x * .087));
	VERTEX.xy += vec2(bend, bend*bend*.29) * height;
}
