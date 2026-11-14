shader_type canvas_item;
// Troca de paleta da tela inteira (clima), como nos cartuchos de 16 bits: cada pixel com
// uma cor da paleta vira a cor do clima. Dentro do facho dos faróis usa as cores
// iluminadas; durante o clarão de um raio, as do clarão. Amostragem nearest e destinos
// da paleta: a imagem continua só com cores da paleta.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
// Tabela de consulta: cor de 5 bits por canal -> índice da paleta + 1 (0 = fora da
// paleta). x = r + 32 * b, y = g. 1024×32.
uniform sampler2D lookup : filter_nearest;
// Cores de destino por índice: linha 0 = clima, 1 = faróis, 2 = clarão, 3 = luz de poste.
uniform sampler2D maps : filter_nearest;
uniform bool flash = false;
uniform bool headlights = false;
// Facho dos faróis (px): x = centro embaixo (na frente do carro), y = linha de cima (o
// alcance), z = meia largura embaixo, w = meia largura em cima. O facho vai de
// `cone_bottom` (a frente do carro) até `cone.y`; em cima o centro fica em `cone_top_x`
// (vira com o volante).
uniform vec4 cone = vec4(128.0, 60.0, 110.0, 14.0);
uniform float cone_bottom = 112.0;
uniform float cone_top_x = 128.0;
uniform float view_height = 112.0;
// Luz dos postes visíveis: para cada um, a luminária (x, y) e o círculo no chão
// (x, y do centro; raios x, y). O facho desce da luminária, alargando, até o círculo.
// Bordas pontilhadas, sem degradê.
const int MAX_POOLS = 16;
uniform bool lamp_pools = false;
uniform int pool_count = 0;
uniform vec4 lamp_heads[MAX_POOLS];
uniform vec4 pools[MAX_POOLS];
// Asfalto molhado: pixels de asfalto (índices da paleta original) cintilam com a cor de
// reflexo, sorteados por posição e tempo.
uniform bool wet_glints = false;
uniform ivec3 asphalt_indices = ivec3(-1, -1, -1);
uniform vec3 glint_color = vec3(1.0);

int index_of(vec3 c) {
	ivec3 c5 = ivec3(round(c * 31.0));
	float v = texelFetch(lookup, ivec2(c5.r + 32 * c5.b, c5.g), 0).r;
	return int(round(v * 255.0)) - 1;
}

vec3 mapped(int i, int row) {
	return texelFetch(maps, ivec2(i, row), 0).rgb;
}

bool in_cone(vec2 px) {
	if (px.y < cone.y || px.y > cone_bottom) {
		return false;
	}
	float t = (px.y - cone.y) / max(cone_bottom - cone.y, 1.0);
	float half_w = mix(cone.w, cone.z, t);
	float d = abs(px.x + 0.5 - mix(cone_top_x, cone.x, t));
	if (d < half_w - 2.0) {
		return true;
	}
	// borda de 2 px em xadrez: o facho termina "pontilhado", sem degradê
	return d < half_w && mod(px.x + px.y, 2.0) < 1.0;
}

bool in_lamp(vec2 px) {
	bool odd = mod(px.x + px.y, 2.0) < 1.0;
	for (int k = 0; k < pool_count; k++) {
		vec4 p = pools[k];
		vec2 d = (px + 0.5 - p.xy) / max(p.zw, vec2(1.0));
		float r = dot(d, d);
		if (r < 0.8 || (r < 1.0 && odd)) {
			return true;
		}
		vec2 h = lamp_heads[k].xy;
		if (px.y > h.y && px.y < p.y) {
			float t = (px.y - h.y) / max(p.y - h.y, 1.0);
			float half_w = mix(1.0, p.z * 0.7, t);
			float dx = abs(px.x + 0.5 - h.x);
			if (dx < half_w - 1.0 || (dx < half_w && odd)) {
				return true;
			}
		}
	}
	return false;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	int i = index_of(c);
	if (i < 0) {
		COLOR = vec4(c, 1.0);
	} else if (flash) {
		COLOR = vec4(mapped(i, 2), 1.0);
	} else if (headlights && in_cone(px)) {
		COLOR = vec4(mapped(i, 1), 1.0);
	} else if (lamp_pools && in_lamp(px)) {
		COLOR = vec4(mapped(i, 3), 1.0);
	} else if (wet_glints && (i == asphalt_indices.x || i == asphalt_indices.y || i == asphalt_indices.z)
			&& hash(vec2(floor(px.x / 2.0), px.y) + floor(TIME * 9.0)) < 0.012) {
		COLOR = vec4(glint_color, 1.0);
	} else {
		COLOR = vec4(mapped(i, 0), 1.0);
	}
}
