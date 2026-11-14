shader_type canvas_item;
// Troca de paleta de um objeto desenhado por cima da tela já trocada (o carro do jogador e
// o que sai dos pneus): a mesma tabela do clima de palette_swap.gdshader, aplicada à cor
// do próprio objeto. Assim o facho dos faróis, que acende o chão, não pinta o carro.

// Tabela de consulta: cor de 5 bits por canal -> índice da paleta + 1 (0 = fora).
uniform sampler2D lookup : filter_nearest;
// Cores de destino por índice: linha 0 = clima, 2 = clarão do raio.
uniform sampler2D maps : filter_nearest;
uniform int row = 0;
uniform bool active = false;

int index_of(vec3 c) {
	ivec3 c5 = ivec3(round(c * 31.0));
	float v = texelFetch(lookup, ivec2(c5.r + 32 * c5.b, c5.g), 0).r;
	return int(round(v * 255.0)) - 1;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (c.a < 0.5) {
		discard;
	}
	int i = active ? index_of(c.rgb) : -1;
	COLOR = vec4(i < 0 ? c.rgb : texelFetch(maps, ivec2(i, row), 0).rgb, 1.0);
}
