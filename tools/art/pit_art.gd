extends RefCounted
## Arte da cena de pit vista de cima (ticket 07; ADR-0006): o chão do pit lane, o carro de
## cada cor visto de cima e o medidor de combustível. Placeholder nosso, só cores da paleta,
## determinístico. O carro anda da esquerda para a direita.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Model := preload("res://tools/art/car_model.gd")

## Chão: largura que cobre a entrada e a saída com a câmera seguindo o carro.
const GROUND_SIZE := Vector2i(704, 112)
## Faixas do chão (y): beira da pista principal, linha, pit lane, calçada da equipe.
const MAIN_ROAD_END := 10
const LANE_TOP := 12
const LANE_BOTTOM := 84
const CREW_TOP := 88
## x do meio do carro parado na marca (o mesmo de `PitScene.stop_x`).
const STOP_X := 150
const SEED := 7007


static func ground() -> PixelCanvas:
	var c := PixelCanvas.new(GROUND_SIZE.x, GROUND_SIZE.y)
	c.fill(Pal.ASPHALT)
	var rng := PixelCanvas.seeded_rng(SEED)
	# grão do asfalto, esparso, em tom mais escuro e mais claro
	for i in 900:
		var x := rng.randi_range(0, GROUND_SIZE.x - 1)
		var y := rng.randi_range(0, CREW_TOP - 1)
		c.set_px(x, y, Pal.ASPHALT_DARK if rng.randf() < 0.6 else Pal.ASPHALT_LIGHT)
	# beira da pista principal (mais escura) com as faixas tracejadas dela
	c.fill_rect(Rect2i(0, 0, GROUND_SIZE.x, MAIN_ROAD_END), Pal.ASPHALT_DARK)
	for x in range(0, GROUND_SIZE.x, 32):
		c.fill_rect(Rect2i(x + 4, 3, 16, 2), Pal.GREY_LIGHT)
	# linha contínua que separa o pit lane
	c.fill_rect(Rect2i(0, MAIN_ROAD_END, GROUND_SIZE.x, 2), Pal.WHITE)
	c.fill_rect(Rect2i(0, LANE_BOTTOM, GROUND_SIZE.x, 2), Pal.WHITE)
	# setas pintadas na entrada (">>") apontando para a parada
	var mid := (LANE_TOP + LANE_BOTTOM) / 2
	for x in range(8, STOP_X - 60, 22):
		_chevron(c, x, mid, Pal.GREY_LIGHT)
	# caixa da parada e o "STOP" pintado na vertical, à frente do carro
	c.frame_rect(Rect2i(STOP_X - 42, LANE_TOP + 8, 84, LANE_BOTTOM - LANE_TOP - 16), Pal.WHITE)
	var letters := "STOP"
	for i in letters.length():
		PixelFont.draw_text(c, Vector2i(STOP_X + 48, LANE_TOP + 12 + i * 15), letters[i], Pal.WHITE, PixelFont.HUD, 2, 0)
	# faixa zebrada amarela e preta atravessando o pit lane, depois da parada
	for y in range(LANE_TOP, LANE_BOTTOM):
		for x in range(STOP_X + 62, STOP_X + 72):
			c.set_px(x, y, Pal.YELLOW if posmod(x + y, 8) < 4 else Pal.INK)
	# setas de saída
	for x in range(STOP_X + 110, GROUND_SIZE.x - 20, 22):
		_chevron(c, x, mid, Pal.GREY_LIGHT)
	_crew_area(c, rng)
	return c


