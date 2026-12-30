shader_type canvas_item;
render_mode unshaded;


uniform int edition;
uniform vec4 face;
uniform vec4 light : source_color;
uniform float clock;
uniform float arrival;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float ellipse(vec2 p, vec4 shape) {
	vec2 offset = (p - shape.xy) / shape.zw;
	return 1.0 - smoothstep(.55, 1.05, dot(offset, offset));
}

void fragment() {
	vec2 p = UV * vec2(1672., 941.);
	vec4 paint = texture(TEXTURE, UV);
	vec3 rgb = paint.rgb;
	float luma = dot(rgb, vec3(.299,.587,.114));
	float face_mask = 1.-ellipse(p,face);
	float gleam = .5 + .5*sin(2.2*clock + p.x*.007 - p.y*.005);
	float chroma = max(max(rgb.r,rgb.g),rgb.b)-min(min(rgb.r,rgb.g),rgb.b);
	float cold = smoothstep(.07,.43,rgb.b-rgb.r);
	float warm = smoothstep(.04,.46,rgb.r-rgb.b);
	float reflector = smoothstep(.56,.89,luma)*.8+.5*smoothstep(.21,.77,chroma);
	float wave = .5+.5*sin(clock*1.8+p.x*.006-p.y*.005);
	float beam = fract(.164*clock-.71*UV.x-.246*UV.y);
	float sweep = smoothstep(.79,.96,beam)*(1.-smoothstep(.96,1.,beam));
	vec3 lit = light.rgb*(reflector*sweep*.225 + (gleam-.36)*.072);
	if (edition==0) {
		lit += light.rgb*warm*gleam*.111;
		lit += vec3(.55,.82,1.)*cold*wave*.23;
	} else if (edition==1) {
		lit += light.rgb*cold*wave*.15;
		lit += light.rgb*ellipse(p,vec4(283.,178.,635.,272.))*gleam*gleam*.18;
	} else if (edition==2) {
		lit += light.rgb*cold*wave*.13;
		lit += vec3(1.,.42,.09)*warm*gleam*.09;
	} else if (edition==3) {
		float flash = pow(max(0.,sin(clock*1.7)),26.);
		lit += light.rgb*(cold*.18*gleam + .24*flash*ellipse(p,vec4(315.,185.,660.,420.)));
		lit += vec3(1.,.11,.45)*warm*wave*.14;
	} else {
		lit += light.rgb*cold*(.18*gleam+.06);
		lit += vec3(1.,.6,.14)*warm*wave*.145;
	}
	vec3 base = rgb + lit*face_mask;
	float burst = length((p-face.xy)*vec2(.84,1.));
	base += (1.-arrival) * vec3(.17,.15,.125);
	base += (1.-smoothstep(10.,170.,abs(burst-1420.*arrival))) * light.rgb*.5*(1.-arrival);
	COLOR = vec4(base,paint.a)*tint;
}
