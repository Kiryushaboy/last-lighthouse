shader_type canvas_item;
// Вывеска заставки: три строки зажигаются порознь, картинка может проявляться снизу вверх
// или там, где уже прошёл луч маяка.
uniform vec3 lines = vec3(1.0);  // яркость строк: верхняя, главная, подпись
uniform vec2 splits = vec2(0.33, 0.75);  // где по высоте кончаются первая и вторая строки
uniform float rise = 1.0;  // 0..1: картинка проявлена снизу до этой доли высоты
uniform bool by_beam = false;
uniform vec2 lamp = vec2(0.0);  // лампа маяка в координатах экрана
uniform float beam = 0.0;  // угол луча
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float k = UV.y < splits.x ? lines.x : (UV.y < splits.y ? lines.y : lines.z);
	float edge = 0.0;
	if (rise < 1.0) {
		float d = UV.y - (1.0 - rise * 1.1);
		k *= smoothstep(0.0, 0.03, d);
		edge = exp(-abs(d) * 40.0) * step(0.001, rise);
	}
	if (by_beam) {
		vec2 v = at - lamp;
		float d = beam - atan(v.y, v.x);
		k *= smoothstep(0.0, 0.08, d);
		edge = exp(-max(d, 0.0) * 5.0) * step(0.0, d);
	}
	c.rgb += c.rgb * edge * 1.6 + vec3(1.0, 0.95, 0.8) * edge * c.a * 0.5;
	c.a *= k;
	COLOR = c;
}