## Calçada da equipe embaixo: pilhas de pneus, galão, caixa de ferramentas e mangueira.
static func _crew_area(c: PixelCanvas, rng: RandomNumberGenerator) -> void:
	c.fill_rect(Rect2i(0, CREW_TOP - 2, GROUND_SIZE.x, GROUND_SIZE.y - CREW_TOP + 2), Pal.GREY)
	c.fill_rect(Rect2i(0, CREW_TOP - 2, GROUND_SIZE.x, 2), Pal.GREY_LIGHT)
	for x in range(0, GROUND_SIZE.x, 16):
		c.vline(x, CREW_TOP, GROUND_SIZE.y - 1, Pal.GREY_DARK)
	for x in [12, 46, 260, 296, 420, 456, 600, 636]:
		_tire(c, x, 100)
	# galão vermelho e caixa de ferramentas azul perto da parada, mangueira até o galão
	# poeira de areia junto à calçada e à linha do pit lane (no gelo vira neve, na chuva
	# areia molhada: a troca de paleta do clima cuida disso)
	for i in 160:
		var x := rng.randi_range(0, GROUND_SIZE.x - 1)
		var y := CREW_TOP - 2 + rng.randi_range(0, 3) if rng.randf() < 0.6 else GROUND_SIZE.y - 1 - rng.randi_range(0, 3)
		c.set_px(x, y, Pal.SAND_LIGHT if rng.randf() < 0.5 else Pal.SAND)
	for i in 70:
		c.set_px(rng.randi_range(0, GROUND_SIZE.x - 1), LANE_BOTTOM - 1 - rng.randi_range(0, 1), Pal.SAND)
	var box := Rect2i(STOP_X + 14, CREW_TOP + 9, 18, 10)
	c.fill_rect(box, Pal.CAR_BLUE)
	c.hline(box.position.x + 1, box.end.x - 2, box.position.y + 1, Pal.CAR_BLUE_LIGHT)
	c.fill_rect(Rect2i(box.position.x + 6, box.position.y - 2, 6, 2), Pal.GREY_DARK)
	c.frame_rect(box, Pal.INK)
	# chave e parafusos soltos
	c.hline(STOP_X - 4, STOP_X + 6, CREW_TOP + 17, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(STOP_X + 6, CREW_TOP + 16, 2, 3), Pal.GREY_LIGHT)
	for i in 6:
		c.set_px(rng.randi_range(STOP_X - 60, STOP_X + 60), rng.randi_range(CREW_TOP + 4, GROUND_SIZE.y - 3), Pal.GREY_LIGHT)


## Pneu deitado visto de cima (dois, um sobre o outro, levemente deslocados).
static func _tire(c: PixelCanvas, cx: int, cy: int) -> void:
	for k in 2:
		var x := cx + k * 3
		var y := cy - k * 3
		c.fill_ellipse(x, y, 9.5, 9.5, Pal.INK)
		c.fill_ellipse(x, y, 8.0, 8.0, Pal.GREY_DARK)
		c.fill_ellipse(x, y, 4.0, 4.0, Pal.GREY)
		c.fill_ellipse(x, y, 2.5, 2.5, Pal.INK)


## "> " pintado no chão, 10 px de altura para cada lado do meio.
static func _chevron(c: PixelCanvas, x: int, mid: int, colour: int) -> void:
	for i in 10:
		c.fill_rect(Rect2i(x + i, mid - 10 + i, 4, 1), colour)
		c.fill_rect(Rect2i(x + i, mid + 10 - i, 4, 1), colour)


## Medidor vertical de combustível: moldura com "F" em cima e "E" embaixo (fundo) e o
## enchimento, que o TextureProgressBar revela de baixo para cima.
const GAUGE_SIZE := Vector2i(11, 84)
const GAUGE_BAR := Rect2i(3, 9, 5, 66)


static func gauge_under() -> PixelCanvas:
	var c := PixelCanvas.new(GAUGE_SIZE.x, GAUGE_SIZE.y)
	PixelFont.draw_text(c, Vector2i(3, 0), "F", Pal.WHITE, PixelFont.HUD, 1, 0)
	PixelFont.draw_text(c, Vector2i(3, GAUGE_SIZE.y - 7), "E", Pal.WHITE, PixelFont.HUD, 1, 0)
	var frame := GAUGE_BAR.grow(1)
	c.fill_rect(frame, Pal.INK)
	c.frame_rect(frame, Pal.GREY_LIGHT)
	return c


