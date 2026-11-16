extends RefCounted
@warning_ignore_start("integer_division")
## Objetos de beira de pista do deserto. Luz vindo do alto à esquerda, contorno de 1 px
## em INK, base no centro do pé da imagem (ver assets/sprites/README.md).
## Determinístico: aleatoriedade só por RNG com semente.
##
## Os sprites são desenhados com amostragem nearest em escalas não inteiras; traços que
## carregam significado (chevrons, letras) têm pelo menos 2–3 px.

const Pal := preload("res://scripts/art/top_racer_palette.gd")


# --- materiais (regras da skill pixel-art-studio: luz de cima à esquerda, rampas com giro
# de matiz — a sombra puxa para o frio, a luz para o quente —, bisel nas bordas de
# placas e metal, oclusão (AO) nos encaixes, nenhum pixel solto) --------------------

## Metal pintado (postes, molduras): luz, corpo, sombra, oclusão.
const METAL: Array[int] = [Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.ASPHALT_DARK]
## Madeira: luz, corpo, sombra, veio.
const WOOD: Array[int] = [Pal.BROWN_LIGHT, Pal.BROWN, Pal.BROWN_DARK, Pal.BROWN_DARK]
## Cacto: brilho (amarelado), luz, corpo, sombra (azulada).
const CACTUS: Array[int] = [Pal.GREEN_HI, Pal.GREEN_LIGHT, Pal.GREEN, Pal.GREEN_DARK]


## Coluna cilíndrica de `ramp.size()` px de largura (uma cor por coluna, da luz à sombra),
## de y0 a y1.
static func _cylinder(canvas: PixelCanvas, x: int, y0: int, y1: int, ramp: Array[int]) -> void:
	for i: int in ramp.size():
		canvas.vline(x + i, y0, y1, ramp[i])


## Placa com bisel: borda INK, linha de cima e coluna da esquerda na luz, de baixo e da
## direita na sombra (a chapa tem espessura e pega o sol de cima à esquerda).
static func _bevel_board(canvas: PixelCanvas, board: Rect2i, body: int, light: int, shade: int) -> void:
	canvas.fill_rect(board, body)
	var inner := board.grow(-1)
	canvas.hline(inner.position.x, inner.end.x - 1, inner.position.y, light)
	canvas.vline(inner.position.x, inner.position.y, inner.end.y - 1, light)
	canvas.hline(inner.position.x + 1, inner.end.x - 1, inner.end.y - 1, shade)
	canvas.vline(inner.end.x - 1, inner.position.y + 1, inner.end.y - 1, shade)
	canvas.frame_rect(board, Pal.INK)


## Texto com sombra projetada (1 px para baixo e para a direita, na cor `shadow`).
static func _shadowed_text(canvas: PixelCanvas, at: Vector2i, text: String, colour: int, shadow: int,
		scale: int, gap: int) -> void:
	PixelFont.draw_text(canvas, at + Vector2i(1, 1), text, shadow, PixelFont.HUD, scale, gap)
	PixelFont.draw_text(canvas, at, text, colour, PixelFont.HUD, scale, gap)


# --- cactos ------------------------------------------------------------------

## 24×48 cacto alto de dois braços (saguaro), com duas flores no topo.
static func saguaro(_rng_seed: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(24, 48)
	_pillar(canvas, 9, 3, 6, 47)
	_arm(canvas, 9, 28, 3, 14, -1)
	_arm(canvas, 14, 22, 3, 10, 1)
	# flores brancas de miolo amarelo no alto do tronco
	canvas.hline(10, 11, 3, Pal.WHITE)
	canvas.set_px(11, 2, Pal.YELLOW)
	canvas.hline(12, 13, 3, Pal.BONE)
	canvas.outline(Pal.INK)
	return canvas


## 16×28 cacto baixo de um braço.
static func cactus_small(_rng_seed: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 28)
	_pillar(canvas, 5, 4, 5, 27)
	_arm(canvas, 10, 16, 3, 8, 1)
	canvas.outline(Pal.INK)
	return canvas


## 16×14 cacto-barril: gomos curvos que seguem a forma, luz à esquerda, espinhos
## amarelados nas cristas e flor amarela no topo.
static func cactus_barrel() -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 14)
	for y: int in range(2, 14):
		var t: float = (y - 7.5) / 6.5
		var half: int = roundi(6.5 * sqrt(maxf(0.0, 1.0 - t * t * 0.55)))
		for x: int in range(8 - half, 8 + half):
			# posição na volta do barril (0 = borda esquerda, 1 = direita)
			var u: float = (x - (8 - half) + 0.5) / (2.0 * half)
			var light: int = 1 if u < 0.3 else (2 if u < 0.7 else 3)
			if y <= 3:
				light = maxi(0, light - 1) # o topo pega o sol
			# gomo: a crista é um tom mais clara, o vale um mais escuro
			var rib: float = fposmod(u * 6.0, 1.0)
			if rib < 0.34:
				light = maxi(0, light - 1)
			elif rib > 0.75:
				light = mini(3, light + 1)
			canvas.set_px(x, y, CACTUS[light])
	# sombra de contato no chão
	canvas.hline(3, 12, 13, Pal.GREEN_DARK)
	# espinhos nas cristas da frente (pares, nada solto)
	for x: int in [5, 8, 11]:
		canvas.vline(x, 6, 7, Pal.SAND_LIGHT)
		canvas.vline(x, 10, 11, Pal.SAND_DARK)
	# flor
	canvas.fill_rect(Rect2i(6, 0, 4, 2), Pal.YELLOW)
	canvas.hline(7, 8, 1, Pal.ORANGE)
	canvas.set_px(6, 0, Pal.SUN)
	canvas.outline(Pal.INK)
	return canvas


