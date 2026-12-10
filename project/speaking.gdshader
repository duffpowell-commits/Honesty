shader_type canvas_item;
uniform vec2 eyes[3];
uniform vec2 mouth;
uniform vec2 tuft;
uniform float clock = 0.0;
uniform int actor = 0;
uniform bool still = false;

float patch(vec2 uv, vec2 center, vec2 radius){
	return 1.0-smoothstep(0.25,1.0,length((uv-center)/radius));
}
void fragment(){
	vec2 uv=UV;
	float t=clock;
	float beat=still ? 1.0 : smoothstep(0.05,0.40,t)*(1.0-smoothstep(1.1,1.8,t));
	float breath=still ? 0.0 : sin(t*1.75);
	uv.y+=0.005*breath*patch(UV,vec2(0.5,0.69),vec2(0.34,0.19));
	if(actor==1){
		uv.y+=0.014*beat*patch(UV,mouth,vec2(0.052,0.035));
	}
	if(actor==2 && !still && t<0.7){
		float tap = sin(t*PI*6.0)*sin(PI*t/0.7);
		uv.y += 0.020*tap*patch(UV,vec2(0.57,0.69),vec2(0.11,0.09));
	}
	if(actor==1){
		uv.y += 0.012*beat*patch(UV,vec2(0.81,0.55),vec2(0.13,0.20));
	}
	if(actor==3){
		float typing=still ? 0.0 : sin(t*24.0)*beat;
		uv.y+=0.022*beat*patch(UV,tuft,vec2(0.12,0.11));
		uv.y+=0.013*typing*patch(UV,vec2(0.48,0.85),vec2(0.22,0.09));
	}
	vec4 art=texture(TEXTURE,uv);
	float blink=still ? 0.0 : max(0.0,1.0-abs(mod(t+3.35,4.0)-3.85)/0.13);
	for(int i=0;i<3;i++){
		vec2 e=eyes[i];
		float close=blink;
		if(actor==0 && i==0 && !still){
			close=max(close,0.85*max(0.0,1.0-abs(t-0.96)/0.16));
		}
		float mask=patch(UV,e,vec2(0.036,0.024));
		art.rgb=mix(art.rgb,texture(TEXTURE,vec2(uv.x,e.y-0.027)).rgb,mask*close);
	}
	COLOR=art;
}
