extends RefCounted
@warning_ignore_start("integer_division")
## Carro do jogador visto de trás (placeholder do ticket 04; os 4 carros finais vêm no
## ticket 14). Arquétipo de cupê esportivo em cunha da época, desenho nosso: sem marca,
## logo ou cópia de modelo real (ADR-0006). Luz do alto à esquerda, contorno INK.
##
## Folha `rear_sheet()`: 6 colunas × 4 linhas de quadros FRAME_W × FRAME_H.
##   coluna = (inclinação + 1) × 2 + fase do pneu   (inclinação -1 esquerda, 0, +1 direita)
##   linha  = 0 normal, 1 freando, 2 pneu sujo de grama, 3 sujo e freando
## O pneu alterna 2 fases da banda de rodagem conforme o carro anda (sensação de rolar).

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const FRAME_W := 52
const FRAME_H := 30
const COLUMNS := 6
const ROWS := 4
## Pneus: posição x de cada um no quadro reto, largura e linhas.
const TIRE_X: Array[int] = [3, 38]
const TIRE_W := 11
const TIRE_TOP := 23
## Barro e grama grudados no pneu (posição relativa ao pneu, cor).
const DIRT: Array[Vector3i] = [
	Vector3i(2, 25, Pal.GREEN), Vector3i(3, 25, Pal.GREEN_DARK), Vector3i(5, 27, Pal.GREEN),
	Vector3i(8, 26, Pal.GREEN_LIGHT), Vector3i(9, 26, Pal.GREEN), Vector3i(3, 28, Pal.BROWN),
	Vector3i(7, 28, Pal.GREEN_DARK), Vector3i(6, 25, Pal.BROWN), Vector3i(1, 27, Pal.GREEN),
]


static func rear_sheet() -> PixelCanvas:
	var sheet := PixelCanvas.new(FRAME_W * COLUMNS, FRAME_H * ROWS)
	for row: int in ROWS:
		for lean: int in [-1, 0, 1]:
			for phase: int in 2:
				var frame := rear_view(lean, phase, row % 2 == 1, row >= 2)
				sheet.blit(frame, ((lean + 1) * 2 + phase) * FRAME_W, row * FRAME_H)
	return sheet


## Um quadro: `lean` -1/0/+1 vira a carroceria para a esquerda/direita (aparece a lateral
## do outro lado), `phase` 0/1 da banda de rodagem, luz de freio e pneu sujo.
static func rear_view(lean: int, phase: int, braking: bool, dirty: bool) -> PixelCanvas:
	var c := PixelCanvas.new(FRAME_W, FRAME_H)
	for x0: int in TIRE_X:
		_tire(c, x0, phase, dirty)
	_flank(c, lean)
	# a cabine desloca mais que a traseira: parece que o carro gira
	_body(c, lean, braking)
	_cabin(c, 3 * lean, braking)
	c.outline(Pal.INK)
	return c


## Pneu largo e baixo: borracha INK com faixas da banda de rodagem (2 linhas acesas,
## 2 apagadas); a fase troca quais faixas acendem.
static func _tire(c: PixelCanvas, x0: int, phase: int, dirty: bool) -> void:
	for y: int in range(TIRE_TOP, FRAME_H):
		for dx: int in TIRE_W:
			var lit := ((y + 2 * phase) / 2) % 2 == 0 and dx > 0 and dx < TIRE_W - 1 and y < FRAME_H - 1
			c.set_px(x0 + dx, y, Pal.GREY_DARK if lit else Pal.INK)
		c.set_px(x0, y, Pal.ASPHALT_DARK if y < FRAME_H - 1 else Pal.INK)
	if dirty:
		for d: Vector3i in DIRT:
			c.set_px(x0 + d.x, d.y, d.z)


