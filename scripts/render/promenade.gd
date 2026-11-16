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
## Faixa mais fina que isto na tela (px), ou linha da tela que pula mais que 1/4 de onda:
## tom médio (as pedras se misturam ao longe; sem serrilhado nem moiré).
const MIN_STRIPE_PX := 2.0


## Tom no ponto a `d_m` metros da zebra para fora e `z_m` metros ao longo da pista, numa
## linha da tela com `px_per_m` pixels por metro e que avança `z_per_row_m` metros.
static func tone(d_m: float, z_m: float, px_per_m: float, z_per_row_m: float) -> Tone:
	if STRIPE_M * px_per_m < MIN_STRIPE_PX or z_per_row_m > WAVE_M / 4.0:
		return Tone.MID
	var wave := AMPLITUDE_M * sin(TAU * z_m / WAVE_M) * _swell(d_m)
	return Tone.DARK if posmod(floori((d_m + wave) / STRIPE_M), 2) == 0 else Tone.LIGHT


## As ondas são mais fortes no meio do calçadão e quase retas nas bordas (meio-fio).
static func _swell(d_m: float) -> float:
	return sin(PI * clampf(d_m / WIDTH_M, 0.0, 1.0)) * 0.6 + 0.4
