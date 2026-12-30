shader_type canvas_item;
render_mode unshaded;


uniform sampler2D reverse_face : source_color, filter_linear, repeat_disable;
uniform float yaw = 0.;
uniform float pitch = 0.;
uniform float roll = 0.;
uniform float sweep = -1.;
uniform vec3 gilt : source_color = vec3(1.,.73,.28);
uniform float light = 0.;
vec2 rot(vec2 p,float a){
	float c=cos(a);float s=sin(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
vec3 orient(vec3 p){
	p.xy=rot(p.xy,-roll);
	p.yz=rot(p.yz,-pitch);
	p.xz=rot(p.xz,-yaw);
	return p;
}
float peak(float d){return 1.0/(1.0+d*d);}
void fragment(){
	const float camera=4.1;
	vec2 coord=(UV-.5)*3.2;
	vec3 eye=orient(vec3(0.,0.,-camera));
	vec3 ray=orient(vec3(coord,camera));
	vec3 half_bounds=vec3(.8,1.,.034);
	vec3 inv=1./(sign(ray+vec3(.000001))*max(abs(ray),vec3(.000001)));
	vec3 a=(-eye-half_bounds)*inv;
	vec3 b=(-eye+half_bounds)*inv;
	vec3 lo=min(a,b);
	vec3 hi=max(a,b);
	float enter=max(lo.x,max(lo.y,lo.z));
	float leave=min(hi.x,min(hi.y,hi.z));
	vec3 p=eye+ray*enter;
	vec3 n=abs(p)/half_bounds;
	bool side=(lo.x>lo.z||lo.y>lo.z);
	bool front=(p.z>0.);
	vec2 uv=p.xy/vec2(1.6,2.)+.5;
	if(front)uv.x=1.-uv.x;
	vec3 col=front?texture(TEXTURE,uv).rgb:texture(reverse_face,uv).rgb;
	float edge=min(.8-abs(p.x),1.-abs(p.y));
	float t=sweep-uv.x+.42*uv.y;
	float beam=peak(13.*t)+.26*peak(t*44.)+.54*peak(25.*(t-.15));
	float metal=smoothstep(.25,.86,col.r)*smoothstep(.0,.4,col.g);
	float shade=.74+.26*abs(cos(yaw));
	float detail=sin((p.x+p.y)*32.+yaw)*.24+sin(p.y*19.-pitch*20.)*.21;
	if(side){
		float rib=abs(cos(p.z*90.));
		col=gilt*(.39+detail+.28*rib)+vec3(.65)*pow(rib,9.);
		col+=vec3(1.,.98,.91)*peak((p.y-sin(yaw*4.))*6.);
	}else{
		col*=shade;
		col+=(gilt*vec3(1.,.95,.78)+vec3(.24,.15,.01))*beam*(.105+.63*metal);
		if(edge<.019){
			col=gilt*(.64+.54*cos(edge*320.)+detail)+vec3(.4)*beam;
		}
	}
	col+=vec3(1.,.82,.56)*(light*light)*(.39+1.52*metal);
	float mask=smoothstep(-.0012,.0012,leave-enter);
	COLOR=vec4(col,mask);
}