## Lateral que aparece do lado de fora quando o carro vira.
static func _flank(c: PixelCanvas, lean: int) -> void:
	if lean == 0:
		return
	var x0 := 48 if lean < 0 else 1
	for y: int in range(10, 22):
		c.hline(x0, x0 + 2, y, Pal.RED_DARK)
	c.hline(x0, x0 + 2, 10, Pal.RED)
	c.hline(x0, x0 + 2, 15, Pal.TAIL_LIGHT)
	# a roda de trás vista de lado
	for y: int in range(22, FRAME_H - 1):
		c.hline(x0, x0 + 2, y, Pal.INK)
	c.hline(x0, x0 + 2, 26, Pal.GREY_DARK)


## Traseira: tampa com brilho, lanternas, painel com placa, para-choque e escapes.
static func _body(c: PixelCanvas, shift: int, braking: bool) -> void:
	var light := Pal.BRAKE_LIGHT if braking else Pal.TAIL_LIGHT
	for y: int in range(9, 22):
		var x0 := 4 if y == 9 else 2
		var x1 := 47 if y == 9 else 49
		for x: int in range(x0, x1 + 1):
			var col := Pal.RED
			if y == 9 or (y == 10 and x < 30) or (x == x0 and y < 15):
				col = Pal.CAR_RED_LIGHT
			elif y >= 19:
				col = Pal.RED_DARK
			c.set_px(x + shift, y, col)
	c.hline(4 + shift, 47 + shift, 18, Pal.RED_DARK)
	# lanternas: lente com moldura
	for x0: int in [4, 37]:
		c.frame_rect(Rect2i(x0 + shift, 12, 11, 5), Pal.INK)
		for y: int in range(13, 16):
			c.hline(x0 + 1 + shift, x0 + 9 + shift, y, light)
		if not braking:
			c.hline(x0 + 1 + shift, x0 + 3 + shift, 13, Pal.CAR_RED_LIGHT)
	# painel central e placa lisa (sem letras)
	c.frame_rect(Rect2i(17 + shift, 12, 18, 6), Pal.INK)
	c.fill_rect(Rect2i(18 + shift, 13, 16, 4), Pal.GREY_DARK)
	c.fill_rect(Rect2i(21 + shift, 13, 10, 4), Pal.BONE)
	c.hline(21 + shift, 30 + shift, 16, Pal.GREY_LIGHT)
	# para-choque e difusor
	for y: int in range(21, 25):
		c.hline(5 + shift, 46 + shift, y, Pal.GREY if y == 21 else Pal.GREY_DARK)
	for y: int in range(22, 25):
		for x: int in range(20, 32, 3):
			c.set_px(x + shift, y, Pal.INK)
	# escapes: anel claro com o furo escuro
	for x0: int in [9, 39]:
		c.fill_rect(Rect2i(x0 + shift, 22, 4, 2), Pal.GREY_LIGHT)
		c.hline(x0 + 1 + shift, x0 + 2 + shift, 23, Pal.INK)


## Cabine com vidro traseiro (reflexo diagonal à esquerda) e a 3ª luz de freio.
static func _cabin(c: PixelCanvas, shift: int, braking: bool) -> void:
	for y: int in range(2, 9):
		var x0 := 17 - (y - 2)
		var x1 := 34 + (y - 2)
		for x: int in range(x0, x1 + 1):
			var col := Pal.HAZE_DARK
			if y == 2:
				col = Pal.RED
			elif x <= x0 + 1:
				col = Pal.CAR_RED_LIGHT if x == x0 else Pal.RED
			elif x >= x1 - 1:
				col = Pal.RED_DARK
			elif posmod(x - 2 * y, 11) < 2 and x < 26:
				col = Pal.HAZE_LIGHT
			elif y == 3:
				col = Pal.HAZE
			c.set_px(x + shift, y, col)
	c.hline(23 + shift, 28 + shift, 3, Pal.BRAKE_LIGHT if braking else Pal.RED_DARK)


## Baforada de fumaça, poeira ou água: máscara branca 4×4 que a partícula tinge com uma
## cor da paleta (branco × cor = a cor, sem misturar).
static func puff() -> PixelCanvas:
	var c := PixelCanvas.new(4, 4)
	c.fill_rect(Rect2i(1, 0, 2, 4), Pal.WHITE)
	c.fill_rect(Rect2i(0, 1, 4, 2), Pal.WHITE)
	return c