## Enchimento do tamanho de GAUGE_BAR: verde (ou vermelho na reserva).
static func gauge_fill(reserve: bool) -> PixelCanvas:
	var c := PixelCanvas.new(GAUGE_BAR.size.x, GAUGE_BAR.size.y)
	c.fill(Pal.RED if reserve else Pal.GREEN)
	c.vline(1, 0, GAUGE_BAR.size.y - 1, Pal.CAR_RED_LIGHT if reserve else Pal.GREEN_LIGHT)
	c.vline(GAUGE_BAR.size.x - 1, 0, GAUGE_BAR.size.y - 1, Pal.RED_DARK if reserve else Pal.GREEN_DARK)
	return c


## Equipe de boxes vista de cima (nossa: macacão laranja, capacete branco), virada para o
## alto (a cena gira o sprite para os outros lados). Quadros de CREW_FRAME lado a lado, na
## ordem de PitCrew.Pose: parado, parafusadeira A/B, mangueira, carregando, andando A/B,
## carregando andando A/B (os passos alternam o pé da frente e o balanço dos braços).
const CREW_FRAME := Vector2i(16, 16)
const CREW_FRAMES := 9


static func crew_sheet() -> PixelCanvas:
	var c := PixelCanvas.new(CREW_FRAME.x * CREW_FRAMES, CREW_FRAME.y)
	for f in CREW_FRAMES:
		c.blit(_mechanic(f), f * CREW_FRAME.x, 0)
	return c


static func _mechanic(pose: int) -> PixelCanvas:
	var c := PixelCanvas.new(CREW_FRAME.x, CREW_FRAME.y)
	var walking := pose >= 5
	var step := 1 if pose == 5 or pose == 7 else -1
	var carrying := pose == 4 or pose >= 7
	# botinas: no passo, um pé à frente e o outro atrás
	if walking:
		c.fill_rect(Rect2i(5, 4 if step > 0 else 13, 2, 3), Pal.BROWN_DARK)
		c.fill_rect(Rect2i(9, 13 if step > 0 else 4, 2, 3), Pal.BROWN_DARK)
	# braços saindo dos ombros
	for side in [-1, 1]:
		var x: int = 8 + side * 4 - (1 if side < 0 else 0)
		var reach: int = 3
		if pose == 1 or pose == 2:
			reach = 1
		elif pose == 3:
			reach = 2
		elif carrying:
			reach = 2
			x -= side
		elif walking:
			reach = 5 if side == step else 8
		c.fill_rect(Rect2i(x, reach + 2, 2, 10 - reach), Pal.ORANGE)
		c.fill_rect(Rect2i(x, reach, 2, 2), Pal.BROWN_LIGHT)
	match pose:
		1, 2:
			c.fill_rect(Rect2i(6, 0, 4, 2), Pal.GREY_DARK)
			c.set_px(7 if pose == 1 else 8, 0, Pal.GREY_LIGHT)
		3:
			c.fill_rect(Rect2i(7, 0, 2, 3), Pal.GREY_DARK)
			c.set_px(7, 0, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(3, 7, 10, 6), Pal.ORANGE)
	c.fill_rect(Rect2i(4, 12, 8, 2), Pal.BROWN)
	c.hline(4, 11, 9, Pal.YELLOW)
	c.fill_ellipse(7.5, 8.5, 3.2, 3.2, Pal.WHITE)
	c.hline(6, 9, 6, Pal.INK)
	c.set_px(9, 10, Pal.GREY_LIGHT)
	c.outline(Pal.INK)
	return c


## Bico da mangueira de combustível (pistola vista de cima, ponta para o alto): cabo escuro,
## gatilho vermelho e a ponta de metal que encaixa no bocal do carro.
static func nozzle() -> PixelCanvas:
	var c := PixelCanvas.new(7, 10)
	c.fill_rect(Rect2i(2, 0, 2, 4), Pal.GREY_LIGHT)
	c.set_px(2, 0, Pal.WHITE)
	c.fill_rect(Rect2i(1, 3, 5, 3), Pal.GREY)
	c.hline(2, 4, 3, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(2, 6, 3, 4), Pal.GREY_DARK)
	c.set_px(5, 6, Pal.RED)
	c.set_px(5, 7, Pal.RED)
	c.outline(Pal.INK)
	return c


