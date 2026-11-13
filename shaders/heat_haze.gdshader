shader_type canvas_item;
// Tremor de calor perto do horizonte: desloca cada linha da tela por um número INTEIRO
// de pixels que varia com o tempo. Não mistura cores (amostragem nearest), então a
// imagem continua só com cores da paleta. Fica num ColorRect que cobre só a faixa do
// horizonte.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
// Linha do horizonte, em pixels da tela.
uniform float horizon_y = 30.0;
// Linhas afetadas acima e abaixo do horizonte (o efeito some nas pontas).
uniform float band_up = 5.0;
uniform float band_down = 9.0;
// Deslocamento máximo, em pixels.
uniform float amplitude = 1.0;

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	float d = px.y - horizon_y;
	float w = d < 0.0 ? 1.0 - (-d / band_up) : 1.0 - (d / band_down);
	w = clamp(w, 0.0, 1.0);
	float off = round(sin(px.y * 1.7 + TIME * 7.0) * amplitude * w);
	COLOR = texture(screen_tex, (px + vec2(off, 0.0) + 0.5) * SCREEN_PIXEL_SIZE);
}
