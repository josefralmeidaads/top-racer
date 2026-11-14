shader_type canvas_item;
// Clima na cena de pit (vista de cima): a mesma troca de paleta da pista
// (palette_swap.gdshader), com a luz que existe no box. Dentro do círculo de um poste do box
// usa as cores da luz de poste; no facho do farol (para a frente do carro, horizontal), as
// cores iluminadas; no clarão do raio, as do clarão. Bordas em xadrez, sem degradê; só
// cores da paleta.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
// Tabela de consulta: cor de 5 bits por canal -> índice da paleta + 1 (0 = fora da
// paleta). x = r + 32 * b, y = g. 1024×32.
uniform sampler2D lookup : filter_nearest;
// Cores de destino por índice: linha 0 = clima, 1 = faróis, 2 = clarão, 3 = luz de poste.
uniform sampler2D maps : filter_nearest;
uniform bool flash = false;
// Círculos de luz dos postes do box (centro x, y e raios x, y, em px da tela).
const int MAX_POOLS = 4;
uniform bool lamp_pools = false;
uniform int pool_count = 0;
uniform vec4 pools[MAX_POOLS];
// Facho do farol: nasce na frente do carro (`beam_origin`), vai para a direita até
// `beam_length`, abrindo da meia altura `beam_half.x` até `beam_half.y`.
uniform bool headlights = false;
uniform vec2 beam_origin = vec2(180.0, 48.0);
uniform float beam_length = 60.0;
uniform vec2 beam_half = vec2(6.0, 18.0);
// Asfalto molhado: pixels de asfalto (índices originais) cintilam com a cor de reflexo.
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

bool odd(vec2 px) {
	return mod(px.x + px.y, 2.0) < 1.0;
}

bool in_beam(vec2 px) {
	vec2 p = px + 0.5;
	float dx = p.x - beam_origin.x;
	if (dx < 0.0 || dx > beam_length) {
		return false;
	}
	float half_h = mix(beam_half.x, beam_half.y, dx / max(beam_length, 1.0));
	float d = abs(p.y - beam_origin.y);
	bool tip = dx > beam_length - 4.0;
	return (d < half_h - 2.0 && !tip) || (d < half_h && odd(px));
}

bool in_pool(vec2 px) {
	for (int k = 0; k < pool_count; k++) {
		vec4 p = pools[k];
		vec2 d = (px + 0.5 - p.xy) / max(p.zw, vec2(1.0));
		float r = dot(d, d);
		if (r < 0.8 || (r < 1.0 && odd(px))) {
			return true;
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
	} else if (headlights && in_beam(px)) {
		COLOR = vec4(mapped(i, 1), 1.0);
	} else if (lamp_pools && in_pool(px)) {
		COLOR = vec4(mapped(i, 3), 1.0);
	} else if (wet_glints && (i == asphalt_indices.x || i == asphalt_indices.y || i == asphalt_indices.z)
			&& hash(vec2(floor(px.x / 2.0), px.y) + floor(TIME * 9.0)) < 0.012) {
		COLOR = vec4(glint_color, 1.0);
	} else {
		COLOR = vec4(mapped(i, 0), 1.0);
	}
}