## Pulso de combustível correndo pela mangueira.
static func fuel_pulse() -> PixelCanvas:
	var c := PixelCanvas.new(2, 2)
	c.fill(Pal.YELLOW)
	return c


## Pneu solto visto de cima (o que sai do carro e o novo que entra). Com `studs`, pneu de
## neve com cravos (pontos claros na banda), usado no gelo.
static func loose_tire(studs: bool = false) -> PixelCanvas:
	var c := PixelCanvas.new(12, 6)
	c.fill_rect(Rect2i(0, 0, 12, 6), Pal.INK)
	c.hline(1, 10, 1, Pal.GREY_DARK)
	c.hline(1, 10, 4, Pal.GREY_DARK)
	c.fill_rect(Rect2i(4, 2, 4, 2), Pal.GREY)
	c.set_px(5, 2, Pal.GREY_LIGHT)
	if studs:
		for x in range(1, 11, 3):
			c.set_px(x, 1, Pal.WHITE)
			c.set_px(x + 1, 4, Pal.WHITE)
	return c


## Garrafa de nitro deitada (vista de cima): cilindro, válvula à direita e rótulo "N2O".
## Cheia: azul-escuro com rótulo branco. Vazia: cinza, rótulo apagado e lacre vermelho
## aberto, para a equipe (e o jogador) distinguirem de longe.
const BOTTLE_SIZE := Vector2i(22, 8)


static func nitro_bottle(full: bool = true) -> PixelCanvas:
	var c := PixelCanvas.new(BOTTLE_SIZE.x, BOTTLE_SIZE.y)
	var base := Pal.CAR_BLUE_SHADOW if full else Pal.GREY_DARK
	var mid := Pal.CAR_BLUE_DARK if full else Pal.GREY
	c.fill_rect(Rect2i(1, 1, 17, 6), base)
	c.hline(2, 16, 2, mid)
	c.hline(2, 15, 1, Pal.CAR_BLUE if full else Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(17, 2, 2, 4), mid)
	c.fill_rect(Rect2i(19, 3, 2, 2), Pal.GREY_LIGHT if full else Pal.GREY)
	c.set_px(20, 2, Pal.GREY_LIGHT if full else Pal.RED)
	# brilho especular do cilindro (2 px na luz de cima, antes do rótulo)
	c.hline(2, 3, 1, Pal.CAR_BLUE_LIGHT if full else Pal.WHITE)
	c.fill_rect(Rect2i(4, 1, 13, 6), Pal.WHITE if full else Pal.GREY_LIGHT)
	PixelFont.draw_text(c, Vector2i(5, 1), "N2O", Pal.INK if full else Pal.GREY, PixelFont.SMALL, 1, 1)
	c.outline(Pal.INK)
	return c


## Mesa da equipe na calçada (vista de cima), com lugar para as garrafas de nitro em 2
## fileiras de NITRO_TABLE_COLS colunas.
const NITRO_TABLE_COLS := 2
const NITRO_TABLE_SIZE := Vector2i(54, 24)


static func nitro_table() -> PixelCanvas:
	var c := PixelCanvas.new(NITRO_TABLE_SIZE.x, NITRO_TABLE_SIZE.y)
	c.fill_rect(Rect2i(1, 1, NITRO_TABLE_SIZE.x - 2, NITRO_TABLE_SIZE.y - 2), Pal.GREY)
	c.hline(2, NITRO_TABLE_SIZE.x - 3, 2, Pal.GREY_LIGHT)
	c.vline(2, 2, NITRO_TABLE_SIZE.y - 3, Pal.GREY_LIGHT)
	c.hline(2, NITRO_TABLE_SIZE.x - 3, NITRO_TABLE_SIZE.y - 3, Pal.GREY_DARK)
	c.vline(NITRO_TABLE_SIZE.x / 2, 3, NITRO_TABLE_SIZE.y - 4, Pal.GREY_DARK)
	# polimento (pixel-art-studio): borda da direita na sombra, emenda com luz ao lado
	# (chapa dobrada) e rebites de 2 px nos cantos
	c.vline(NITRO_TABLE_SIZE.x - 3, 3, NITRO_TABLE_SIZE.y - 3, Pal.GREY_DARK)
	c.vline(NITRO_TABLE_SIZE.x / 2 + 1, 3, NITRO_TABLE_SIZE.y - 4, Pal.GREY_LIGHT)
	for corner: Vector2i in [Vector2i(4, 4), Vector2i(NITRO_TABLE_SIZE.x - 6, 4),
			Vector2i(4, NITRO_TABLE_SIZE.y - 6), Vector2i(NITRO_TABLE_SIZE.x - 6, NITRO_TABLE_SIZE.y - 6)]:
		c.set_px(corner.x, corner.y, Pal.GREY_LIGHT)
		c.set_px(corner.x + 1, corner.y + 1, Pal.GREY_DARK)
	c.outline(Pal.INK)
	return c


