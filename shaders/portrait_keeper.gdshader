shader_type canvas_item;
// Портрет героя «keeper»: одна картинка, которую оживляет шейдер. Прозрачность уже в картинке
// (tools/hero_art/portrait_prep.py). Макет: heroes-mockups/src/keeper-anim в файлах проекта.
uniform float locked = 0.0;  // 1 — герой не куплен: тёмный силуэт
const float W = 6.2831853;
float ss(float a, float b, float x) { return smoothstep(a, b, x); }

void fragment() {
	vec2 uv = UV; float t = TIME;
	vec2 u=uv;float ph=t/3.*W;float br=sin(ph);
	// sway, feet planted; breathing in chest and shoulders
	u.x-=.0028*sin(ph)*ss(.88,.2,u.y);
	u.y+=.0034*br*ss(.60,.30,u.y);
	float chest=ss(.26,.32,u.y)*ss(.50,.40,u.y)*ss(.16,.0,abs(u.x-.5));
	u.x=.5+(u.x-.5)/(1.+.014*br*chest);
	u.x-=.0020*sin(ph+1.2)*ss(.24,.14,u.y);
	// lantern swings on its handle
	float ln=ss(.74,.77,u.x)*ss(.91,.88,u.x)*ss(.345,.37,u.y)*ss(.56,.54,u.y);
	u.x+=.11*sin(ph)*(u.y-.35)*ln;
	// coat hems flutter
	float hem=(ss(.36,.24,u.x)+ss(.66,.78,u.x))*ss(.58,.68,u.y)*ss(.80,.76,u.y);
	u.x+=.0050*sin(ph*2.-u.y*40.)*hem;
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.02,.09,.10);vec3 e=max(c-bg,0.);
	float pul=.08*sin(ph)+.12*pow(max(0.,sin(ph-uv.y*5.+uv.x*2.)),8.);
	c+=e*pul*1.2;
	// lantern flame flicker and warm light
	float fl=.55+.25*sin(ph*3.)+.20*sin(ph*7.+1.3);
	vec2 lp=uv-vec2(.825+.008*sin(ph),.465);lp.y*=1.49;float ld=length(lp);
	c+=vec3(1.,.62,.18)*exp(-ld*ld/.012)*.22*fl;
	c+=e*exp(-ld*ld/.004)*.6*(fl-.5);
	// eyes
	vec2 ey=uv-vec2(.53,.165);ey.y*=1.49;c+=e*exp(-dot(ey,ey)/.0012)*.5*(.5+.5*sin(ph*2.));
	// ring: travelling lighthouse beam
	vec2 r=(uv-vec2(.52,.915))/vec2(.36,.062);float rr=length(r);
	float ring=ss(1.3,1.,rr)*ss(.83,.86,uv.y);
	c+=e*ring*(1.3*pow(.5+.5*sin(atan(r.y,r.x)-ph),5.)-.1);
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, tx.a);
}
