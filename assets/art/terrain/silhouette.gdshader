shader_type canvas_item;
render_mode unshaded;

uniform vec4 rim : source_color = vec4(.65,.94,1.,1.);
uniform float scale_px = .076;
uniform vec2 custom_outline = vec2(0.);
varying vec4 ink;


bool hull(vec2 pixel) {
	return pixel.x < .5 && (custom_outline.y > 0. || (pixel.x < .06 && pixel.x < pixel.y));
}
void vertex() {
	ink = COLOR;
	if (hull(TEXTURE_PIXEL_SIZE)) {
		vec2 border = (UV*2.-1.)*2.35;
		if (custom_outline.y > 0.) {
			VERTEX += vec2(sign(custom_outline.x),1.) * border;
			UV += border*abs(custom_outline);
		} else {
			VERTEX += border;
			UV += border*TEXTURE_PIXEL_SIZE/scale_px;
		}
	}
}

float bound(vec2 uv) {
	return step(0.,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)));
}

#define OPACITY(at) (texture(TEXTURE,at).a*bound(at))

void fragment() {
	if (hull(TEXTURE_PIXEL_SIZE)) {
		vec2 size = custom_outline.y > 0. ? abs(custom_outline) : TEXTURE_PIXEL_SIZE/scale_px;
		vec4 plate = texture(TEXTURE,UV);
		float mask = smoothstep(.27,.8,OPACITY(UV));
		vec2 cover;
		for (int i=0;i<2;i++) {
			vec2 r = size*(i==0 ? 1.04 : 2.07);
			vec2 h = vec2(r.x,0.);
			vec2 v = vec2(0.,r.y);
			vec2 d = r*.707;
			vec2 e = vec2(d.x,-d.y);
			float a = max(OPACITY(UV+h),OPACITY(UV-h));
			float b = max(OPACITY(UV+v),OPACITY(UV-v));
			float c = max(OPACITY(UV+d),OPACITY(UV-d));
			float f = max(OPACITY(UV+e),OPACITY(UV-e));
			cover[i] = max(max(a,b),max(c,f));
		}
		float inner = smoothstep(.18,.72,cover.x);
		float outer = smoothstep(.16,.74,cover.y);
		vec3 shade = mix(vec3(.021,.047,.084),rim.rgb,inner*.92);
		vec3 paint = (plate.rgb*ink.rgb-vec3(.31))*1.21+vec3(.36);
		COLOR = vec4(mix(shade,paint,mask),max(outer,mask)*ink.a);
	}
}
