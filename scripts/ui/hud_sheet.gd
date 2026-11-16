class_name HudSheet
extends RefCounted
## Medidas das folhas de arte do HUD (geradas por tools/art/hud_art.gd), compartilhadas
## pelo gerador e pelo Hud: quadros do conta-giros, dígitos de 7 segmentos e segmentos
## do combustível.

## Segmentos do conta-giros: na curva + na reta de cima.
const RPM_CURVE_SEGMENTS := 14
const RPM_STRAIGHT_SEGMENTS := 22
const RPM_SEGMENTS := RPM_CURVE_SEGMENTS + RPM_STRAIGHT_SEGMENTS
## Quadro de cada estado do arco; a folha tem RPM_SHEET_COLUMNS colunas: os quadros 0..36
## acendem 0..36 segmentos e o RPM_FLASH_FRAME é o corte (zona vermelha no clarão).
const RPM_FRAME := Vector2i(101, 32)
const RPM_SHEET_COLUMNS := 6
const RPM_FLASH_FRAME := RPM_SEGMENTS + 1
## Dígito de 7 segmentos; a folha tem 0..9 e o "apagado" (só o fantasma do 8).
const DIGIT := Vector2i(9, 14)
const DIGIT_BLANK := 10
## Segmentos do tubo de combustível.
const FUEL_SEGMENTS := 13


## Retângulo do quadro `f` na folha do conta-giros.
static func rpm_region(f: int) -> Rect2i:
	return Rect2i(Vector2i(f % RPM_SHEET_COLUMNS, f / RPM_SHEET_COLUMNS) * RPM_FRAME, RPM_FRAME)


## Quadro do dígito `d` (0..9; outro valor = apagado) na folha de dígitos.
static func digit_region(d: int) -> Rect2i:
	var k := d if d >= 0 and d <= 9 else DIGIT_BLANK
	return Rect2i(Vector2i(k * DIGIT.x, 0), DIGIT)
