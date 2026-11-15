extends RefCounted
@warning_ignore_start("integer_division")
## Pit stop na identidade HD (experimento): chão do box, equipe, pneus e poste, no
## acabamento das referências. Mesmo tamanho e mesmos pontos da arte original
## (pit_art.gd): o chão tem 704×112 com a parada em x = 150; a equipe tem as 9 poses na
## ordem de PitCrew.Pose, virada para o alto; o pneu solto e o poste trocam de arquivo sem
## mexer na cena. Só cores da paleta, pixels duros, luz do alto à esquerda.

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const GROUND_SIZE := Vector2i(704, 112)
const LANE_TOP := 12
const LANE_BOTTOM := 84
const CREW_TOP := 88
const STOP_X := 150
const SEED := 9107

## Macacão laranja (sombra funda, sombra, base, luz), capacete branco.
const SUIT: Array[int] = [Pal.MESA_DARK, Pal.MESA, Pal.ORANGE, Pal.YELLOW]
const HELMET: Array[int] = [Pal.GREY, Pal.GREY_LIGHT, Pal.WHITE]


# --- chão -------------------------------------------------------------------------------

static func ground() -> PixelCanvas:
	var c := PixelCanvas.new(GROUND_SIZE.x, GROUND_SIZE.y)
	var rng := PixelCanvas.seeded_rng(SEED)
	# pista principal (fora do box) e a linha branca do muro
	c.fill_rect(Rect2i(0, 0, GROUND_SIZE.x, 10), Pal.ASPHALT_DARK)
	for x in range(0, GROUND_SIZE.x, 24):
		c.hline(x, x + 11, 4, Pal.GREY)
	c.fill_rect(Rect2i(0, 10, GROUND_SIZE.x, 2), Pal.BONE)
	# asfalto do box em placas lisas de dois tons (sem grão), com emendas
	c.fill_rect(Rect2i(0, LANE_TOP, GROUND_SIZE.x, LANE_BOTTOM - LANE_TOP), Pal.ASPHALT)
	for x in range(0, GROUND_SIZE.x, 88):
		c.vline(x, LANE_TOP, LANE_BOTTOM - 1, Pal.ASPHALT_DARK)
	# manchas de óleo e marcas de pneu escuras perto da parada
	for k in 7:
		var ox := STOP_X + rng.randi_range(-40, 40)
		var oy := rng.randi_range(LANE_TOP + 16, LANE_BOTTOM - 16)
		c.fill_ellipse(ox, oy, rng.randf_range(3.0, 7.0), rng.randf_range(1.5, 3.0), Pal.ASPHALT_DARK)
	for row in [30, 66]:
		for x in range(STOP_X - 110, STOP_X - 10):
			if (x / 3) % 5 != 0:
				c.set_px(x, row, Pal.ASPHALT_DARK)
				c.set_px(x, row + 1, Pal.ASPHALT_DARK)
	# faixas amarelas tracejadas das bordas do box
	for y in [LANE_TOP + 3, LANE_BOTTOM - 4]:
		for x in range(0, GROUND_SIZE.x, 16):
			c.fill_rect(Rect2i(x, y, 10, 2), Pal.YELLOW)
			c.hline(x, x + 9, y + 2, Pal.YELLOW_DARK)
	# "PIT" e as setas, pintura gasta (sombra de 1 px)
	_paint_text(c, Vector2i(10, 38), "PIT", 3)
	for k in 3:
		_chevron(c, 64 + k * 10, 48, Pal.GREY_LIGHT)
	# colchetes do box ao redor da parada e o número
	var box := Rect2i(STOP_X - 52, LANE_TOP + 9, 106, 54)
	_brackets(c, box, Pal.BONE)
	_paint_text(c, Vector2i(box.end.x + 8, 38), "01", 3)
	# faixa zebrada de parada (amarelo e preto)
	for y in range(LANE_TOP, LANE_BOTTOM):
		for x in range(box.end.x + 44, box.end.x + 52):
			c.set_px(x, y, Pal.YELLOW if posmod(x + y, 8) < 4 else Pal.INK)
	# setas da saída, mais apagadas
	for x in range(box.end.x + 80, GROUND_SIZE.x - 20, 40):
		_chevron(c, x, 48, Pal.ASPHALT_LIGHT)
	_sidewalk(c)
	# objetos do box (vista de cima e um pouco de frente)
	_tire_stack(c, 20, 102)
	_tool_cabinet(c, Rect2i(STOP_X + 58, CREW_TOP + 3, 26, 18))
	_monitor_desk(c, Rect2i(STOP_X + 92, CREW_TOP + 5, 26, 16))
	_crate(c, Rect2i(STOP_X + 126, CREW_TOP + 6, 18, 14))
	_tire_stack(c, 282, 102)
	_tire_stack(c, 470, 102)
	_tire_stack(c, 660, 102)
	return c


