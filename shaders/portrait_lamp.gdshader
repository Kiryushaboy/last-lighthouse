shader_type canvas_item;
// Портрет героя «lamp»: одна картинка, которую оживляет шейдер. Прозрачность уже в картинке
// (tools/hero_art/portrait_prep.py). Макет: heroes-mockups/src/lamplighter-anim в файлах проекта.
uniform float locked = 0.0;  // 1 — герой не куплен: тёмный силуэт
const float W = 6.2831853;
float ss(float a, float b, float x) { return smoothstep(a, b, x); }

void fragment() {
	vec2 uv = UV; float t = TIME;
	vec2 u=uv;float ph=t/3.*W;float br=sin(ph);
	// only soft local motion, the picture itself stays still
	float chest=ss(.30,.36,u.y)*ss(.50,.42,u.y)*ss(.12,.0,abs(u.x-.47));
	u.x=.47+(u.x-.47)/(1.+.012*br*chest);u.y+=.0016*br*chest;
	// braid: smooth pendulum, grows toward the tip
	float bd=ss(.57,.66,u.x)*ss(.34,.40,u.y)*ss(.60,.54,u.y);
	float bk=ss(.58,.84,u.x);
	u.y+=.010*sin(ph-bk*1.6)*bk*bd;
	// coat tails: slow wave running down the cloth
	float tl=(ss(.42,.24,u.x)+ss(.62,.78,u.x))*ss(.50,.60,u.y)*ss(.80,.72,u.y);
	u.x+=.0045*sin(ph-u.y*22.)*tl*ss(.50,.74,u.y);
	// flames lean and stretch smoothly (ring, hat, pole tip)
	float rf=ss(.855,.875,u.y)*ss(.945,.925,u.y);
	u.x+=.0030*sin(ph*2.+u.x*38.)*rf*ss(.93,.87,u.y);
	float hf=ss(.49,.52,u.x)*ss(.58,.55,u.x)*ss(.135,.15,u.y)*ss(.195,.18,u.y);
	u.x+=.0040*sin(ph*2.)*hf*ss(.19,.14,u.y);
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.02,.09,.10);vec3 e=max(c-bg,0.);
	float pul=.08*sin(ph)+.12*pow(max(0.,sin(ph-uv.y*5.+uv.x*2.)),8.);
	c+=e*pul*1.2;
	float fl=.6+.22*sin(ph*2.)+.12*sin(ph*5.+1.3);
	vec2 lp=uv-vec2(.69,.105);lp.y*=1.49;float ld=length(lp);
	c+=vec3(1.,.6,.15)*exp(-ld*ld/.022)*.22*fl;c+=e*exp(-ld*ld/.006)*.45*(fl-.5);
	c+=e*ss(.84,.87,uv.y)*ss(.97,.94,uv.y)*.35*(.5+.5*sin(ph*2.+uv.x*14.)-.4);
	// ring: travelling lighthouse beam
	vec2 r=(uv-vec2(.52,.925))/vec2(.30,.05);float rr=length(r);
	float ring=ss(1.3,1.,rr)*ss(.83,.86,uv.y);
	c+=e*ring*(1.3*pow(.5+.5*sin(atan(r.y,r.x)-ph),5.)-.1);
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, tx.a);
}
