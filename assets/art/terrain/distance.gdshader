shader_type canvas_item;
render_mode unshaded;


uniform vec2 subject[5];
uniform int count = 0;
uniform bool high_detail = true;

void fragment() {
	vec2 world = UV * vec2(1290.,587.)-vec2(5.);
	float range2 = 4.;
	for (int i = 0; i < count; i++) {
		vec2 offset = (world - subject[i]) / vec2(129.,95.);
		range2 = min(range2, dot(offset,offset));
	}
	float focus = 1.0-smoothstep(.055,1.23,range2);


	float haze = smoothstep(145.,490.,world.y);
	float lod = high_detail ? mix(.18+.81*haze,2.32,focus) : 0.;
	vec4 sample_rgba = textureLod(TEXTURE,UV,lod);
	vec3 art = sample_rgba.rgb;
	float grey = dot(art,vec3(.263,.638,.099));
	art = mix(art,vec3(grey),.15*haze+.40*focus);
	vec3 veil = vec3(.092,.155,.236);
	art = mix(art,veil,.025+.185*haze+.395*focus);
	COLOR = vec4(art,sample_rgba.a);
}