static func _paint_text(c: PixelCanvas, at: Vector2i, text: String, scale: int) -> void:
	PixelFont.draw_text(c, at + Vector2i(1, 1), text, Pal.ASPHALT_DARK, PixelFont.HUD, scale, scale)
	PixelFont.draw_text(c, at, text, Pal.GREY_LIGHT, PixelFont.HUD, scale, scale)


## Seta "›" grossa pintada no chão, com sombra.
static func _chevron(c: PixelCanvas, x: int, mid: int, colour: int) -> void:
	for i in 11:
		c.fill_rect(Rect2i(x + i + 1, mid - 11 + i + 1, 4, 1), Pal.ASPHALT_DARK)
		c.fill_rect(Rect2i(x + i + 1, mid + 11 - i + 1, 4, 1), Pal.ASPHALT_DARK)
	for i in 11:
		c.fill_rect(Rect2i(x + i, mid - 11 + i, 4, 1), colour)
		c.fill_rect(Rect2i(x + i, mid + 11 - i, 4, 1), colour)


## Colchetes "[ ]" de 2 px nos cantos do retângulo.
static func _brackets(c: PixelCanvas, r: Rect2i, colour: int) -> void:
	var arm := 12
	for side in [r.position.x, r.end.x - 2]:
		c.fill_rect(Rect2i(side, r.position.y, 2, r.size.y), colour)
	for x0 in [r.position.x, r.end.x - arm]:
		c.fill_rect(Rect2i(x0, r.position.y, arm, 2), colour)
		c.fill_rect(Rect2i(x0, r.end.y - 2, arm, 2), colour)


## Meio-fio amarelo e preto e a calçada em ladrilhos com rejunte e brilho na borda de cima.
static func _sidewalk(c: PixelCanvas) -> void:
	c.fill_rect(Rect2i(0, LANE_BOTTOM, GROUND_SIZE.x, CREW_TOP - LANE_BOTTOM), Pal.INK)
	for x in range(0, GROUND_SIZE.x, 12):
		c.fill_rect(Rect2i(x, LANE_BOTTOM, 6, 3), Pal.YELLOW)
	c.fill_rect(Rect2i(0, CREW_TOP - 1, GROUND_SIZE.x, 1), Pal.GREY_DARK)
	for ty in range(CREW_TOP, GROUND_SIZE.y, 12):
		var off := 8 if (ty / 12) % 2 == 0 else 0
		for tx in range(-16 + off, GROUND_SIZE.x, 16):
			var r := Rect2i(tx, ty, 16, 12)
			c.fill_rect(r, Pal.GREY)
			c.hline(r.position.x, r.end.x - 1, r.position.y, Pal.GREY_DARK)
			c.vline(r.position.x, r.position.y, r.end.y - 1, Pal.GREY_DARK)
			c.hline(r.position.x + 1, r.end.x - 2, r.position.y + 1, Pal.GREY_LIGHT)


