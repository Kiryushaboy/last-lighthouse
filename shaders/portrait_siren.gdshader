shader_type canvas_item;
// Портрет героя «siren»: одна картинка, которую оживляет шейдер (дыхание, покачивание, ткань, пульс неона).
// Прозрачность уже в картинке (фон вычтен при подготовке). Макет: heroes-mockups/src в файлах проекта.
uniform float locked = 0.0;  // 1 — герой не куплен: тёмный силуэт
const float W = 6.2831853;
float ss(float a, float b, float x) { return smoothstep(a, b, x); }

void fragment() {
	vec2 u=UV;float ph=TIME/3.*W;float br=sin(ph);
	u.x-=.0032*sin(ph)*ss(.92,.2,u.y);
	u.y+=.0028*br*ss(.58,.32,u.y);
	float chest=ss(.29,.32,u.y)*ss(.40,.36,u.y)*ss(.12,.0,abs(u.x-.50));
	u.x=.5+(u.x-.5)/(1.+.012*br*chest);
	// ponytail: hanging part and top loop
	float pt=ss(.67,.73,u.x)*ss(.40,.44,u.y)*ss(.52,.47,u.y);
	u.x+=.008*sin(ph-u.y*26.)*pt;u.y+=.004*sin(ph-u.x*20.+1.)*pt;
	float pl=ss(.55,.62,u.x)*ss(.03,.06,u.y)*ss(.20,.13,u.y);
	u.x+=.004*sin(ph-u.y*30.)*pl;
	// glove fins
	float gf=ss(.37,.33,u.x)*ss(.33,.36,u.y)*ss(.43,.40,u.y)+ss(.68,.71,u.x)*ss(.36,.38,u.y)*ss(.42,.40,u.y)*ss(.78,.75,u.x);
	u.y+=.004*sin(ph*2.-u.x*40.)*gf;
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.03,.16,.18);vec3 e=max(c-bg,0.);
	float pul=.08*sin(ph)+.12*pow(max(0.,sin(ph-UV.y*5.+UV.x*2.)),8.);
	c+=e*pul*1.2;
	// water ring: ripples running outward
	vec2 r=(UV-vec2(.5,.925))/vec2(.44,.055);float rr=length(r);
	float ring=ss(1.2,.95,rr)*ss(.875,.90,UV.y);
	c+=e*ring*(.9*pow(.5+.5*sin(rr*9.-ph*2.),3.)-.15);
	float col=exp(-abs(UV.x-.5)*5.)*ss(.55,.92,UV.y)*ss(1.,.93,UV.y);
	c+=vec3(.15,.75,.65)*col*(.04+.02*sin(ph));
	float a = tx.a;
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, a);
}
