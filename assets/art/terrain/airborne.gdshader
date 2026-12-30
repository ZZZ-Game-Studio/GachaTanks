shader_type canvas_item;
render_mode unshaded;


uniform sampler2D records : filter_nearest, repeat_disable;
uniform sampler2D floors : filter_nearest, repeat_disable;
uniform int limit;
uniform int batch_size;
uniform float now;
uniform float dv;
uniform float tick_s;
uniform vec4 earth : source_color;
uniform vec4 sand : source_color;
varying flat vec4 packet;
varying vec2 rel;
varying flat vec3 grain;

varying flat vec4 neighbor;
varying flat vec4 neighbor2;
varying flat vec4 neighbor3;
float front(vec4 data,vec4 motion) {
    float x = data.x;
    float y = data.y;
    float h = data.z;


    float n = now - motion.x;
    if (motion.x >= 0.0 && n > 0.0) {
        float ramp = clamp(floor((490.0-motion.y)/dv), 0.0, n);
        float travel = tick_s*(ramp*motion.y + dv*ramp*(ramp+1.0)*0.5 + (n-ramp)*490.0);
        vec2 bytes = texelFetch(floors,ivec2(int(x),0),0).rg;
        float ground = floor(dot(bytes,vec2(255.0,65280.0))+0.5);
        vec4 hull = texelFetch(floors,ivec2(int(x),1),0);
        float roof = floor(dot(hull.rg,vec2(255.,65280.))+.5);
        float base = floor(dot(hull.ba,vec2(255.,65280.))+.5);


        if (roof>0. && floor(y)-h+1.<base-1. && (motion.z==0. || floor(y)<=roof)) {
            ground = min(ground,roof);
        }
        y = min(y+travel,ground-1.0);
    }
    return y;
}


ivec2 record_at(int i) {
    return ivec2((i%256)*2, i/256);
}

void vertex() {
    int item = INSTANCE_ID*batch_size+int(VERTEX.x);
    ivec2 at = record_at(item);
    vec4 data=texelFetch(records,at,0);
    vec4 motion=texelFetch(records,at+ivec2(1,0),0);
    float x=data.x;
    float y=front(data,motion);
    float h=data.z;
    float k=motion.w;
    float side=motion.y>90. ? motion.z : 2.;
    float tail = side < 1.5 && k < 5.5 ? 4.0 + k : 0.0;
    float lean = tail > 0.0 ? -2.0 * side : 0.0;
    rel = vec2(UV.x * (1.0 + abs(lean)) + min(0.0, lean), UV.y * (h + tail) - tail);
    neighbor=vec4(0.);
    neighbor2=vec4(0.);
    neighbor3=vec4(0.);
    bool skip=item>=limit;


    int shift = int(x)&3;
    int group = item-shift;
    if (!skip && group>=0 && group+3<limit && h>=6. && data.w==h && motion.z==0.) {
        int firstX=int(x)-shift;
        vec4 firstData=texelFetch(records,record_at(group),0);
        bool valid=true;
        float start=-tail;
        float finish=h;
        for (int j=0;j<4;j++){
            int n=group+j;
            ivec2 at2=record_at(n);
            vec4 q=texelFetch(records,at2,0);
            vec4 v=texelFetch(records,at2+ivec2(1,0),0);
            valid=valid && q.x==float(firstX+j) && q.z>=6. && q.w==q.z && v.z==0. && abs(q.y-firstData.y)<=26.;
            if (shift==0 && j>0) {
                float dy=floor(front(q,v))-q.z-(floor(y)-h);
                float t=v.y>90. && v.w<5.5 ? 4.+v.w : 0.;
                start=min(start,dy-t);
                finish=max(finish,dy+q.z);
                vec4 column=vec4(q.z,dy,v.w,t);
                if (j==1) neighbor=column;
                else if (j==2) neighbor2=column;
                else neighbor3=column;
            }
        }
        if (valid) {
            skip=shift!=0;
            rel=vec2(UV.x*4.,mix(start,finish,UV.y));
        } else {
            neighbor.x=0.;
        }
    }
    VERTEX = rel + vec2(x, floor(y) + 1.0 - h);
    if (skip) VERTEX=vec2(0.0);
    packet = vec4(h, data.w, k, tail);
    grain = vec3(lean, mod(k, 2.0), mod(x,384.0));
}

void fragment() {
    vec4 pa=packet;
    vec3 gr=grain;
    vec2 pos=rel;
    if (neighbor.x>0.) {
        if(pos.x>=1.) {
            float col=floor(pos.x);
            vec4 sample4=pos.x<2.?neighbor:(pos.x<3.?neighbor2:neighbor3);
            pa=vec4(sample4.xx,sample4.zw);
            gr=vec3(0.,mod(pa.z,2.),gr.z+col);
            pos-=vec2(col,sample4.y);
        }
        if(pos.y< -pa.w||pos.y>=pa.x) discard;
    }
    bool gold = pa.y > 0.0;
    float k = pa.z;
    vec3 base = (gold ? sand.rgb : earth.rgb) * (1.0 - 0.014 * k);
    vec4 ink = vec4(base, 1.0);
    if (pos.y < 0.0) {
        float tx = pos.x - gr.x * (-pos.y / max(pa.w, 1.0));
        ink.a = tx < 0.0 || tx >= 1.0 ? 0.0 : 0.46;
    } else if (pos.x < 0.0 || pos.x >= 1.0) {
        ink.a = 0.0;
    } else if (pa.x >= 6.0) {
        if (k < 11.5 && pos.y < 1.0 + gr.y) {
            ink.rgb = mix(base, vec3(1.0), 0.33);
        } else {
            vec2 src = vec2(gr.z + 0.5, 368.0 - floor(pa.x * 0.5) + pos.y);
            vec4 tint = vec4(gold ? vec3(1.0) : mix(earth.rgb,vec3(1.0),0.36), abs(pa.y) / pa.x);
            ink = texture(TEXTURE, src * TEXTURE_PIXEL_SIZE) * tint;
        }
    }
    COLOR = ink;
}
