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
// Janela com as cores de fora (pistas/08): dentro do túnel a tela usa a luz do túnel, mas pela
// saída o lado de fora fica com a luz do clima da pista. Retângulo (x0, y0, x1, y1) em px,
// cantos de cima chanfrados em `window_chamfer` px (a forma do vão); vazio = sem janela.
uniform vec4 window_rect = vec4(0.0);
uniform float window_chamfer = 0.0;
uniform sampler2D window_maps : filter_nearest;
// os postes lá fora acendem (halo, facho e luz no chão) só se o clima de fora os acende
uniform bool window_lamps = false;
uniform bool headlights = false;
// Facho dos faróis (px), como a luz do poste invertida: nasce na frente do carro
// (`beam_origin`, meia largura `beam_half.x`), abre até o alcance (`beam_far`, meia
// largura `beam_half.y`) e termina numa ponta arredondada (elipse de altura `beam_cap`).
// A ponta vira com o carro; bordas pontilhadas, sem degradê.
uniform vec2 beam_origin = vec2(128.0, 112.0);
uniform vec2 beam_far = vec2(128.0, 50.0);
uniform vec2 beam_half = vec2(40.0, 56.0);
uniform float beam_cap = 9.0;
uniform float view_height = 112.0;
// Faróis do pelotão (ticket 08): o mesmo facho de cada carro à frente, menor com a
// distância. Por carro: (origem x, y, alcance x, y) e (meia largura perto, longe, ponta).
const int MAX_CAR_BEAMS = 8;
uniform int car_beam_count = 0;
uniform vec4 car_beam_ends[MAX_CAR_BEAMS];
uniform vec4 car_beam_sizes[MAX_CAR_BEAMS];
// Luz dos postes visíveis: para cada um, a luminária (x, y) e o círculo no chão
// (x, y do centro; raios x, y). O facho desce da luminária, alargando, até o círculo.
// Bordas pontilhadas, sem degradê. lamp_heads[k].w = meia largura do facho na lente (as
// luminárias do teto do túnel; -1 = luminária sem facho); 0 = o poste (o facho nasce com 1 px,
// como sempre foi). As luminárias (w != 0) são desenhadas antes do farol: a luz delas aparece por
// cima dele; os postes continuam depois.
const int MAX_POOLS = 32;
uniform bool lamp_pools = false;
uniform int pool_count = 0;
uniform vec4 lamp_heads[MAX_POOLS];
uniform vec4 pools[MAX_POOLS];
// caixa na tela (x0, y0, x1, y1) da luminária do túnel com a lente desenhada (skill pixel-art-studio,
// 2026-11-17); zero = poste ou luminária ao longe. O halo contorna a caixa (anel claro cheio e
// borda pontilhada na cor da lâmpada, como o desenho) sem cobrir a lente, e o feixe nasce embaixo.
uniform vec4 lamp_lens[MAX_POOLS];
// halo da lâmpada acesa (raio em lamp_heads[k].z): miolo na cor da lâmpada, borda pontilhada
uniform vec3 lamp_glow_color = vec3(1.0, 0.9, 0.45);
uniform vec3 lamp_glow_rim = vec3(1.0, 1.0, 0.8);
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

bool in_window(vec2 px) {
	vec2 p = px + 0.5;
	if (p.x < window_rect.x || p.x >= window_rect.z || p.y < window_rect.y || p.y >= window_rect.w) {
		return false;
	}
	float c = window_chamfer;
	return (p.x - window_rect.x) + (p.y - window_rect.y) >= c && (window_rect.z - p.x) + (p.y - window_rect.y) >= c;
}

vec3 mapped(int i, int row, bool outside) {
	return outside ? texelFetch(window_maps, ivec2(i, row), 0).rgb : texelFetch(maps, ivec2(i, row), 0).rgb;
}

bool in_beam(vec2 px, vec2 origin, vec2 far, vec2 half, float cap) {
	vec2 p = px + 0.5;
	bool odd = mod(px.x + px.y, 2.0) < 1.0;
	// ponta arredondada no alcance
	vec2 e = (p - far) / max(vec2(half.y, cap), vec2(1.0));
	float r = dot(e, e);
	if (r < 0.82 || (r < 1.0 && odd)) {
		return true;
	}
	if (p.y < far.y || p.y > origin.y) {
		return false;
	}
	// corpo do facho: do carro (estreito) até o alcance (largo)
	float t = (origin.y - p.y) / max(origin.y - far.y, 1.0);
	float half_w = mix(half.x, half.y, t);
	float d = abs(p.x - mix(origin.x, far.x, t));
	// borda em xadrez (2 px perto; 1 px nos fachos pequenos): termina "pontilhado"
	float edge = min(2.0, max(half.x, 1.0));
	return d < half_w - edge || (d < half_w && odd);
}

