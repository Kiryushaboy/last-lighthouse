shader_type canvas_item;
// Ночное море: глубина, мелководье у берега, каустика, блики, две линии прибоя и туман к краям арены.
// Всё считается формулами, без текстур. Форма берега coast() совпадает с Arena.coast().

uniform vec2 arena_half = vec2(900.0, 900.0);
uniform float island_radius = 440.0;
uniform vec4 deep : source_color = vec4(0.0, 0.02, 0.06, 1.0);
uniform vec4 shallow : source_color = vec4(0.02, 0.09, 0.17, 1.0);
uniform vec4 foam : source_color = vec4(0.3, 0.9, 1.0, 1.0);
varying vec2 world;
void vertex(){ world = VERTEX; }
float coast(float a){ return island_radius + 58.0*sin(2.0*a+0.5) + 42.0*sin(3.0*a+2.3) + 20.0*sin(5.0*a+4.0) + 8.0*sin(9.0*a+1.0) + 4.0*sin(15.0*a); }
float ripple(vec2 p, float t){
	float v = sin(p.x*0.018 + t*0.9 + sin(p.y*0.011 + t*0.4)*2.0);
	v += sin(p.y*0.021 - t*0.7 + sin(p.x*0.013 - t*0.5)*2.0);
	v += 0.5*sin((p.x+p.y)*0.035 + t*1.3);
	return v/2.5;
}
float caust(vec2 p, float t){
	vec2 q = p*0.022;
	float c = 0.0;
	for(int i=0;i<3;i++){
		q += vec2(sin(q.y*1.7+t*0.6+float(i)), cos(q.x*1.9-t*0.5+float(i)*2.0))*0.6;
		c += abs(sin(q.x)*cos(q.y));
	}
	return pow(1.0 - c/3.0, 4.0);
}
void fragment(){
	float t = TIME;
	float a = atan(world.y, world.x);
	float d = length(world) - coast(a);
	float near = smoothstep(420.0, 0.0, d);
	vec3 col = mix(deep.rgb, shallow.rgb, near*0.85+0.15);
	// мелководье: две ступени глубины у берега
	float shelf1 = smoothstep(95.0 + 10.0*sin(a*5.0+t*0.3), 80.0 + 10.0*sin(a*5.0+t*0.3), d);
	float shelf2 = smoothstep(48.0 + 6.0*sin(a*9.0), 38.0 + 6.0*sin(a*9.0), d);
	col = mix(col, mix(shallow.rgb, foam.rgb, 0.22), shelf1*0.4);
	col = mix(col, mix(shallow.rgb, foam.rgb, 0.42), shelf2*0.45);
	// каустика на мелководье и редкие блики дальше
	float cs = caust(world, t);
	col += foam.rgb * cs * (0.04 + 0.22*shelf1);
	float r = ripple(world, t);
	col += foam.rgb * smoothstep(0.6, 0.95, r) * (0.05 + 0.1*near);
	col *= 0.9 + 0.1*r;
	// тёплый отсвет маяка на воде у берега
	col += vec3(1.0, 0.7, 0.35) * smoothstep(260.0, 0.0, d) * 0.07;
	// прибой: две тонкие дышащие линии пены
	float w1 = 14.0 + sin(t*1.4 + a*6.0)*6.0;
	float w2 = 34.0 + sin(t*1.1 + a*4.0 + 2.0)*8.0;
	col = mix(col, foam.rgb, smoothstep(5.0, 0.0, abs(d-w1))*0.7);
	col = mix(col, foam.rgb, smoothstep(3.0, 0.0, abs(d-w2))*0.25);
	col = mix(col, foam.rgb, smoothstep(10.0, -2.0, d)*0.5);
	vec2 e = abs(world)/arena_half;
	col = mix(col, deep.rgb*0.5, smoothstep(0.7,1.0,max(e.x,e.y))*0.8);
	COLOR = vec4(col,1.0);
}
