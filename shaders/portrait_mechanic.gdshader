shader_type canvas_item;
// Портрет героя «mechanic»: одна картинка, которую оживляет шейдер. Прозрачность уже в картинке
// (tools/hero_art/portrait_prep.py). Макет: heroes-mockups/src/mechanic-anim в файлах проекта.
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
	// lightning in the raised hand: jitters in steps
	float st=floor(t*14.);float hs=fract(sin(st*12.9898)*43758.5453);float hs2=fract(sin(st*78.233)*12345.678);
	float lg=ss(.70,.74,u.x)*ss(.235,.20,u.y);
	u.x+=(.010*sin(u.y*70.+hs*6.28)+.006*sin(u.y*31.+hs2*6.28))*lg*ss(.235,.12,u.y);
	u.y+=.004*sin(u.x*50.+hs2*6.28)*lg;
	// bandana tail and belt knot ends
	float bd=ss(.57,.60,u.x)*ss(.66,.63,u.x)*ss(.195,.21,u.y)*ss(.245,.235,u.y);
	u.y+=.004*sin(ph*2.+u.x*40.)*bd;
	float kn=ss(.40,.44,u.x)*ss(.56,.52,u.x)*ss(.50,.54,u.y)*ss(.60,.58,u.y);
	u.x+=.004*sin(ph+u.y*30.)*kn;
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.02,.09,.10);vec3 e=max(c-bg,0.);
	float pul=.08*sin(ph)+.12*pow(max(0.,sin(ph-uv.y*5.+uv.x*2.)),8.);
	c+=e*pul*1.2;
	// lightning flicker and glow on the glove
	float lz=ss(.68,.74,uv.x)*ss(.27,.20,uv.y);
	c+=e*lz*(.9*hs-.25);
	vec2 lp=uv-vec2(.80,.235);lp.y*=1.49;c+=vec3(.35,.75,1.)*exp(-dot(lp,lp)/.02)*.16*(.4+hs);
	// goggles glint, coil and battery pulse
	vec2 gg=uv-vec2(.50,.125);gg.y*=1.49;c+=e*exp(-dot(gg,gg)/.004)*.5*(.5+.5*sin(ph*2.));
	vec2 bt=uv-vec2(.605,.505);bt.y*=1.49;c+=e*exp(-dot(bt,bt)/.003)*.7*(.5+.5*sin(ph*3.));
	// ring: travelling lighthouse beam
	vec2 r=(uv-vec2(.50,.905))/vec2(.36,.062);float rr=length(r);
	float ring=ss(1.3,1.,rr)*ss(.83,.86,uv.y);
	c+=e*ring*(1.3*pow(.5+.5*sin(atan(r.y,r.x)-ph),5.)-.1);
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, tx.a);
}
