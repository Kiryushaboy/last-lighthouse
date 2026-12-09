shader_type canvas_item;
// Портрет героя «twins»: одна картинка, которую оживляет шейдер (дыхание, покачивание, ткань, пульс неона).
// Прозрачность уже в картинке (фон вычтен при подготовке). Макет: heroes-mockups/src в файлах проекта.
uniform float locked = 0.0;  // 1 — герой не куплен: тёмный силуэт
const float W = 6.2831853;
float ss(float a, float b, float x) { return smoothstep(a, b, x); }

void fragment() {
	vec2 u=UV;float ph=TIME/3.*W;float br=sin(ph);
	float dir=u.x<.5?1.:-1.;float wc=ss(.03,.12,abs(u.x-.5));
	// mirrored hip sway, feet planted
	float hb=exp(-pow((u.y-.50)/.17,2.));float sb=exp(-pow((u.y-.27)/.12,2.));
	u.x-=dir*sin(ph)*(.0085*hb-.0035*sb)*wc;
	u.y+=.0028*br*ss(.58,.34,u.y);
	// heads tilt toward each other
	u.x+=dir*.003*sin(ph+.8)*ss(.26,.18,u.y)*wc;
	// ponytails
	float pt=(ss(.23,.16,u.x)+ss(.77,.84,u.x))*ss(.40,.44,u.y)*ss(.55,.50,u.y);
	u.x+=.007*sin(ph-u.y*30.)*pt;u.y+=.004*sin(ph-u.x*24.+1.)*pt;
	// pistols bob
	float gn=(ss(.20,.15,u.x)+ss(.80,.85,u.x))*ss(.30,.24,u.y);
	u.y+=.0035*sin(ph+1.6)*gn;
	vec4 tx=texture(TEXTURE,u);vec3 c=tx.rgb;
	vec3 bg=vec3(.03,.13,.15);vec3 e=max(c-bg,0.);
	float pul=.08*sin(ph)+.12*pow(max(0.,sin(ph-UV.y*5.+UV.x*2.)),8.);
	c+=e*pul*1.2;
	vec2 r=(UV-vec2(.507,.912))/vec2(.43,.052);float rr=length(r);
	float ring=ss(1.25,1.,rr)*ss(.85,.87,UV.y)*ss(.6,.85,rr);
	c+=e*ring*(1.1*pow(.5+.5*sin(atan(r.y,r.x)*1.-ph),4.)-.1);
	float ml=ss(.012,.0,abs(UV.x-.506));
	c+=e*ml*1.2*pow(.5+.5*sin(ph-UV.y*7.),6.);
	float a = tx.a;
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, a);
}
