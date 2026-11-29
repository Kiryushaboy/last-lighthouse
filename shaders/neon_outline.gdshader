shader_type canvas_item;
// Неоновый контур: яркая кромка вокруг спрайта и мягкое свечение наружу.
// Прямоугольник рисования чуть расширяется (pad), чтобы свечению было где поместиться.
//
// TEXTURE читаем прямо в fragment(), без своей функции: если передать TEXTURE в функцию,
// Godot теряет настройки выборки холста, и на телефонах вокруг спрайта виден квадрат.
// По той же причине выборка идёт без if: координаты прижимаются к краю, а всё, что за
// краем текстуры, гасится маской. Производные считаются один раз заранее.
uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float width = 3.0;  // толщина кромки в пикселях текстуры
uniform float pad = 0.4;

float inside(vec2 uv) {
	vec2 s = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return s.x * s.y;
}

void vertex() {
	VERTEX *= 1.0 + pad;
	UV = (UV - 0.5) * (1.0 + pad) + 0.5;
}

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 c = textureGrad(TEXTURE, clamp(UV, 0.0, 1.0), dx, dy) * inside(UV) * COLOR;
	vec2 px = TEXTURE_PIXEL_SIZE * width;
	float rim = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = 6.2831853 * float(i) / 12.0;
		vec2 d = vec2(cos(ang), sin(ang));
		vec2 a = UV + d * px;
		vec2 b = UV + d * px * 3.0;
		rim = max(rim, textureGrad(TEXTURE, clamp(a, 0.0, 1.0), dx, dy).a * inside(a));
		halo += textureGrad(TEXTURE, clamp(b, 0.0, 1.0), dx, dy).a * inside(b);
	}
	halo /= 12.0;
	vec4 outer = vec4(glow_color.rgb, max(rim, halo) * glow_color.a);
	vec3 lit = mix(outer.rgb, c.rgb, c.a);
	COLOR = vec4(lit, max(outer.a, c.a));
}