## Tronco com gomos: rampa de luz da esquerda para a direita, cristas um tom mais claras
## e vales um mais escuros, topo em cúpula pegando o sol, base com sombra de contato.
static func _pillar(canvas: PixelCanvas, x: int, top: int, w: int, bottom: int) -> void:
	for y: int in range(top, bottom + 1):
		var inset: int = 1 if y == top else 0
		for dx: int in range(inset, w - inset):
			var u: float = (dx + 0.5) / w
			var light: int = 1 if u < 0.34 else (2 if u < 0.7 else 3)
			if dx % 2 == 0:
				light -= 1 # crista
			elif w > 3:
				light += 1 # vale
			if y <= top + 1:
				light -= 1 # cúpula ao sol
			if y >= bottom - 1:
				light += 1 # oclusão no pé
			canvas.set_px(x + dx, y, CACTUS[clampi(light, 0, 3)])


## Braço que sai do tronco em `x0` na altura `y`, vai `reach` px para o lado `dir` e sobe
## até `top` (largura `w`). O cotovelo tem luz em cima e sombra embaixo; onde encosta
## no tronco, oclusão.
static func _arm(canvas: PixelCanvas, x0: int, y: int, w: int, top: int, dir: int) -> void:
	var reach: int = 5
	for i: int in reach:
		var x: int = x0 + dir * (i + 1) - (1 if dir < 0 else 0)
		for dy: int in w:
			var c: int = Pal.GREEN
			if dy == 0:
				c = Pal.GREEN_DARK
			elif dy == w - 1:
				c = Pal.GREEN_LIGHT
			canvas.set_px(x, y - dy, c)
	var arm_x: int = x0 + dir * reach - (w - 1 if dir < 0 else 0)
	if dir > 0:
		arm_x = x0 + reach - 1
	_pillar(canvas, arm_x, top, w, y)
	# oclusão no encaixe com o tronco (embaixo do braço)
	var joint: int = x0 if dir < 0 else x0 - 1
	canvas.vline(joint, y + 1, y + 2, Pal.GREEN_DARK)


# --- arbusto, postes -----------------------------------------------------------

## 24×16 arbusto seco (creosoto): galhos marrons saindo do pé e tufos de folhas oliva,
## claros em cima à esquerda e escuros embaixo à direita; sombra de contato no chão.
static func bush(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(24, 16)
	var tips: Array[Vector2i] = []
	for i: int in 13:
		var a: float = lerpf(PI * 1.06, PI * 1.94, (i + rng.randf_range(-0.35, 0.35)) / 12.0)
		var length: float = rng.randf_range(6.0, 10.0)
		var last := Vector2i(12, 14)
		for s: int in roundi(length):
			var p := Vector2i(roundi(12.0 + cos(a) * s * 1.25), roundi(14.0 + sin(a) * s * 0.8))
			canvas.set_px(p.x, p.y, Pal.BROWN if s < 3 else Pal.BROWN_LIGHT)
			last = p
			if s == roundi(length * 0.6):
				tips.append(p)
		tips.append(last)
	# tufos de folhas miúdas nas pontas e no meio dos galhos
	for t: Vector2i in tips:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if absi(dx) + absi(dy) > 1 and rng.randf() < 0.5:
					continue
				var c: int = Pal.OLIVE
				if dx + dy <= -2:
					c = Pal.OLIVE_LIGHT
				elif dx + dy >= 2:
					c = Pal.GREEN_DARK
				canvas.set_px(t.x + dx, t.y + dy, c)
	canvas.hline(8, 16, 15, Pal.BROWN_DARK)
	canvas.hline(10, 14, 14, Pal.BROWN)
	canvas.outline(Pal.INK)
	return canvas


## 16×64 poste de telégrafo de madeira: tronco cilíndrico com veios, travessa com bisel,
## mão-francesa e isoladores de vidro verde.
static func pole() -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 64)
	_cylinder(canvas, 7, 4, 63, [WOOD[0], WOOD[1], WOOD[2]])
	# veios: riscos de 3 px no meio e na sombra, desencontrados
	for y: int in range(12, 60, 7):
		canvas.vline(8, y, y + 2, WOOD[3])
		canvas.vline(9, y + 3, y + 5, Pal.BROWN)
	# topo arredondado e oclusão sob a travessa
	canvas.hline(7, 8, 3, WOOD[0])
	canvas.vline(9, 10, 11, WOOD[3])
	# travessa
	canvas.hline(1, 14, 8, WOOD[0])
	canvas.hline(1, 14, 9, WOOD[2])
	canvas.set_px(1, 9, WOOD[1])
	# mãos-francesas (do poste à travessa)
	canvas.set_px(6, 10, WOOD[1])
	canvas.set_px(5, 10, WOOD[2])
	canvas.set_px(10, 10, WOOD[2])
	canvas.set_px(11, 10, WOOD[2])
	# isoladores de vidro: 2×2, luz em cima
	for x: int in [2, 4, 11, 13]:
		canvas.set_px(x, 6, Pal.SNOW_SHADE)
		canvas.set_px(x, 7, Pal.FROST_GREEN)
	canvas.outline(Pal.INK)
	return canvas


