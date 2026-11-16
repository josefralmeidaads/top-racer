class_name HudFormat
extends RefCounted
## Textos, cores e regras do HUD (ticket 10, análise §7), puros: o Hud só copia daqui.

const KMH_TO_MPH := 0.621371
## Abaixo desta fração do tanque o medidor de combustível pisca.
const FUEL_BLINK_BELOW := 0.25
## Piscadas por segundo do combustível na reserva (aceso metade do tempo).
const FUEL_BLINK_HZ := 4.0
## Frações da barra de rotação: verde até aqui, amarelo até `RPM_YELLOW_TO`, depois vermelho.
const RPM_GREEN_TO := 0.6
const RPM_YELLOW_TO := 0.85


static func speed_text(kmh: float, mph: bool) -> String:
	return str(roundi(kmh * KMH_TO_MPH if mph else kmh))


static func unit_text(mph: bool) -> String:
	return "MPH" if mph else "KM/H"


static func gear_text(gearbox: CarState.Gearbox, gear: int) -> String:
	return "%s:%d" % ["AUTO" if gearbox == CarState.Gearbox.AUTO else "MANUAL", gear]


static func place_text(place: int) -> String:
	return "%dº" % place


## Quantos dos `count` segmentos da barra acendem com a rotação `rpm` (0–1 da marcha).
static func rpm_lit(rpm: float, count: int) -> int:
	return clampi(ceili(clampf(rpm, 0.0, 1.0) * count - 1e-6), 0, count)


## Cor (índice da paleta) do segmento `i` de `count`, do verde ao vermelho.
static func rpm_color(i: int, count: int) -> int:
	var f := (i + 0.5) / count
	if f < RPM_GREEN_TO:
		return TopRacerPalette.GREEN
	if f < RPM_YELLOW_TO:
		return TopRacerPalette.YELLOW
	return TopRacerPalette.RED


## Cor da barra de combustível pela fração do tanque.
static func fuel_color(fraction: float) -> int:
	if fraction > 0.5:
		return TopRacerPalette.GREEN
	if fraction >= FUEL_BLINK_BELOW:
		return TopRacerPalette.YELLOW
	return TopRacerPalette.RED


## O medidor aparece agora (`t` segundos de corrida)? Na reserva ele pisca; vazio, fica
## aceso (a pane seca já é o aviso).
static func fuel_visible(fraction: float, t: float) -> bool:
	if fraction >= FUEL_BLINK_BELOW or fraction <= 0.0:
		return true
	return fposmod(t * FUEL_BLINK_HZ, 1.0) < 0.5


# --- painel de alta fidelidade (2026-11-16) -------------------------------------------------

## O conta-giros persegue a rotação (frações da marcha por segundo): sobe rápido e desce
## um pouco mais devagar, como um ponteiro com inércia (só visual: a regra é do simulador).
const RPM_RISE_PER_S := 7.0
const RPM_FALL_PER_S := 4.0
## Daqui para cima a zona vermelha pisca (corte de giro).
const RPM_FLASH_FROM := 0.96
const RPM_FLASH_HZ := 10.0
## A seta de "troque a marcha" (câmbio manual) aparece daqui para cima e pisca.
const SHIFT_HINT_FROM := 0.92
const SHIFT_HINT_HZ := 6.0


## Rotação mostrada depois de `delta` s, perseguindo `target`.
static func ease_rpm(shown: float, target: float, delta: float) -> float:
	var rate := RPM_RISE_PER_S if target > shown else RPM_FALL_PER_S
	return move_toward(shown, clampf(target, 0.0, 1.0), rate * maxf(delta, 0.0))


## Dígitos do mostrador de `digits` casas (−1 = apagado: só o fantasma do 8); zeros à
## esquerda ficam apagados, mas o zero sozinho acende.
static func speed_digits(text: String, digits: int = 3) -> Array[int]:
	var value := clampi(text.to_int(), 0, int(pow(10, digits)) - 1)
	var s := str(value)
	var out: Array[int] = []
	for i in digits:
		var k := i - (digits - s.length())
		out.append(-1 if k < 0 else s.unicode_at(k) - 48)
	return out


## Volta em curso / total ("1/3"); depois da chegada fica na última.
static func lap_text(laps_done: int, laps: int) -> String:
	return "%d/%d" % [clampi(laps_done + 1, 1, maxi(laps, 1)), laps]


## A zona vermelha está no clarão agora (`t` s de corrida)?
static func rpm_flash(rpm: float, t: float) -> bool:
	return rpm >= RPM_FLASH_FROM and fposmod(t * RPM_FLASH_HZ, 1.0) < 0.5


## Mostra a seta de troca? Só no manual, perto do corte e se ainda há marcha acima.
static func shift_hint(gearbox: CarState.Gearbox, rpm: float, gear: int, top_gear: int, t: float) -> bool:
	if gearbox != CarState.Gearbox.MANUAL or gear >= top_gear or rpm < SHIFT_HINT_FROM:
		return false
	return fposmod(t * SHIFT_HINT_HZ, 1.0) < 0.6


## Nome curto do câmbio no rótulo da caixa da marcha.
static func gearbox_text(gearbox: CarState.Gearbox) -> String:
	return "AUTO" if gearbox == CarState.Gearbox.AUTO else "MAN"
