shader_type canvas_item;
render_mode unshaded;


uniform sampler2D rock : source_color, filter_linear, repeat_enable;
uniform sampler2D matter : filter_nearest, repeat_disable;
uniform sampler2D skyline : filter_linear, repeat_disable;
uniform vec4 turf : source_color;
uniform vec4 soil : source_color;
uniform vec4 stone : source_color;
uniform vec4 glint : source_color;
uniform int biome;
uniform bool dynamic_terrain;
uniform float clock;
uniform float wind;

void fragment(){
    vec2 px = TEXTURE_PIXEL_SIZE;


    vec2 p = floor(UV/px + vec2(.003)) + vec2(.5);
    vec2 at = p*px;
    float id = floor(texture(TEXTURE,at).r*255.+.5);
    float loose = floor(texture(matter,at).r*255.+.5);
    float depth = p.y-dot(texture(skyline,vec2(at.x,.5)).rg,vec2(255.,65280.));
    vec3 dark = vec3(.043,.073,.125);
    vec4 ink;
    if (id<.5 && loose<.5){
        if (!dynamic_terrain || depth<4.) discard;
        ink = vec4(vec3(.10,.12,.17), .88*smoothstep(4.,53.,depth));
    } else if (id<.5 && loose>3.5){
        float crest = 1.-step(.012,texture(matter,at-vec2(0.,2.*px.y)).r);
        if(loose<4.5){
            float wave = .5+.5*sin(p.x*.067+p.y*.25-clock*(1.7+wind*.17));
            vec3 lake = mix(vec3(.046,.27,.39),vec3(.1,.55,.67),wave);
            ink = vec4(mix(lake,vec3(.69,.96,1.),crest*.84),.84+.13*crest);
        }else{
            float f = texture(rock,(p+vec2(-wind,42.)*clock)*vec2(.018,.011)).r;
            float heat = smoothstep(.06,.65,f+.12-.30*crest);
            ink = vec4(mix(vec3(1.,.16,.02),vec3(1.,.98,.52),heat),.78+.22*heat-.5*crest);
        }
    } else {
        float mat = id<.5 ? loose : mod(id,8.);
        float above = texture(TEXTURE,at-vec2(0.,px.y)).r;
        float edge = id<.5 ? 1.-step(.01,texture(matter,at-vec2(0.,2.*px.y)).r) : 1.-step(.0018,above);
        vec2 st = (vec2(p.x,p.y+.11*p.x)+vec2(47.+float(biome)*159.,-119.))/vec2(945.,615.);
        float v = dot(texture(rock,st).rgb, vec3(.26,.64,.10));
        float light = 1.-smoothstep(0.,100.,depth);
        vec3 tint = mix(stone.rgb,soil.rgb,light*.73);
        float fade = .76;


        if(mat==6.) tint=mix(turf.rgb,tint,.77*smoothstep(1.,10.,depth+(v-.38)*9.));
        if(mat==1. && id>=64.) { tint=mix(soil.rgb,glint.rgb,.39); fade=.4; }
        else if(mat==1. && id>=32.) { tint=mix(soil.rgb,vec3(.79,.51,.28),.55); fade=.52; }
        if(mat==3.) {
            tint=vec3(.86,.66,.36);


            if(biome==5 && id>0. && !dynamic_terrain) {
                float bank=smoothstep(.02,.63,v)*smoothstep(17.,27.,depth)*(1.-smoothstep(32.,43.,depth));
                tint=mix(tint*.75,vec3(.79,.66,.42),bank)*(.51+.43*bank+.27*edge);
            }
            fade=.32;
        }
        if(mat==7.) tint=id>=16. ? vec3(.34,.78,1.) : vec3(.62,.9,.84);
        vec3 rgb = mix(dark,tint*(.31+1.24*v),.73+.2*light);
        if(mat==3. || mat==6. || mat==7.) rgb = tint*(.67+.75*v);
        if(mod(id,16.)>=8.) rgb=mix(rgb,vec3(.08,.075,.108),.61)+edge*vec3(.57,.24,.06);
        else rgb+=glint.rgb*(.34*edge+.11*(1.-smoothstep(0.,4.,depth)));
        rgb=mix(rgb,dark,fade*smoothstep(10.,155.,depth));
        ink=vec4(rgb*(1.-.34*step(704.,p.y)),1.);
    }
    COLOR=ink;
}
