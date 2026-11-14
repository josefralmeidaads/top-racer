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
const CAR_SIZE := Vector2i(72, 34)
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
	var can := Rect2i(STOP_X - 30, CREW_TOP + 6, 12, 14)
	c.fill_rect(can, Pal.RED)
	c.fill_rect(Rect2i(can.position.x + 2, can.position.y + 2, 3, 10), Pal.CAR_RED_LIGHT)
	c.fill_rect(Rect2i(can.end.x - 4, can.position.y - 3, 3, 3), Pal.GREY_DARK)
	c.frame_rect(can, Pal.INK)
	# bico do galão (a mangueira é desenhada pela cena, até a mão do frentista)
	c.fill_rect(Rect2i(can.end.x - 2, can.position.y - 1, 3, 2), Pal.GREY_DARK)
	_bottle_rack(c)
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


## Prateleira das garrafas de nitro na calçada (duas cheias e uma vaga no meio, onde a
## vazia volta: PitCrew.RACK_SLOT).
const RACK := Rect2i(STOP_X - 94, CREW_TOP + 3, 28, 20)


static func _bottle_rack(c: PixelCanvas) -> void:
	c.fill_rect(RACK, Pal.GREY_DARK)
	c.frame_rect(RACK, Pal.INK)
	c.hline(RACK.position.x + 1, RACK.end.x - 2, RACK.position.y + 1, Pal.GREY)
	var bottle := nitro_bottle()
	c.blit(bottle, RACK.position.x + 8, RACK.position.y + 2)
	c.blit(bottle, RACK.position.x + 8, RACK.position.y + 13)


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


## Folha do carro visto de cima com 4 quadros: completo, sem o pneu de baixo de trás, sem o
## da frente e sem os dois (a equipe tira esses pneus no pit).
static func car_top_sheet(id: StringName) -> PixelCanvas:
	var c := PixelCanvas.new(CAR_SIZE.x * 4, CAR_SIZE.y)
	for f in 4:
		c.blit(car_top(id, f & 1 != 0, f & 2 != 0), f * CAR_SIZE.x, 0)
	return c


## Carro visto de cima, frente para a direita, nas cores da lataria de `id`.
static func car_top(id: StringName, no_rear_tire: bool = false, no_front_tire: bool = false) -> PixelCanvas:
	var ramp: Array = Model.BODY_RAMPS[id]
	var c := PixelCanvas.new(CAR_SIZE.x, CAR_SIZE.y)
	var w := CAR_SIZE.x
	var h := CAR_SIZE.y
	# pneus aparecendo nos cantos
	for x in [10, w - 22]:
		c.fill_rect(Rect2i(x, 0, 12, 4), Pal.INK)
		c.hline(x + 1, x + 10, 1, Pal.GREY_DARK)
		if (x == 10 and no_rear_tire) or (x != 10 and no_front_tire):
			# cubo da roda à mostra, sem o pneu
			c.fill_rect(Rect2i(x + 4, h - 3, 4, 3), Pal.GREY)
			c.set_px(x + 5, h - 2, Pal.GREY_LIGHT)
			continue
		c.fill_rect(Rect2i(x, h - 4, 12, 4), Pal.INK)
		c.hline(x + 1, x + 10, h - 2, Pal.GREY_DARK)
	# lataria: sombra nas laterais, tom médio, faixa clara no meio e brilho
	var body := Rect2i(2, 3, w - 4, h - 6)
	c.fill_rect(body, ramp[1])
	c.fill_rect(Rect2i(body.position.x + 1, body.position.y + 3, body.size.x - 2, body.size.y - 6), ramp[2])
	c.fill_rect(Rect2i(body.position.x + 2, h / 2 - 4, body.size.x - 6, 8), ramp[3])
	c.hline(body.position.x + 6, body.end.x - 10, h / 2 - 2, ramp[4])
	# frente arredondada, entradas de ar no capô
	c.fill_rect(Rect2i(w - 4, 5, 2, h - 10), ramp[2])
	c.fill_rect(Rect2i(w - 18, h / 2 - 7, 8, 2), ramp[0])
	c.fill_rect(Rect2i(w - 18, h / 2 + 5, 8, 2), ramp[0])
	# cabine: para-brisa (à frente), teto e vidro de trás
	var cabin_x := 22
	c.fill_rect(Rect2i(cabin_x, 7, 28, h - 14), Pal.INK)
	c.fill_rect(Rect2i(cabin_x + 20, 8, 7, h - 16), Pal.HAZE_DARK)
	c.vline(cabin_x + 25, 10, h - 11, Pal.GLASS_HI)
	c.fill_rect(Rect2i(cabin_x + 6, 9, 14, h - 18), ramp[2])
	c.hline(cabin_x + 7, cabin_x + 18, 11, ramp[3])
	c.fill_rect(Rect2i(cabin_x + 1, 8, 5, h - 16), Pal.HAZE_DARK)
	# faróis na frente, lanternas atrás
	c.fill_rect(Rect2i(w - 3, 6, 2, 5), Pal.WHITE)
	c.fill_rect(Rect2i(w - 3, h - 11, 2, 5), Pal.WHITE)
	c.fill_rect(Rect2i(1, 6, 2, 5), Pal.TAIL_LIGHT)
	c.fill_rect(Rect2i(1, h - 11, 2, 5), Pal.TAIL_LIGHT)
	c.outline(Pal.INK)
	return c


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


## Bico da mangueira de combustível (encaixa no bocal do carro).
static func nozzle() -> PixelCanvas:
	var c := PixelCanvas.new(4, 5)
	c.fill_rect(Rect2i(0, 1, 4, 4), Pal.GREY_DARK)
	c.fill_rect(Rect2i(1, 0, 2, 2), Pal.GREY_LIGHT)
	c.outline(Pal.INK)
	return c


## Pulso de combustível correndo pela mangueira.
static func fuel_pulse() -> PixelCanvas:
	var c := PixelCanvas.new(2, 2)
	c.fill(Pal.YELLOW)
	return c


## Pneu solto visto de cima (o que sai do carro e o novo que entra).
static func loose_tire() -> PixelCanvas:
	var c := PixelCanvas.new(12, 6)
	c.fill_rect(Rect2i(0, 0, 12, 6), Pal.INK)
	c.hline(1, 10, 1, Pal.GREY_DARK)
	c.hline(1, 10, 4, Pal.GREY_DARK)
	c.fill_rect(Rect2i(4, 2, 4, 2), Pal.GREY)
	return c


## Garrafa de nitro (cilindro azul-claro com válvula), deitada.
static func nitro_bottle() -> PixelCanvas:
	var c := PixelCanvas.new(12, 6)
	c.fill_rect(Rect2i(1, 1, 9, 4), Pal.CYAN)
	c.hline(2, 8, 1, Pal.WHITE)
	c.fill_rect(Rect2i(10, 2, 2, 2), Pal.GREY_LIGHT)
	c.outline(Pal.INK)
	return c


## Sombra do carro no chão (um pouco maior que ele, deslocada para baixo e à direita).
static func car_shadow() -> PixelCanvas:
	var c := PixelCanvas.new(CAR_SIZE.x, CAR_SIZE.y)
	c.fill_rect(Rect2i(2, 2, CAR_SIZE.x - 4, CAR_SIZE.y - 4), Pal.ASPHALT_DARK)
	c.fill_rect(Rect2i(4, 1, CAR_SIZE.x - 8, CAR_SIZE.y - 2), Pal.ASPHALT_DARK)
	return c