## 24×64 poste de luz: coluna de metal cilíndrica com brilho especular, braço curvo para
## a esquerda (a pista), luminária com bisel e base com flange.
## A lâmpada usa a cor LAMP: o clima a deixa apagada de dia e acesa à noite.
## `facing` +1 (pistas/07, poste à esquerda da pista): o braço e a luminária apontam para a
## direita (para a pista); a luz do sol continua vindo da esquerda (coluna e base repintadas).
static func street_lamp(facing: int = -1) -> PixelCanvas:
	if facing > 0:
		return _street_lamp_right()
	return _street_lamp_left()


## O poste espelhado, com a luz de cima à esquerda refeita na coluna, na base e na luminária.
static func _street_lamp_right() -> PixelCanvas:
	var canvas := _street_lamp_left().mirrored()
	# coluna: x 17–19 vira 4–6; luz à esquerda de novo
	_cylinder(canvas, 4, 8, 58, [METAL[0], METAL[1], METAL[2]])
	canvas.vline(4, 20, 24, Pal.WHITE)
	canvas.set_px(6, 7, METAL[0])
	canvas.set_px(5, 7, METAL[1])
	canvas.set_px(7, 6, METAL[0])
	# base com flange (x 2–8): topo ao sol, lateral da sombra à direita
	canvas.fill_rect(Rect2i(2, 59, 7, 4), METAL[1])
	canvas.hline(2, 8, 59, METAL[0])
	canvas.vline(8, 60, 62, METAL[2])
	canvas.hline(2, 8, 63, METAL[3])
	# luminária (x 14–22): bisel claro à esquerda e em cima, sombra embaixo e à direita
	canvas.hline(14, 21, 3, METAL[0])
	canvas.set_px(14, 4, METAL[0])
	canvas.set_px(22, 4, METAL[1])
	return canvas


static func _street_lamp_left() -> PixelCanvas:
	var canvas := PixelCanvas.new(24, 64)
	_cylinder(canvas, 17, 8, 63, [METAL[0], METAL[1], METAL[2]])
	# brilho especular do metal (2 px, não solto: encostado na luz)
	canvas.vline(17, 20, 24, Pal.WHITE)
	# curva do braço
	canvas.set_px(17, 7, METAL[0])
	canvas.set_px(18, 7, METAL[1])
	canvas.set_px(16, 6, METAL[0])
	# braço
	canvas.hline(8, 16, 5, METAL[0])
	canvas.hline(8, 17, 6, METAL[2])
	# luminária: carcaça com bisel e lente LAMP embaixo
	canvas.fill_rect(Rect2i(1, 3, 9, 3), METAL[1])
	canvas.hline(2, 9, 3, METAL[0])
	canvas.set_px(1, 4, METAL[0])
	canvas.hline(2, 9, 5, METAL[2])
	canvas.fill_rect(Rect2i(2, 6, 7, 2), Pal.LAMP)
	# base com flange e oclusão no chão
	canvas.fill_rect(Rect2i(15, 59, 7, 5), METAL[1])
	canvas.hline(15, 21, 59, METAL[0])
	canvas.vline(21, 60, 63, METAL[2])
	canvas.hline(15, 21, 63, METAL[3])
	canvas.outline(Pal.INK)
	return canvas


