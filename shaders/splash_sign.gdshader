shader_type canvas_item;
// Вывеска заставки: три строки названия зажигаются порознь.
uniform vec3 lines = vec3(1.0);  // яркость строк: верхняя, главная, подпись
uniform vec2 splits = vec2(0.33, 0.75);  // где по высоте кончаются первая и вторая строки

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float k = UV.y < splits.x ? lines.x : (UV.y < splits.y ? lines.y : lines.z);
	c.rgb *= max(k, 1.0);
	c.a *= min(k, 1.0);
	COLOR = c;
}
