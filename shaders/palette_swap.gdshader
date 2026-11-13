shader_type canvas_item;
// Troca de paleta da tela inteira (clima), como nos cartuchos de 16 bits: cada pixel com
// uma cor da paleta vira a cor do clima. Dentro do facho dos faróis usa as cores
// iluminadas; durante o clarão de um raio, as do clarão. Amostragem nearest e destinos
// da paleta: a imagem continua só com cores da paleta.

const int MAX_COLORS = 96;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform int count = 0;
uniform vec3 from_colors[MAX_COLORS];
uniform vec3 to_colors[MAX_COLORS];
uniform vec3 lit_colors[MAX_COLORS];
uniform vec3 flash_colors[MAX_COLORS];
uniform bool flash = false;
uniform bool headlights = false;
// Facho dos faróis (px): x = centro, y = linha de cima, z = meia largura no pé da tela,
// w = meia largura na linha de cima.
uniform vec4 cone = vec4(128.0, 60.0, 110.0, 14.0);
uniform float view_height = 112.0;

int index_of(vec3 c) {
	for (int i = 0; i < count; i++) {
		vec3 d = abs(c - from_colors[i]);
		if (d.r < 0.003 && d.g < 0.003 && d.b < 0.003) {
			return i;
		}
	}
	return -1;
}

bool in_cone(vec2 px) {
	if (px.y < cone.y) {
		return false;
	}
	float t = (px.y - cone.y) / max(view_height - cone.y, 1.0);
	float half_w = mix(cone.w, cone.z, t);
	float d = abs(px.x + 0.5 - cone.x);
	if (d < half_w - 2.0) {
		return true;
	}
	// borda de 2 px em xadrez: o facho termina "pontilhado", sem degradê
	return d < half_w && mod(px.x + px.y, 2.0) < 1.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	int i = index_of(c);
	if (i < 0) {
		COLOR = vec4(c, 1.0);
	} else if (flash) {
		COLOR = vec4(flash_colors[i], 1.0);
	} else if (headlights && in_cone(px)) {
		COLOR = vec4(lit_colors[i], 1.0);
	} else {
		COLOR = vec4(to_colors[i], 1.0);
	}
}