## Pilha de 3 pneus deitados (vista de cima e de frente): anéis com banda e aro.
static func _tire_stack(c: PixelCanvas, cx: int, base_y: int) -> void:
	for k in 3:
		var y := base_y - k * 4
		c.fill_ellipse(cx, y + 1, 11.5, 6.5, Pal.INK)
		c.fill_ellipse(cx, y, 10.5, 5.5, Pal.GREY_DARK)
		c.hline(cx - 8, cx + 6, y - 4, Pal.GREY)
		c.fill_ellipse(cx, y - 1, 5.0, 2.5, Pal.INK)
		c.hline(cx - 3, cx + 2, y - 2, Pal.GREY_DARK)


## Armário de ferramentas vermelho com gavetas, puxadores e tampo claro.
static func _tool_cabinet(c: PixelCanvas, r: Rect2i) -> void:
	c.fill_rect(r.grow(1), Pal.INK)
	c.fill_rect(r, Pal.RED)
	c.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 4), Pal.CAR_RED_LIGHT)
	c.hline(r.position.x, r.end.x - 1, r.position.y, Pal.CAR_RED_HI)
	c.vline(r.end.x - 1, r.position.y, r.end.y - 1, Pal.RED_DARK)
	for k in 3:
		var y := r.position.y + 6 + k * 4
		c.hline(r.position.x + 1, r.end.x - 2, y, Pal.RED_DARK)
		c.hline(r.position.x + r.size.x / 2 - 3, r.position.x + r.size.x / 2 + 2, y + 2, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(r.position.x + 3, r.position.y + 1, 7, 2), Pal.CAR_BLUE)


## Bancada cinza com monitor (tela azul acesa) e teclado.
static func _monitor_desk(c: PixelCanvas, r: Rect2i) -> void:
	c.fill_rect(r.grow(1), Pal.INK)
	c.fill_rect(r, Pal.GREY)
	c.hline(r.position.x, r.end.x - 1, r.position.y, Pal.GREY_LIGHT)
	var m := Rect2i(r.position.x + 5, r.position.y - 6, 16, 11)
	c.fill_rect(m.grow(1), Pal.INK)
	c.fill_rect(m, Pal.GREY_DARK)
	c.fill_rect(m.grow(-2), Pal.CAR_BLUE)
	c.hline(m.position.x + 3, m.end.x - 4, m.position.y + 3, Pal.CYAN)
	c.hline(m.position.x + 3, m.end.x - 7, m.position.y + 5, Pal.CAR_BLUE_LIGHT)
	c.fill_rect(Rect2i(r.position.x + 6, r.end.y - 5, 14, 3), Pal.GREY_DARK)


## Caixote de metal com reforços.
static func _crate(c: PixelCanvas, r: Rect2i) -> void:
	c.fill_rect(r.grow(1), Pal.INK)
	c.fill_rect(r, Pal.GREY)
	c.hline(r.position.x, r.end.x - 1, r.position.y, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(r.position.x, r.position.y + 1, r.size.x, 3), Pal.GREY_LIGHT)
	for x in [r.position.x + 4, r.end.x - 5]:
		c.vline(x, r.position.y + 4, r.end.y - 1, Pal.GREY_DARK)
	c.hline(r.position.x + 1, r.end.x - 2, r.end.y - 4, Pal.GREY_DARK)


# --- equipe -----------------------------------------------------------------------------

const CREW_FRAME := Vector2i(20, 24)
## Meio do corpo no quadro (a cena desloca o sprite para este ponto ficar na posição do
## mecânico; o espaço de cima é para a ferramenta/pneu nas mãos).
const CREW_BODY := Vector2i(10, 15)


## As 9 poses de PitCrew.Pose (parado, parafusadeira A/B, mangueira, carregando, andando
## A/B, carregando andando A/B), vista de cima, virada para o alto: capacete branco com viseira
## e brilho, ombros e braços do macacão com luz e sombra, luvas e botas escuras, ferramenta.
static func crew() -> PixelCanvas:
	var f := CREW_FRAME
	var sheet := PixelCanvas.new(f.x * 9, f.y)
	var poses := [
		{arms = "side", feet = 0, item = ""},
		{arms = "front", feet = 0, item = "gun", shake = 0},
		{arms = "front", feet = 0, item = "gun", shake = 1},
		{arms = "hose", feet = 0, item = "nozzle"},
		{arms = "front", feet = 0, item = "tire"},
		{arms = "swing", feet = 1, item = ""},
		{arms = "swing", feet = -1, item = ""},
		{arms = "front", feet = 1, item = "tire"},
		{arms = "front", feet = -1, item = "tire"},
	]
	for k in poses.size():
		sheet.blit(_mechanic(poses[k]), k * f.x, 0)
	return sheet