# --- placas e outdoors ---------------------------------------------------------------

## 32×40 placa de curva: chapa amarela com bisel, 2 chevrons pretos de 3 px com sombra
## projetada na chapa, dois postes cilíndricos. `direction` +1 aponta para a direita, -1
## para a esquerda.
static func curve_sign(direction: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 40)
	_posts(canvas, [6, 22], 22, 39)
	var board := Rect2i(1, 2, 30, 20)
	_bevel_board(canvas, board, Pal.YELLOW, Pal.SUN, Pal.YELLOW_DARK)
	# espessura da chapa embaixo
	canvas.hline(board.position.x + 1, board.end.x - 2, board.end.y, Pal.YELLOW_DARK)
	var y0: int = board.position.y + 4
	var y1: int = board.end.y - 5
	var mid: int = (y0 + y1) / 2
	for n: int in 2:
		var tip: int = board.position.x + 6 + n * 10
		for y: int in range(y0, y1 + 1):
			var dy: int = absi(y - mid)
			# para a direita, só os chevrons espelham (a luz continua vindo da esquerda)
			var x0: int = tip + dy if direction < 0 else canvas.width - 1 - (tip + dy + 3)
			canvas.hline(x0, x0 + 3, y, Pal.INK)
	# sombra dos chevrons na chapa (1 px para baixo e para a direita)
	var ink_px: Array[Vector2i] = []
	for y: int in range(y0, y1 + 1):
		for x: int in range(board.position.x + 2, board.end.x - 2):
			if canvas.get_px(x, y) == Pal.INK:
				ink_px.append(Vector2i(x, y))
	for p: Vector2i in ink_px:
		if canvas.get_px(p.x + 1, p.y + 1) == Pal.YELLOW:
			canvas.set_px(p.x + 1, p.y + 1, Pal.YELLOW_DARK)
	# parafusos
	for x: int in [7, 23]:
		canvas.set_px(x, board.position.y + 2, Pal.GREY_LIGHT)
		canvas.set_px(x, board.end.y - 3, Pal.GREY)
	canvas.outline(Pal.INK)
	return canvas


## 48×44 placa do pit: "PIT" branco com sombra numa chapa vermelha com bisel e seta para a
## direita.
static func pit_sign() -> PixelCanvas:
	var canvas := PixelCanvas.new(48, 44)
	_posts(canvas, [9, 35], 28, 43)
	var board := Rect2i(1, 2, 46, 26)
	_bevel_board(canvas, board, Pal.RED, Pal.CAR_RED_LIGHT, Pal.RED_DARK)
	var text_w: int = PixelFont.text_width("PIT", PixelFont.HUD, 2, 2)
	_shadowed_text(canvas, Vector2i(24 - text_w / 2, 4), "PIT", Pal.WHITE, Pal.RED_DARK, 2, 2)
	# seta com sombra
	for pass_i: int in 2:
		var o: int = 1 - pass_i
		var c: int = Pal.RED_DARK if pass_i == 0 else Pal.WHITE
		canvas.fill_rect(Rect2i(12 + o, 21 + o, 18, 2), c)
		for i: int in 4:
			canvas.vline(30 + i + o, 18 + i + o, 25 - i + o, c)
	canvas.outline(Pal.INK)
	return canvas


## Tons de cada fundo de outdoor: [luz, sombra].
const BOARD_TONES: Dictionary[int, Array] = {
	Pal.RED: [Pal.CAR_RED_LIGHT, Pal.RED_DARK],
	Pal.MAGENTA: [Pal.CAR_PURPLE_LIGHT, Pal.CAR_PURPLE_DARK],
	Pal.CYAN: [Pal.SKY_HAZE, Pal.SKY_MID],
}