bool in_cone(vec2 px) {
	if (in_beam(px, beam_origin, beam_far, beam_half, beam_cap)) {
		return true;
	}
	for (int k = 0; k < car_beam_count; k++) {
		vec4 a = car_beam_ends[k];
		vec4 b = car_beam_sizes[k];
		if (in_beam(px, a.xy, a.zw, b.xy, b.z)) {
			return true;
		}
	}
	return false;
}

// Resultado de lamp_glow: fora; miolo (cor da lâmpada); borda (pontilhada, sem misturar cores);
// dentro da caixa de uma luminária do túnel (a lente aparece, nenhum halo por cima).
const int GLOW_NONE = 0;
const int GLOW_CORE = 1;
const int GLOW_RIM = 2;
const int GLOW_BOX = 3;

bool has_box(int k) {
	return lamp_lens[k].z > lamp_lens[k].x;
}

int lamp_glow(vec2 px) {
	bool odd = mod(px.x + px.y, 2.0) < 1.0;
	vec2 c = px + 0.5;
	// nenhuma luz pinta sobre a lente de uma luminária, nem o halo da vizinha
	for (int k = 0; k < pool_count; k++) {
		vec4 b = lamp_lens[k];
		if (has_box(k) && c.x > b.x && c.x < b.z && c.y > b.y && c.y < b.w) {
			return GLOW_BOX;
		}
	}
	for (int k = 0; k < pool_count; k++) {
		vec4 h = lamp_heads[k];
		if (h.z <= 0.0) {
			continue;
		}
		if (has_box(k)) {
			// luminária do túnel: o halo contorna a caixa, como o desenho — anel claro cheio
			// (cor da borda) e, por fora, o pontilhado na cor da lâmpada; o mesmo alcance (halo
			// forte, h.z de 2,5 a 4 px), medido da caixa
			vec4 b = lamp_lens[k];
			float e = length(max(max(b.xy - c, c - b.zw), vec2(0.0)));
			if (e < h.z * 0.5) {
				return GLOW_RIM;
			}
			if (e < h.z && odd) {
				return GLOW_CORE;
			}
			continue;
		}
		float d = length(c - h.xy);
		if (d < h.z * 0.5) {
			return GLOW_CORE;
		}
		if (d < h.z && odd) {
			return GLOW_RIM;
		}
	}
	return GLOW_NONE;
}

bool in_lamp(vec2 px, bool tunnel) {
	bool odd = mod(px.x + px.y, 2.0) < 1.0;
	for (int k = 0; k < pool_count; k++) {
		if ((lamp_heads[k].w != 0.0) != tunnel) {
			continue;
		}
		vec4 p = pools[k];
		vec2 d = (px + 0.5 - p.xy) / max(p.zw, vec2(1.0));
		float r = dot(d, d);
		if (r < 0.8 || (r < 1.0 && odd)) {
			return true;
		}
		vec2 h = lamp_heads[k].xy;
		if (has_box(k)) {
			// o feixe nasce embaixo da caixa da luminária, não por cima da lente
			h.y = max(h.y, lamp_lens[k].w);
		}
		if (px.y > h.y && px.y < p.y) {
			float t = (px.y - h.y) / max(p.y - h.y, 1.0);
			float half_w = mix(max(lamp_heads[k].w, 1.0), p.z * 0.7, t);
			float dx = abs(px.x + 0.5 - h.x);
			// luminária do túnel: o feixe é névoa de luz em xadrez 50% (a transparência dos 16 bits),
			// leve e sem bloco; o poste continua com o facho cheio e a borda pontilhada
			if (tunnel ? (dx < half_w && odd) : (dx < half_w - 1.0 || (dx < half_w && odd))) {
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
	bool outside = window_rect.z > window_rect.x && in_window(px);
	int glow = (outside ? window_lamps : lamp_pools) ? lamp_glow(px) : GLOW_NONE;
	if (i < 0) {
		COLOR = vec4(c, 1.0);
	} else if (flash) {
		COLOR = vec4(mapped(i, 2, outside), 1.0);
	} else if (glow == GLOW_CORE || glow == GLOW_RIM) {
		COLOR = vec4(glow == GLOW_CORE ? lamp_glow_color : lamp_glow_rim, 1.0);
	} else if (glow == GLOW_BOX && !outside) {
		COLOR = vec4(mapped(i, 0, outside), 1.0);
	} else if (!outside && lamp_pools && in_lamp(px, true)) {
		COLOR = vec4(mapped(i, 3, outside), 1.0);
	} else if (headlights && in_cone(px)) {
		COLOR = vec4(mapped(i, 1, outside), 1.0);
	} else if ((outside ? window_lamps : lamp_pools) && in_lamp(px, false)) {
		COLOR = vec4(mapped(i, 3, outside), 1.0);
	} else if (wet_glints && (i == asphalt_indices.x || i == asphalt_indices.y || i == asphalt_indices.z)
			&& hash(vec2(floor(px.x / 2.0), px.y) + floor(TIME * 9.0)) < 0.012) {
		COLOR = vec4(glint_color, 1.0);
	} else {
		COLOR = vec4(mapped(i, 0, outside), 1.0);
	}
}