static func _mechanic(p: Dictionary) -> PixelCanvas:
	var c := PixelCanvas.new(CREW_FRAME.x, CREW_FRAME.y)
	var cx := CREW_BODY.x
	var cy := CREW_BODY.y
	# botas (embaixo de tudo): andando, um pé aparece à frente e o outro atrás do corpo
	var feet: int = p.feet
	for ft in [Vector2i(cx - 4, cy + 1 - feet * 4), Vector2i(cx + 2, cy + 1 + feet * 4)]:
		c.fill_rect(Rect2i(ft.x, ft.y, 2, 3), Pal.INK)
		c.set_px(ft.x, ft.y, Pal.GREY_DARK)
	# braços (por baixo dos ombros) e luvas
	var hands: Array[Vector2i] = []
	match p.arms:
		"side":
			hands = [Vector2i(cx - 8, cy), Vector2i(cx + 6, cy)]
			for h in hands:
				c.fill_rect(Rect2i(h.x, cy - 2, 2, 3), SUIT[1])
		"swing":
			var s: int = p.feet
			hands = [Vector2i(cx - 8, cy - 1 + s * 2), Vector2i(cx + 6, cy - 1 - s * 2)]
			for h in hands:
				c.fill_rect(Rect2i(h.x, mini(h.y, cy - 1), 2, absi(h.y - (cy - 1)) + 2), SUIT[1])
		"front", "hose":
			var spread := 3 if p.arms == "front" else 2
			hands = [Vector2i(cx - spread - 1, cy - 8), Vector2i(cx + spread, cy - 8)]
			for k in 2:
				var sx: int = cx - 6 if k == 0 else cx + 5
				for y in range(cy - 7, cy - 1):
					var t := float(cy - 1 - y) / 6.0
					var x := roundi(lerpf(sx, hands[k].x, t))
					c.set_px(x, y, SUIT[2 if k == 0 else 1])
					c.set_px(x + 1, y, SUIT[1 if k == 0 else 0])
	# ombros (elipse do macacão) com luz do alto à esquerda e costura escura no meio
	for y in range(cy - 4, cy + 4):
		for x in range(cx - 8, cx + 8):
			var d := Vector2((x + 0.5 - cx) / 7.0, (y + 0.5 - cy) / 3.3).length()
			if d > 1.0:
				continue
			var lit := -(x + 0.5 - cx) / 7.0 - (y + 0.5 - cy) / 3.3
			var tone := 2
			if lit < -0.75:
				tone = 0
			elif lit < -0.25:
				tone = 1
			elif lit > 0.55:
				tone = 3
			c.set_px(x, y, SUIT[tone])
	c.vline(cx, cy + 1, cy + 3, SUIT[0])
	for h in hands:
		c.fill_rect(Rect2i(h.x, h.y, 2, 2), Pal.INK)
		c.set_px(h.x, h.y, Pal.GREY_DARK)
	# ferramenta nas mãos
	match p.item:
		"gun":
			var sh: int = p.get("shake", 0)
			c.fill_rect(Rect2i(cx - 2 + sh, cy - 12, 4, 4), Pal.GREY)
			c.hline(cx - 2 + sh, cx + 1 + sh, cy - 12, Pal.GREY_LIGHT)
			c.vline(cx + sh, cy - 14, cy - 13, Pal.GREY_LIGHT)
			c.set_px(cx + 1 + sh, cy - 9, Pal.YELLOW)
		"nozzle":
			c.fill_rect(Rect2i(cx, cy - 13, 3, 5), Pal.GREY_DARK)
			c.vline(cx + 1, cy - 13, cy - 10, Pal.GREY_LIGHT)
			c.set_px(cx + 1, cy - 14, Pal.YELLOW)
		"tire":
			for y in range(cy - 15, cy - 7):
				for x in range(cx - 6, cx + 6):
					var d := Vector2((x + 0.5 - cx) / 5.8, (y + 0.5 - (cy - 11)) / 3.6).length()
					if d > 1.0:
						continue
					c.set_px(x, y, Pal.INK if d > 0.86 or d < 0.42 else (Pal.GREY_DARK if d > 0.55 else Pal.GREY))
	# capacete: branco, sombra na borda de baixo/direita, viseira escura na frente com brilho
	var hc := Vector2(cx, cy - 1.5)
	for y in range(cy - 6, cy + 3):
		for x in range(cx - 4, cx + 4):
			var d := Vector2(x + 0.5 - hc.x, y + 0.5 - hc.y).length() / 2.9
			if d > 1.0 and d < 1.42:
				c.set_px(x, y, Pal.INK)
	for y in range(cy - 5, cy + 2):
		for x in range(cx - 3, cx + 3):
			var d := Vector2(x + 0.5 - hc.x, y + 0.5 - hc.y).length() / 2.9
			if d > 1.0:
				continue
			var lit := -(x + 0.5 - hc.x) - (y + 0.5 - hc.y)
			c.set_px(x, y, HELMET[2 if lit > 0.0 else (1 if lit > -2.2 else 0)])
	c.hline(cx - 2, cx + 1, cy - 4, Pal.INK)
	c.set_px(cx - 1, cy - 4, Pal.GLASS_HI)
	c.outline(Pal.INK)
	return c


