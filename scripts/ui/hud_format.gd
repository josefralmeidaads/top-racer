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
