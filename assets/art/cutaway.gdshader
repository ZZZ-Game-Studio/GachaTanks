shader_type canvas_item;
render_mode unshaded;


uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D matter : filter_nearest, repeat_disable;
uniform sampler2D skyline : filter_linear, repeat_disable;
uniform vec4 turf : source_color;
uniform vec4 soil : source_color;
uniform vec4 stone : source_color;
uniform vec4 glint : source_color;
uniform int biome = 0;
uniform bool dynamic_terrain = false;
uniform int quality = 2;
uniform float clock = 0.0;
uniform float wind = 0.0;

float grain(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1051,.103,.0973));
	q += dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}

float fire_noise(vec2 p) {
	vec2 q = floor(p);
	vec2 w = fract(p);
	w = w*w*(3.-2.*w);
	return mix(mix(grain(q),grain(q+vec2(1.,0.)),w.x),
		mix(grain(q+vec2(0.,1.)),grain(q+vec2(1.)),w.x),w.y);
}

float lum(vec3 c) {
	return dot(c,vec3(.263,.638,.099));
}

#define SOLID(at) step(.0018,texture(TEXTURE,at).r)

void fragment() {
	vec2 pix = TEXTURE_PIXEL_SIZE;


	highp vec2 p = UV / pix;
	p = floor(p*512. + vec2(.5))*(1./512.);
	vec2 sample_uv = p*pix;
	float id = floor(texture(TEXTURE,sample_uv).r*255.+.5);
	float loose = floor(texture(matter,sample_uv).r*255.+.5);
	vec3 rgb = vec3(0.);
	float alpha = 1.;
	if (id<.5 && loose<.5) {
		if (!dynamic_terrain) {
			discard;
		}
		float distance_down = p.y-dot(texture(skyline,vec2(sample_uv.x,.5)).rg,vec2(255.,65280.));
		if(distance_down < 4.) {
			discard;
		}

		float stratum = lum(texture(rock,p/vec2(877.,459.)).rgb);
		float edge = SOLID(sample_uv-vec2(0.,pix.y*4.));
		rgb = vec3(.041,.073,.129)+vec3(.18,.16,.13)*stratum;
		rgb *= 1.-.34*edge;
		alpha = smoothstep(4.,53.,distance_down)*.88;
	} else if (id<.5 && (loose>3.5)) {
		if (loose<4.5) {
			float free_top = 1.-step(.012,texture(matter,sample_uv-vec2(0.,pix.y*2.)).r);
			float shimmer = .52+.25*sin(p.x*.067+p.y*.24-clock*(1.55+wind*.22))
				+.23*sin(p.x*.123+p.y*1.35+clock*1.4);
			float foam = .62+grain(floor(vec2(p.x*.09-clock*wind*.09,p.y*.6)))*.46;
			vec3 blue = mix(vec3(.037,.174,.276),vec3(.12,.64,.73),shimmer*.82);
			rgb = mix(blue,vec3(.65,.95,1.),free_top*foam*.83);
			rgb+=vec3(.2,.31,.28)*smoothstep(.86,.995,shimmer);
			alpha = .81+.16*free_top;
		} else {


			float t = clock;
			float drift = 1.7*sin(p.y*.22+t*6.4) + wind*.57*sin(p.y*.13+t*3.);
			vec2 fire_uv = vec2((p.x+drift)*.18,(p.y+t*39.)*.093);
			float twist = fire_noise(fire_uv*.53+vec2(8.3,t*.45));
			fire_uv.x += 1.65*(twist-.5);
			float body = fire_noise(fire_uv);
			float heat = body*.77 + twist*.23;
			float base = .32;
			float crown = .2;
			if (quality>0) {
				heat = heat*.80 + .20*fire_noise(fire_uv*2.23+vec2(13.,t*1.1));
				float stem = 0.;
				float top = 0.;
				for (int i=1;i<=5;i++) {
					float h = float(i);
					top += step(4.5/255.,texture(matter,sample_uv-vec2(0.,h*h*.86+1.)*pix).r);
					stem += step(4.5/255.,texture(matter,sample_uv+vec2(0.,h*h*1.40+1.)*pix).r);
				}
				base = 1. - stem*.2;
				crown = 1. - top*.2;
			}
			float f = smoothstep(.025,.99,heat+base*.49-.14-.27*crown);
			float tongues = smoothstep(.38,.58,heat+.33-.65*crown+.29*base);
			vec3 edge = vec3(.97,.14,.026);
			rgb = mix(edge,vec3(1.,.57,.065),smoothstep(.03,.51,f));
			rgb = mix(rgb,vec3(1.,.95,.43),smoothstep(.46,.84,f));
			rgb = mix(rgb,vec3(1.,1.,.89),smoothstep(.84,1.,f));
			alpha = .036+.964*tongues;

		}
	} else {
		bool charred = mod(id,16.)>=8.;
		float material = id<.5 ? loose : mod(id,8.);
		float depth = p.y-dot(texture(skyline,vec2(sample_uv.x,.5)).rg,vec2(255.,65280.));
		float light = 1.-smoothstep(0.,95.,max(0.,depth));
		float micro = grain(floor(p));
		vec2 q = vec2(p.x,p.y+.11*p.x-8.*sin(p.x*.018)+4.*sin(p.x*.043));
		vec2 st = (q+vec2(47.+float(biome)*159.,-119.))/vec2(945.,615.);
		vec3 raw = texture(rock,st).rgb;
		float v = lum(raw);
		float detail = micro*.08-.04;
		if (quality>0) {
			vec3 fines = texture(rock,vec2(-st.x*2.67,st.y*2.4+.7)).rgb;
			float shade = smoothstep(.07,.65,v);
			v = mix(v,lum(fines),.34-.25*shade);
			detail += (lum(fines)-.27)*.08;
		}
		float a = 1.-SOLID(sample_uv-vec2(0.,pix.y));
		float b = 1.-SOLID(sample_uv-vec2(pix.x,0.));
		float c = 1.-SOLID(sample_uv+vec2(pix.x,0.));
		float d = 1.-SOLID(sample_uv+vec2(0.,pix.y));
		float edge = max(a,.62*max(b,c));
		float bevel = 1.-SOLID(sample_uv-vec2(0.,pix.y*4.));
		float side = 1.-SOLID(sample_uv-vec2(3.,1.)*pix);
		if (id<.5) {
			edge = 1.-step(.01,texture(matter,sample_uv-vec2(0.,pix.y*2.)).r);
			bevel = edge;
			side = 0.;
		} else {
			alpha = 1.-clamp((a+b+c+d)*.105,0.,.4);
		}
		float contrast = max(.12,(v-.16)*1.9+.4);
		vec3 dark = vec3(.043,.073,.125);
		vec3 earth = mix(stone.rgb,soil.rgb,smoothstep(.06,.95,light)*.7);
		vec3 lit = mix(earth,glint.rgb,.25);
		rgb = mix(dark,lit*contrast,.58+.27*light)+detail;
		rgb += (raw-vec3(lum(raw)))*.22;
		if (material==1. && id>=64.) {

			float rake = .5+.5*sin(q.x*.39+q.y*2.0+v*3.);
			vec3 seam = mix(soil.rgb,glint.rgb,.39)*(.54+.5*v+.10*rake);
			rgb = mix(rgb,seam,.69)+glint.rgb*(.08*max(d,edge));
		} else if (material==1. && id>=32.) {

			float chip = grain(floor(q/vec2(2.8,2.)));
			rgb = mix(rgb,mix(soil.rgb,vec3(.79,.51,.28),.55)*(.57+.50*chip+.2*micro),.70);
		} else if (material==2.) {
			rgb = mix(rgb,stone.rgb*contrast,.40);
		} else if (material==3.) {
			vec3 sand = vec3(.86,.66,.36)*(.79+.7*v+detail);
			if (biome==5 && id>.5 && !dynamic_terrain) {
				float seam = depth+(v-.4)*13.+detail*26.;
				float bank = smoothstep(18.,29.,seam)*(1.-smoothstep(30.,43.,seam));
				rgb = mix(rgb,sand,.23+.30*bank+.19*edge);
			} else {
				rgb = mix(rgb,sand,.75);
			}
		} else if (material==6.) {
			vec3 grass = turf.rgb*(.72+.95*v+detail);
			float clump = sin(p.x*.19)+sin(p.x*.41)+2.8*(v-.43);
			float roots = smoothstep(1.,10.,max(0.,depth)+1.5*clump+8.*detail);
			rgb = mix(rgb*.84,grass,.84-.71*roots);
			rgb+=turf.rgb*.15*bevel;
			if (biome==6) {
				rgb = mix(rgb,vec3(.67,.87,.99)+detail,.74+.16*bevel-.45*roots);
			}
		} else if (material==7. && id>=16.) {

			vec2 cell = mat2(vec2(.075,.017),vec2(-.037,.069))*p;
			vec2 local = fract(cell);
			float face = grain(floor(cell)+step(1.,local.x+local.y)*3.);
			float vein = min(min(local.x,local.y),abs(local.x+local.y-1.0));
			float crystal = 1.-smoothstep(.016,.08,vein);
			float caustic = pow(.5+.5*cos((p.x+.56*p.y)*.15+clock*2.),7.);
			rgb = mix(vec3(.10,.45,.85),vec3(.49,.92,.99),.24+.72*face);
			rgb += vec3(.52,.65,.72)*(.45*crystal+.37*caustic*face+.54*bevel);
			rgb += vec3(.38,.62,.96)*edge;
		} else if (material==7.) {
			float bubble = smoothstep(.77,.89,length(fract(p*vec2(.132,.107))-.5)*1.65);
			rgb = mix(vec3(.26,.61,.66),vec3(.82,.99,1.),.44+.22*bubble+v*.33);
		}
		if (charred) {
			rgb = mix(rgb,vec3(.08,.075,.108),.61);
			rgb += vec3(.64,.23,.042)*edge*(.54+micro*.77);
		} else {
			rgb += glint.rgb*(.17*bevel+.12*side+.31*edge);
		}
		rgb *= 1.-.32*d;

		float dim = dynamic_terrain && material==3. ? .32 : .76;
		if (dynamic_terrain && material==1. && id>=32.) { dim = id>=64. ? .39 : .52; }
		rgb = mix(rgb,dark,dim*smoothstep(8.,154.,max(0.,depth)));
		if (p.y>=704.) { rgb*=.66; }
	}
	COLOR = vec4(rgb,alpha);
}
