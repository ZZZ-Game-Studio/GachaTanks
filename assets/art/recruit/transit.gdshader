shader_type canvas_item;
render_mode unshaded;


uniform float flight = 0.0;
uniform vec2 head = vec2(0.0);
uniform float bank = 0.3;
uniform vec3 ion : source_color = vec3(1.0,0.62,0.23);
uniform float shine = 1.0;
uniform bool at_rest = false;

float sq(float x) { return x*x; }
float halo(float r, float s) { return 1.0 / (1.0+sq(r/s)); }
float strip(vec2 v, float wide, float far) {
	return halo(v.y,wide)*halo(v.x,far);
}
vec3 prism(float d) {
	return max(vec3(0.0),1.0-abs(vec3(-0.70,0.0,0.71)+d)*0.91);
}
vec2 rotate_2d(vec2 xy, float r) {
	float a=cos(r), b=sin(r);
	return vec2(a*xy.x-b*xy.y,b*xy.x+a*xy.y);
}
void fragment() {
	float u=flight;
	vec2 p=UV*vec2(1280.0,720.0);
	vec2 st=UV-0.5;
	float vig=smoothstep(0.05,0.56,dot(st,st));
	if(at_rest) {
		vec3 color=texture(TEXTURE,UV).rgb;
		COLOR = vec4(mix(vec3(0.014,0.038,0.102),color,0.3-0.18*vig),1.);
	} else {
		float ignition=smoothstep(0.00,0.19,u);
		float turn=smoothstep(0.20,0.60,u);
		float flash=halo(u-0.53,0.028);
		float exit=smoothstep(0.84,1.0,u);
		float zoom=1.10+0.18*turn-0.09*exit;
		vec2 sc=rotate_2d(st*vec2(1.778,1.),0.035-turn*.094+exit*.03)/vec2(1.778,1.);
		sc=sc/zoom+.5+vec2(.094*turn-.036,-.020+.093*turn);
		vec3 scene=texture(TEXTURE,sc).rgb*(1.0-.24*vig);
		vec3 blue=vec3(.13,.64,1.);
		vec3 c=mix(blue,ion,smoothstep(.35,.53,u));
		vec2 v=rotate_2d(p-head,-bank);
		float back=max(-v.x,0.0);
		float k=0.38+0.83*turn+.2*ignition+0.11*sin(32.*u)+0.73*flash+exit;
		float r=length(v);
		float f=back/1200.;
		float hyp=1.0+.27*sin(u*26.)+.12*cos(u*79.);
		float spread=k*(4.4+36.*f+8.*sqrt(f));
		float taper=(1.0-smoothstep(-1.,14.,v.x))*(1.0-smoothstep(.06+.30*ignition,1.0,f));
		float cross_y=v.y-48.*f*f;
		float gs=cross_y/spread;
		float wake=exp2(-1.32*gs*gs)*taper;
		float hot=exp2(-8.*gs*gs)*taper;
		float hazy=halo(gs,3.67)*taper;
		float feather=halo(abs(gs+.10*sin(v.x*.029+u*16.))-.93,.13)*taper;
		float threads=0.;
		for(int j=0;j<4;j++) {
			float index=float(j);
			float offset=(1.+.64*index)*sin(index*1.71+v.x*.008+u*11.);
			threads+=halo(cross_y-offset*spread*(.28+f),1.+f*1.82);
		}
		vec3 tail=(wake*1.12+.33*hazy+.73*feather+.44*threads*taper)*c;
		tail+=sqrt(c)*hot*(1.28-.9*f);
		tail+=vec3(.35,.44,.97)*halo(gs+1.38,.59)*taper*.55;
		vec3 source=tail+halo(r,123.*k)*c*(.43+.57*flash);
		source+=halo(r,21.*k)*(c+vec3(.58))*3.32;
		source+=halo(r,278.*k)*c*.14;

		vec2 ray=p-head;
		float spike=strip(ray,1.45*k,151.*k)+strip(ray.yx,1.9*k,39.*k);
		spike+=strip(rotate_2d(ray,.93),1.77*k,53.*k)*.91;
		spike+=strip(rotate_2d(ray,-.93),1.77*k,53.*k)*.91;
		source+=(c+vec3(.65))*spike*(.79+hyp*.52+flash);
		source+=c*strip(ray,13.*k,232.*k)*.44;
		float lens=smoothstep(.386,.53,u)*(1.-smoothstep(.72,.91,u));
		float rd=r-(42.+132.*smoothstep(.39,.68,u)+54.*u);
		float ratio=v.y/max(1.,r);
		source+=lens*shine*prism(rd*.054)*pow(abs(ratio),1.87)*(.54+halo(rd,7.2)*.67);
		source+=c*halo(rd,11.)*.36*lens;
		vec2 ghost=vec2(640.,360.)-head;
		source+=vec3(.91,.41,.11)*halo(length(ray-ghost*1.68),34.)*.19*lens;
		source+=vec3(.68,.25,.64)*halo(length(ray-ghost*2.19)-31.,8.)*.27*lens;
		source+=c*flash*.29;
		source*=smoothstep(.016,.102,u);
		vec3 tone=1.0-exp(-source*1.16);
		vec3 result=1.-(1.-scene)*(1.-tone);
		result+=.185*source*source/(1.+source*source);
		COLOR=vec4(result,1.);
	}
}