# --- objetos soltos ----------------------------------------------------------------------

## Pneu solto deitado (16×8): banda com blocos, flanco, aro com brilho; `studs` = cravos de
## metal na banda (gelo).
static func tire(studs: bool) -> PixelCanvas:
	var c := PixelCanvas.new(16, 8)
	for y in 8:
		for x in 16:
			var d := Vector2((x + 0.5 - 8.0) / 7.6, (y + 0.5 - 4.0) / 3.6).length()
			if d > 1.0:
				continue
			var col := Pal.GREY_DARK
			if d > 0.82:
				col = Pal.INK if (x / 2) % 2 == 0 else Pal.GREY_DARK
			elif d < 0.38:
				col = Pal.GREY_LIGHT if x < 8 else Pal.GREY
			elif d < 0.5:
				col = Pal.INK
			c.set_px(x, y, col)
	if studs:
		for k in 8:
			var a := TAU * k / 8.0
			c.set_px(roundi(8.0 + cos(a) * 6.6 - 0.5), roundi(4.0 + sin(a) * 3.0 - 0.5), Pal.WHITE)
	c.set_px(6, 3, Pal.WHITE)
	c.outline(Pal.INK)
	return c


## Poste de luz do box (16×34): base, coluna com brilho, braço e duas luminárias (`lamp`
## acende à noite pela troca de paleta).
static func lamp() -> PixelCanvas:
	var c := PixelCanvas.new(16, 34)
	c.fill_rect(Rect2i(5, 30, 6, 4), Pal.GREY_DARK)
	c.hline(5, 10, 30, Pal.GREY)
	c.fill_rect(Rect2i(7, 6, 2, 24), Pal.GREY)
	c.vline(7, 6, 29, Pal.GREY_LIGHT)
	c.fill_rect(Rect2i(2, 4, 12, 2), Pal.GREY)
	c.hline(2, 13, 4, Pal.GREY_LIGHT)
	for x0 in [1, 10]:
		c.fill_rect(Rect2i(x0, 6, 5, 4), Pal.GREY_DARK)
		c.fill_rect(Rect2i(x0 + 1, 7, 3, 2), Pal.LAMP)
	c.outline(Pal.INK)
	return c