## Poste de luz do box visto de cima: base na calçada, braço sobre o pit lane e a luminária
## (a lâmpada só acende nos climas que mantêm a cor LAMP: noite, escuro, tempestade...).
static func pit_lamp() -> PixelCanvas:
	var c := PixelCanvas.new(10, 30)
	c.fill_rect(Rect2i(3, 23, 4, 4), Pal.GREY_DARK)
	c.fill_rect(Rect2i(4, 4, 2, 20), Pal.GREY)
	c.vline(4, 4, 22, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(1, 0, 8, 5), Pal.GREY_DARK)
	c.fill_rect(Rect2i(2, 1, 6, 3), Pal.LAMP)
	c.outline(Pal.INK)
	return c


## Tanque de combustível do box (visto de cima, na calçada): cilindro vermelho deitado com
## faixa de atenção, tampa, carretel da mangueira à direita (de onde ela sai) e o visor do
## nível; o líquido do visor é um sprite à parte (fuel_rig_level), que a cena encurta
## conforme o combustível passa para o carro.
const RIG_SIZE := Vector2i(34, 20)
## Janela do visor no tanque (o líquido ocupa o lado de dentro, de baixo para cima).
const RIG_WINDOW := Rect2i(4, 3, 5, 14)


static func fuel_rig() -> PixelCanvas:
	var c := PixelCanvas.new(RIG_SIZE.x, RIG_SIZE.y)
	var body := Rect2i(2, 1, 24, 18)
	c.fill_rect(body, Pal.RED)
	c.fill_rect(Rect2i(3, 2, 22, 3), Pal.CAR_RED_LIGHT)
	c.fill_rect(Rect2i(3, 15, 22, 3), Pal.RED_DARK)
	c.vline(2, 2, 17, Pal.RED_DARK)
	# faixa de atenção amarela e preta
	for x in range(11, 25):
		for y in range(9, 12):
			c.set_px(x, y, Pal.YELLOW if posmod(x + y, 4) < 2 else Pal.INK)
	# tampa redonda
	c.fill_ellipse(18.0, 5.5, 2.4, 2.4, Pal.GREY)
	c.set_px(17, 4, Pal.GREY_LIGHT)
	# visor do nível: moldura escura (o líquido é outro sprite)
	c.fill_rect(RIG_WINDOW.grow(1), Pal.INK)
	c.fill_rect(RIG_WINDOW, Pal.GREY_DARK)
	# carretel da mangueira, de onde ela sai
	c.fill_ellipse(29.5, 6.5, 4.2, 4.2, Pal.GREY_DARK)
	c.fill_ellipse(29.5, 6.5, 2.6, 2.6, Pal.INK)
	c.set_px(29, 6, Pal.GREY)
	c.fill_rect(Rect2i(26, 12, 6, 6), Pal.GREY)
	c.hline(27, 30, 13, Pal.GREY_LIGHT)
	c.outline(Pal.INK)
	return c


## Líquido do visor (laranja com brilho), do tamanho da janela.
static func fuel_rig_level() -> PixelCanvas:
	var c := PixelCanvas.new(RIG_WINDOW.size.x, RIG_WINDOW.size.y)
	c.fill(Pal.ORANGE)
	c.vline(1, 0, RIG_WINDOW.size.y - 1, Pal.YELLOW)
	c.hline(0, RIG_WINDOW.size.x - 1, 0, Pal.YELLOW)
	return c