## 64×48 outdoor: painel com moldura de metal em bisel, emendas das folhas do cartaz, texto
## com sombra projetada (marcas inventadas), passarela com 3 refletores (lente LAMP: acesos
## à noite, apagados de dia) e dois postes cilíndricos com travessa.
static func billboard(top_line: String, bottom_line: String, background: int, ink: int, accent: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(64, 48)
	var tones: Array = BOARD_TONES.get(background, [background, background])
	_posts(canvas, [13, 47], 34, 47)
	# travessa entre os postes
	canvas.hline(15, 46, 39, METAL[0])
	canvas.hline(15, 46, 40, METAL[2])
	# passarela com refletores
	canvas.hline(3, 60, 32, METAL[0])
	canvas.hline(3, 60, 33, METAL[2])
	for x: int in [10, 30, 50]:
		canvas.hline(x, x + 3, 32, Pal.LAMP)
		canvas.hline(x, x + 3, 33, METAL[1])
	# painel
	var board := Rect2i(1, 1, 62, 31)
	_bevel_board(canvas, board, METAL[1], METAL[0], METAL[2])
	var panel := board.grow(-2)
	canvas.fill_rect(panel, background)
	# luz do sol na faixa de cima do painel e emendas das folhas do cartaz
	canvas.hline(panel.position.x, panel.end.x - 1, panel.position.y, tones[0])
	for x: int in [panel.position.x + 19, panel.position.x + 39]:
		canvas.vline(x, panel.position.y + 1, panel.end.y - 1, tones[1])
	canvas.fill_rect(Rect2i(panel.position.x, panel.position.y + 1, panel.size.x, 1), accent)
	canvas.fill_rect(Rect2i(panel.position.x, panel.end.y - 2, panel.size.x, 2), accent)
	var w1: int = PixelFont.text_width(top_line, PixelFont.HUD, 2, 1)
	_shadowed_text(canvas, Vector2i(32 - w1 / 2, 6), top_line, ink, tones[1], 2, 1)
	var w2: int = PixelFont.text_width(bottom_line, PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(32 - w2 / 2, 21), bottom_line, accent if accent != background else ink, PixelFont.HUD, 1, 1)
	canvas.outline(Pal.INK)
	return canvas


## Postes cilíndricos de metal (luz, corpo, sombra) da linha y0 à y1, com oclusão logo
## abaixo da placa.
static func _posts(canvas: PixelCanvas, columns: Array[int], y0: int, y1: int) -> void:
	for x: int in columns:
		_cylinder(canvas, x, y0, y1, [METAL[0], METAL[1], METAL[2]])
		canvas.hline(x, x + 2, y0, METAL[3])


## 20×8 pedrinhas do chão do deserto (não sólidas): cinco seixos encostados uns nos
## outros, cada um com luz em cima à esquerda, corpo e sombra embaixo à direita.
static func pebbles() -> PixelCanvas:
	var canvas := PixelCanvas.new(20, 8)
	var stones: Array[Vector4] = [ # centro x, centro y, raio x, raio y
		Vector4(4.5, 5.0, 3.2, 2.2), Vector4(9.0, 5.6, 2.4, 1.6), Vector4(12.5, 4.6, 3.4, 2.6),
		Vector4(16.4, 5.8, 2.2, 1.5), Vector4(7.0, 3.2, 1.8, 1.4),
	]
	for st: Vector4 in stones:
		for y: int in range(floori(st.y - st.w), ceili(st.y + st.w) + 1):
			for x: int in range(floori(st.x - st.z), ceili(st.x + st.z) + 1):
				var u: float = (x + 0.5 - st.x) / st.z
				var v: float = (y + 0.5 - st.y) / st.w
				if u * u + v * v > 1.0:
					continue
				var c: int = Pal.MESA
				if u + v < -0.6:
					c = Pal.MESA_LIGHT
				elif u + v > 0.55:
					c = Pal.MESA_DARK
				canvas.set_px(x, y, c)
	canvas.hline(1, 18, 7, Pal.MESA_SHADOW) # sombra de contato
	canvas.outline(Pal.INK)
	return canvas


## 14×10 tufo de capim seco (não sólido): folhas finas saindo do pé em leque, palha clara
## ao sol e oliva na sombra.
static func dry_grass() -> PixelCanvas:
	var canvas := PixelCanvas.new(14, 10)
	var blades: Array[Vector2] = [ # ângulo (graus a partir da vertical), comprimento
		Vector2(-55, 6), Vector2(-35, 7), Vector2(-15, 8), Vector2(0, 7), Vector2(18, 8),
		Vector2(38, 6), Vector2(58, 5),
	]
	for k: int in blades.size():
		var a: float = deg_to_rad(blades[k].x)
		for step: int in roundi(blades[k].y):
			var x: int = roundi(7.0 + sin(a) * step)
			var y: int = roundi(8.0 - cos(a) * step)
			var c: int = Pal.SAND_LIGHT if blades[k].x < 0 else (Pal.OLIVE_LIGHT if k % 2 == 0 else Pal.OLIVE)
			if step < 2:
				c = Pal.OLIVE
			canvas.set_px(x, y, c)
	canvas.hline(5, 9, 8, Pal.OLIVE)
	canvas.hline(4, 10, 9, Pal.BROWN_DARK)
	canvas.outline(Pal.INK)
	return canvas


## 16×16 palha seca (tumbleweed), um quadro da rotação (0–3): anéis de galhos oliva e
## marrons em volta de um miolo escuro, contorno fino.
static func tumbleweed(frame: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 16)
	var a0: float = frame * PI / 8.0
	# anéis de galhos contínuos (arcos com folga), claros do lado da luz
	for ring: int in 3:
		var r: float = 6.0 - ring * 1.8
		var steps: int = roundi(TAU * r * 1.4)
		for k: int in steps:
			var a: float = a0 * (1.0 + ring * 0.5) + TAU * k / steps + ring * 0.7
			if fposmod(a + ring, TAU / 3.0) < 0.35:
				continue # vãos entre os galhos
			var x: int = roundi(8.0 + cos(a) * r - 0.5)
			var y: int = roundi(8.0 + sin(a) * r - 0.5)
			var lit: bool = cos(a) + sin(a) < -0.3
			canvas.set_px(x, y, Pal.SAND_LIGHT if lit else (Pal.BROWN_LIGHT if ring == 0 else Pal.OLIVE))
	# miolo e raios que amarram os anéis (uma peça só)
	canvas.fill_rect(Rect2i(7, 7, 2, 2), Pal.BROWN)
	for k: int in 4:
		var a: float = a0 * 2.0 + TAU * k / 4.0
		for t: int in range(1, 6):
			canvas.set_px(roundi(8.0 + cos(a) * t - 0.5), roundi(8.0 + sin(a) * t - 0.5), Pal.BROWN)
	canvas.outline(Pal.INK)
	return canvas


# --- pedra e rocha grande (portado do pintor de rocha do scanline-racer) ------------

## Tons da rocha, da sombra à luz: o pintor escolhe um índice por faceta.
const ROCK_TONES: Array[int] = [Pal.MESA_SHADOW, Pal.MESA_DARK, Pal.MESA, Pal.MESA_LIGHT, Pal.SAND_LIGHT]


## Outline of a rock: facet edges, the top row of every column and the facet
## each column belongs to.
class RockShape:
	var edges: Array[float] = [] # facet boundaries in x; facet k spans edges[k]..edges[k + 1]
	var heights: Array[float] = [] # rock height at each edge
	var top: PackedInt32Array # first opaque row per column
	var facet: PackedInt32Array # facet index per column

	func facet_count() -> int:
		return edges.size() - 1


## Sandstone cliff / rock lit from the upper left: sunlit top edge, irregular
## facets separated by cracks, sedimentary strata, darker shadow side on the right.
## size = canvas, rock fills it bottom-up; `peak` is the tallest point (rows).
static func rock(rng_seed: int, size: Vector2i, peak: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(size.x, size.y)
	var shape: RockShape = _rock_shape(rng, size, peak)
	var tones: Array[int] = []
	var shifts: Array[int] = []
	_facet_tones(rng, shape, size.x, tones, shifts)
	var strata: Array[int] = _strata_rows(rng, size.y, peak)
	_fill_rock(canvas, shape, tones, shifts, strata)
	_rock_cracks(canvas, rng, shape)
	canvas.outline(Pal.INK)
	return canvas


## Facet edges at irregular spacing, edge heights shaped like a plateau
## (steep sides, flat-ish top), and the resulting skyline per column.
static func _rock_shape(rng: RandomNumberGenerator, size: Vector2i, peak: int) -> RockShape:
	const MARGIN: int = 1
	var shape := RockShape.new()
	var last_x: float = float(size.x - 1 - MARGIN)
	shape.edges.append(float(MARGIN))
	while shape.edges[-1] < last_x:
		shape.edges.append(minf(shape.edges[-1] + rng.randf_range(float(size.x) / 14.0, float(size.x) / 6.0), last_x))
	var n: int = shape.facet_count()
	if shape.edges[n] - shape.edges[n - 1] < 3.0: # merge a sliver at the right end
		shape.edges.remove_at(n - 1)
		n -= 1
	for i: int in n + 1:
		var u: float = (shape.edges[i] - float(MARGIN)) / float(size.x - 1 - 2 * MARGIN)
		var plateau: float = clampf(sin(u * PI) * 1.7, 0.0, 1.0)
		var height: float = float(peak) * (0.3 + 0.7 * plateau) * rng.randf_range(0.8, 1.0)
		if i == 0 or i == n:
			height = float(peak) * rng.randf_range(0.15, 0.3)
		shape.heights.append(height)
	shape.top.resize(size.x)
	shape.top.fill(size.y)
	shape.facet.resize(size.x)
	for x: int in range(MARGIN, size.x - MARGIN):
		var k: int = 0
		while k < n - 1 and float(x) + 0.5 > shape.edges[k + 1]:
			k += 1
		var u: float = clampf((float(x) + 0.5 - shape.edges[k]) / (shape.edges[k + 1] - shape.edges[k]), 0.0, 1.0)
		shape.top[x] = size.y - 1 - roundi(lerpf(shape.heights[k], shape.heights[k + 1], u))
		shape.facet[x] = k
	return shape


## Per-facet tone (index into ROCK_TONES) and strata offset. Faces whose top
## rises to the right turn toward the light; the right side is in shadow.
static func _facet_tones(rng: RandomNumberGenerator, shape: RockShape, width: int,
		tones: Array[int], shifts: Array[int]) -> void:
	for k: int in shape.facet_count():
		var slope: float = shape.heights[k + 1] - shape.heights[k]
		var tone: int = 2
		if slope > 2.0:
			tone = 3
		elif slope < -2.0:
			tone = 1
		if rng.randf() < 0.3:
			tone += 1 if tone < 3 else -1
		var mid: float = (shape.edges[k] + shape.edges[k + 1]) * 0.5
		if mid > float(width) * 0.72:
			tone -= 1 # shadow side
		tones.append(clampi(tone, 1, 3))
		shifts.append(rng.randi_range(-1, 1))


## Rows of the sedimentary strata lines, from the bottom up to the peak.
static func _strata_rows(rng: RandomNumberGenerator, height: int, peak: int) -> Array[int]:
	var strata: Array[int] = []
	var y: int = height - 4
	while y > height - peak:
		strata.append(y)
		y -= rng.randi_range(4, 7)
	return strata


static func _fill_rock(canvas: PixelCanvas, shape: RockShape, tones: Array[int], shifts: Array[int],
		strata: Array[int]) -> void:
	var height: int = canvas.height
	for x: int in range(1, canvas.width - 1):
		var k: int = shape.facet[x]
		var pos: int = x - ceili(shape.edges[k] - 0.5) # column inside the facet
		var tone: int = tones[k]
		for y: int in range(shape.top[x], height):
			var depth: int = y - shape.top[x]
			var band: int = 0
			for stratum: int in strata:
				if y < stratum + shifts[k]:
					band += 1
			# camadas alternadas: a de baixo um tom mais escura, sem pontilhado (a skill
			# pixel-art-studio: pontilhado em superfície lisa vira granulado)
			var c: int = ROCK_TONES[tone] if band % 2 == 0 else ROCK_TONES[maxi(1, tone - 1)]
			if pos == 1 and tone < 4:
				c = ROCK_TONES[tone + 1] # lit left edge of the facet
			for stratum: int in strata:
				if depth > 2 and (x * 3 + stratum) % 11 != 0:
					if y == stratum + shifts[k]:
						c = ROCK_TONES[maxi(0, tone - 1)] # sombra sob o ressalto
					elif y == stratum + shifts[k] - 1:
						c = ROCK_TONES[mini(4, tone + 1)] # ressalto ao sol
			if depth == 0:
				c = Pal.SAND_LIGHT if tone >= 2 else Pal.MESA_LIGHT
			elif depth == 1:
				c = ROCK_TONES[mini(4, tone + 1)]
			if y >= height - 2:
				c = Pal.MESA_SHADOW if y == height - 1 else Pal.MESA_DARK # oclusão no chão
			canvas.set_px(x, y, c)


## Dark cracks down the first column of every facet but the first.
static func _rock_cracks(canvas: PixelCanvas, rng: RandomNumberGenerator, shape: RockShape) -> void:
	for x: int in range(2, canvas.width - 1):
		if x != ceili(shape.edges[shape.facet[x]] - 0.5):
			continue
		# rachadura contínua que às vezes pula uma coluna (nunca um pixel solto)
		var cx: int = x
		for y: int in range(shape.top[x] + 2, canvas.height - 2):
			if rng.randf() < 0.12 and cx + 1 < canvas.width - 1 and canvas.get_px(cx + 1, y) != PixelCanvas.TRANSPARENT:
				canvas.set_px(cx, y, Pal.MESA_SHADOW)
				cx += 1
			canvas.set_px(cx, y, Pal.MESA_SHADOW)


## 16×16 tufo de neve rolando (gelo), um quadro da rotação (0–3): bola de neve com
## sombra azulada embaixo e cristais brilhando, contorno fino.
static func snow_roller(frame: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 16)
	canvas.fill_ellipse(8.0, 8.5, 6.2, 5.8, Pal.SNOW_SHADE)
	canvas.fill_ellipse(7.2, 7.4, 5.0, 4.4, Pal.WHITE)
	var a0: float = frame * PI / 4.0
	for k: int in 5:
		var a: float = a0 + TAU * k / 5.0
		var x: int = roundi(8.0 + cos(a) * 3.6 - 0.5)
		var y: int = roundi(8.5 + sin(a) * 3.2 - 0.5)
		canvas.set_px(x, y, Pal.SNOW_SHADE if k % 2 == 0 else Pal.CLOUD_SHADE)
	canvas.set_px(5 + frame % 2, 5, Pal.WHITE)
	canvas.outline(Pal.INK)
	return canvas


## Folha de impacto em 4 quadros de 7×4 (lado a lado): gota batendo e coroa abrindo.
## `body`/`rim` = cores da água ou da neve.
## Respingo de gota de chuva em 6 quadros lado a lado (pistas/03), no tamanho dele (sem
## escala): gota caindo → batida → coroa subindo dos dois lados → coroa aberta com gotas
## no alto → anel no chão (borda de trás na luz) → anel se desfazendo. `near` = 11×8 (metade
## de baixo da tela), senão 7×5 (perto do horizonte). Gotas sempre em pares (sem pixel solto
## no miolo); luz em cima (borda `rim`), corpo `body`.
static func rain_splash_sheet(near: bool, body: int, rim: int) -> PixelCanvas:
	var fw := 11 if near else 7
	var fh := 8 if near else 5
	var c := PixelCanvas.new(fw * 6, fh)
	var g := fh - 1
	var m := fw / 2
	var frames: Array = []
	if near:
		frames = [
			# gota caindo, cabeça embaixo, chão ainda vazio
			[[m, g - 4, body], [m, g - 3, body], [m, g - 2, rim]],
			# batida: o chão acende e duas gotinhas saltam
			[[m - 1, g, body], [m, g, rim], [m + 1, g, body], [m - 1, g - 1, rim], [m + 1, g - 1, rim]],
			# coroa subindo: paredes dos dois lados, miolo do chão vazio (coroa, não copo)
			[[m - 2, g, body], [m + 2, g, body], [m - 3, g - 1, body], [m + 3, g - 1, body],
				[m - 2, g - 1, rim], [m + 2, g - 1, rim], [m - 3, g - 2, rim], [m + 3, g - 2, rim]],
			# coroa aberta: pontas altas presas à base e o jato de rebote no meio
			[[m - 3, g, body], [m + 3, g, body], [m - 3, g - 1, body], [m + 3, g - 1, body],
				[m - 4, g - 2, body], [m + 4, g - 2, body], [m - 4, g - 3, body], [m + 4, g - 3, body],
				[m - 4, g - 4, rim], [m + 4, g - 4, rim], [m, g - 4, rim], [m, g - 3, body]],
			# anel: arco de longe no corpo, arco de perto aceso no chão, laterais
			[[m - 2, g - 1, body], [m - 1, g - 1, body], [m, g - 1, body], [m + 1, g - 1, body], [m + 2, g - 1, body],
				[m - 4, g, body], [m - 3, g, body], [m - 2, g, rim], [m - 1, g, rim], [m, g, rim],
				[m + 1, g, rim], [m + 2, g, rim], [m + 3, g, body], [m + 4, g, body]],
			# anel se desfazendo
			[[m - 5, g, body], [m - 4, g, body], [m + 4, g, body], [m + 5, g, body]],
		]
	else:
		frames = [
			[[m, g - 2, body], [m, g - 1, rim]],
			[[m - 1, g, body], [m, g, rim], [m + 1, g, body]],
			[[m - 1, g, body], [m + 1, g, body], [m - 2, g - 1, rim], [m + 2, g - 1, rim]],
			[[m - 2, g, body], [m + 2, g, body], [m - 2, g - 1, body], [m + 2, g - 1, body], [m - 2, g - 2, rim], [m + 2, g - 2, rim]],
			[[m - 1, g - 1, body], [m, g - 1, body], [m + 1, g - 1, body], [m - 3, g, body], [m - 2, g, body],
				[m - 1, g, rim], [m, g, rim], [m + 1, g, rim], [m + 2, g, body], [m + 3, g, body]],
			[[m - 2, g, body], [m + 2, g, body]],
		]
	for f in frames.size():
		for p: Array in frames[f]:
			c.set_px(f * fw + p[0], p[1], p[2])
	return c


static func impact_sheet(body: int, rim: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(28, 4)
	# quadro 0: gota no chão
	canvas.set_px(3, 3, rim)
	canvas.set_px(3, 2, body)
	# quadro 1: coroa pequena
	canvas.hline(9, 11, 3, body)
	canvas.set_px(8, 2, rim)
	canvas.set_px(12, 2, rim)
	canvas.set_px(10, 1, rim)
	# quadro 2: coroa aberta
	canvas.hline(15, 19, 3, body)
	canvas.set_px(14, 2, rim)
	canvas.set_px(20, 2, rim)
	canvas.set_px(15, 1, rim)
	canvas.set_px(19, 1, rim)
	canvas.set_px(17, 0, rim)
	# quadro 3: anel se desfazendo
	canvas.set_px(21, 3, body)
	canvas.set_px(27, 3, body)
	canvas.set_px(23, 3, rim)
	canvas.set_px(25, 3, rim)
	return canvas
