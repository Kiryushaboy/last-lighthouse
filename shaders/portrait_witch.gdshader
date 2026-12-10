shader_type canvas_item;
// Портрет героя «witch»: одна картинка, которую оживляет шейдер (дыхание, покачивание, ткань, пульс неона).
// Прозрачность уже в картинке (фон вычтен при подготовке). Макет: heroes-mockups/src в файлах проекта.
uniform float locked = 0.0;  // 1 — герой не куплен: тёмный силуэт
const float W = 6.2831853;
float ss(float a, float b, float x) { return smoothstep(a, b, x); }

void fragment() {
	vec2 u=UV;float ph=TIME/3.*W;
	float br=sin(ph);                    // breathing, 3 s
	float up=ss(.56,.30,u.y);
	// body sway anchored at feet
	u.x-= .0030*sin(ph)*ss(.90,.15,u.y);
	// breathing lift + chest
	u.y+= .0032*br*up;
	float chest=ss(.24,.30,u.y)*ss(.42,.34,u.y)*ss(.22,.0,abs(u.x-.5));
	u.x=.5+(u.x-.5)/(1.+.012*br*chest);
	// head tilt bob
	float head=ss(.26,.18,u.y);
	u.x-= .0022*sin(ph+1.2)*head;
	// cape flutter
	float cl=ss(.37,.25,u.x)*ss(.30,.36,u.y)*ss(.56,.46,u.y);
	float cr=ss(.64,.71,u.x)*ss(.37,.42,u.y)*ss(.52,.46,u.y);
	float fl=sin(ph*2.-u.y*38.);
	u.x+= .0060*fl*(cl*ss(.0,.5,(.37-u.x)*6.)+cr);
	u.y+= .0030*sin(ph*2.-u.x*30.)*(cl+cr);
	// hat tip
	float ht=ss(.40,.30,u.x)*ss(.13,.07,u.y)*ss(.02,.06,u.y);
	u.y+= .0030*sin(ph+.6)*ht; u.x+=.0020*sin(ph)*ht;
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.012,.09,.125);
	vec3 e=max(c-bg,0.);float l=max(e.r,max(e.g,e.b));
	// neon pulse + travelling shimmer
	float pul=.10*sin(ph)+.10*pow(max(0.,sin(ph-u.y*5.+u.x*2.)),8.);
	c+=e*pul*1.3;
	// ring: rotating light
	vec2 r=(UV-vec2(.5,.912))/vec2(.40,.075);float rr=length(r);
	float ring=ss(1.15,.9,rr)*ss(.80,.86,UV.y+ .0);
	float ang=atan(r.y,r.x);
	float sw=pow(.5+.5*sin(ang*2.-ph),3.);
	c+=e*ring*(sw*.9-.15);
	// soft magic light rising from ring
	float col=exp(-abs(UV.x-.5)*5.)*ss(.55,.92,UV.y)*ss(1.,.93,UV.y);
	c+=vec3(.42,.22,.75)*col*(.07+.035*sin(ph));
	float a = tx.a;
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, a);
}
