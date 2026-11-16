class_name Promenade
extends RefCounted
## Calçadão de ondas da orla (pistas/06): pedras pretas e brancas em faixas que correm ao
## longo da pista e ondulam, entre a zebra e a areia. O RoadRenderer pinta linha a linha;
## aqui só a regra de qual tom cai em cada ponto do chão (puro). Desenho nosso do padrão
## de ondas (ADR-0002).

enum Tone { DARK, LIGHT, MID }

## Largura do calçadão, da zebra até a areia.
const WIDTH_M := 5.0
## Largura de cada faixa (preta ou branca), atravessando o calçadão.
const STRIPE_M := 0.7
## Comprimento de uma onda ao longo da pista e quanto ela desloca a faixa para o lado.
const WAVE_M := 3.6
const AMPLITUDE_M := 0.62
## Faixa mais fina que isto na tela (px): a faixa dobra de largura (nível de detalhe, como
## um mipmap), então o preto e branco segue até o horizonte, como as listras do asfalto.
const MIN_STRIPE_PX := 2.0
## Linha da tela que pula mais que 1/4 de onda: a onda some (faixas retas, sem moiré).
const MAX_WAVE_STEP := 0.25


## Tom no ponto a `d_m` metros da zebra para fora e `z_m` metros ao longo da pista, numa
## linha da tela com `px_per_m` pixels por metro e que avança `z_per_row_m` metros. Tom médio
## só quando o calçadão inteiro tem menos de 2 px na tela.
static func tone(d_m: float, z_m: float, px_per_m: float, z_per_row_m: float) -> Tone:
	if WIDTH_M * px_per_m < MIN_STRIPE_PX:
		return Tone.MID
	var stripe := stripe_m(px_per_m)
	var wave := 0.0
	if z_per_row_m <= WAVE_M * MAX_WAVE_STEP:
		wave = AMPLITUDE_M * sin(TAU * z_m / WAVE_M) * _swell(d_m) * minf(1.0, stripe / STRIPE_M)
	return Tone.DARK if posmod(floori((d_m + wave) / stripe), 2) == 0 else Tone.LIGHT


## Largura da faixa nesta escala: STRIPE_M dobrado até ter MIN_STRIPE_PX na tela, no
## máximo meio calçadão (sempre sobram ao menos uma faixa preta e uma branca).
static func stripe_m(px_per_m: float) -> float:
	var stripe := STRIPE_M
	while stripe * px_per_m < MIN_STRIPE_PX and stripe * 2.0 <= WIDTH_M / 2.0:
		stripe *= 2.0
	return stripe if stripe * px_per_m >= MIN_STRIPE_PX else WIDTH_M / 2.0


## As ondas são mais fortes no meio do calçadão e quase retas nas bordas (meio-fio).
static func _swell(d_m: float) -> float:
	return sin(PI * clampf(d_m / WIDTH_M, 0.0, 1.0)) * 0.6 + 0.4
