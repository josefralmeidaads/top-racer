extends RefCounted
@warning_ignore_start("integer_division")
## Objetos de beira do Rio de Janeiro (pistas/06): coqueiros, capim, arbusto tropical,
## quiosque, guarda-sóis, posto de salva-vidas, banca de jornal, mureta, placa de rua azul.
## Mesmas regras de Las Vegas (desert_props.gd): luz do alto à esquerda, rampas com giro de
## matiz (sombra fria, luz quente), contorno INK de 1 px nos objetos construídos, nenhum
## pixel solto, base no centro do pé da imagem. Lâmpadas em LAMP e vidros em WINDOW_WARM:
## o clima os acende à noite. Desenho nosso (ADR-0002). Determinístico.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Props := preload("res://tools/art/desert_props.gd")

## Tronco do coqueiro (cinza-amarronzado): luz, corpo, sombra, anel.
const TRUNK: Array[int] = [Pal.BONE, Pal.BROWN_LIGHT, Pal.BROWN, Pal.BROWN_DARK]
## Folhagem: brilho, luz, corpo, sombra.
const LEAF: Array[int] = [Pal.GREEN_HI, Pal.GREEN_LIGHT, Pal.GREEN, Pal.GREEN_DARK]
const METAL: Array[int] = [Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.ASPHALT_DARK]


# --------------------------------------------------------------------------- coqueiros

## Coqueiro: tronco curvo que afina, com anéis, inclinado `lean` px no topo; copa de folhas
## compridas e caídas (nervura clara, folíolos pendurados mais escuros na ponta e do lado da
## sombra) e um cacho de cocos. `size` é a tela; o pé fica no meio de baixo.
static func palm(size: Vector2i, lean: int, fronds: int, rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(size.x, size.y)
	var w: int = size.x
	var h: int = size.y
	var base_x: float = w / 2.0
	var crown_y: int = roundi(h * 0.2)
	var trunk_top: int = crown_y + 2
	var top_x: float = base_x + lean
	# tronco: da base ao topo, curva suave (mais inclinado em cima)
	for y: int in range(h - 1, trunk_top - 1, -1):
		var t: float = float(h - 1 - y) / float(h - 1 - trunk_top)
		var cx: float = base_x + lean * pow(t, 1.7)
		var half: float = lerpf(2.6, 1.4, t)
		var x0: int = roundi(cx - half)
		var x1: int = roundi(cx + half) - 1
		var ring: bool = posmod(y + roundi(t * 3.0), 4) == 0
		for x: int in range(x0, x1 + 1):
			var k: float = float(x - x0) / maxf(1.0, float(x1 - x0))
			var c: int = TRUNK[1]
			if k < 0.25:
				c = TRUNK[0] if not ring else TRUNK[1] # lado do sol
			elif k > 0.7:
				c = TRUNK[3] if ring else TRUNK[2] # lado da sombra
			elif ring:
				c = TRUNK[2] # anel: sulco escuro que dá a volta
			canvas.set_px(x, y, c)
	# raiz alargada no pé (oclusão no chão)
	for dx: int in range(-3, 3):
		canvas.set_px(roundi(base_x) + dx, h - 1, TRUNK[3] if dx > 0 else TRUNK[2])
	# copa: folhas em leque, das de trás (escuras) para as da frente (claras)
	var crown := Vector2(top_x, crown_y)
	var angles: Array[float] = []
	for i: int in fronds:
		angles.append(lerpf(-PI * 0.97, -PI * 0.03, float(i) / float(fronds - 1)) + rng.randf_range(-0.08, 0.08))
	# duas folhas caídas para baixo, uma de cada lado (coqueiro de praia)
	angles.append(PI * 0.82)
	angles.append(PI * 0.18)
	var order: Array[int] = []
	for i: int in angles.size():
		order.append(i)
	# as de trás primeiro: as que apontam para cima ficam atrás
	order.sort_custom(func(a: int, b: int) -> bool: return sin(angles[a]) < sin(angles[b]))
	var reach: float = w * 0.46
	for i: int in order:
		var ang: float = angles[i]
		var length: float = reach * rng.randf_range(0.82, 1.0) * (0.75 if sin(ang) > 0.0 else 1.0)
		_frond(canvas, crown, ang, length, cos(ang) > 0.25)
	# cocos: cacho de 3 a 4 sob a copa, cada um 2×2 com brilho em cima à esquerda
	var nuts: Array[Vector2i] = [Vector2i(-3, 1), Vector2i(1, 1), Vector2i(-1, 3)]
	for k: int in nuts.size():
		var p: Vector2i = Vector2i(roundi(crown.x), crown_y) + nuts[k]
		canvas.set_px(p.x, p.y, Pal.OLIVE_LIGHT)
		canvas.set_px(p.x + 1, p.y, Pal.OLIVE)
		canvas.set_px(p.x, p.y + 1, Pal.OLIVE)
		canvas.set_px(p.x + 1, p.y + 1, Pal.OLIVE)
	canvas.outline(Pal.INK)
	return canvas


## Uma folha de coqueiro: nervura curva que sai da copa em `ang` e cai (gravidade), com
## folíolos pendurados que encurtam até a ponta. Do lado da sombra (`shade`), tons escuros.
static func _frond(canvas: PixelCanvas, root: Vector2, ang: float, length: float, shade: bool) -> void:
	var dir := Vector2.from_angle(ang)
	var steps: int = maxi(6, roundi(length * 1.4))
	var last := Vector2i(-999, -999)
	for i: int in range(1, steps + 1):
		var s: float = float(i) / float(steps)
		# a folha sobe um pouco e cai na ponta (arco)
		var p: Vector2 = root + dir * length * s + Vector2(0.0, length * 0.55 * s * s - length * 0.12 * s)
		var q := Vector2i(roundi(p.x), roundi(p.y))
		if q == last:
			continue
		last = q
		var spine: int = LEAF[2] if shade else (LEAF[0] if s < 0.35 and dir.y < -0.3 else LEAF[1])
		canvas.set_px(q.x, q.y, spine)
		if s < 0.12:
			continue
		# folíolos: pendem do lado de baixo; mais longos no meio da folha
		var hang: int = roundi(3.0 * sin(PI * clampf(s * 1.1, 0.0, 1.0)))
		for k: int in range(1, hang + 1):
			var c: int = LEAF[2] if k == 1 and not shade else LEAF[3]
			if not canvas.is_opaque(q.x, q.y + k):
				canvas.set_px(q.x, q.y + k, c)
		# folíolos de cima (curtos) só no começo da folha, ao sol
		if s < 0.55 and not shade and not canvas.is_opaque(q.x, q.y - 1):
			canvas.set_px(q.x, q.y - 1, LEAF[1])


static func palm_tall() -> PixelCanvas:
	return palm(Vector2i(56, 96), 7, 7, 4101)


static func palm_short() -> PixelCanvas:
	return palm(Vector2i(44, 56), -4, 6, 4102)


# ------------------------------------------------------------------ capim e arbustos

## 22×18 touceira de capim: lâminas finas que saem do pé em leque e se curvam, as de trás
## escuras e as da frente claras, pontas ao sol, contorno INK como os outros objetos.
static func tall_grass(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(22, 18)
	# base escura e cheia (a touceira tem pé)
	canvas.hline(5, 16, 17, LEAF[3])
	canvas.hline(6, 15, 16, LEAF[3])
	for layer: int in 3:
		for b: int in 5:
			var x0: float = 7.0 + rng.randf_range(0.0, 8.0)
			var tall: int = rng.randi_range(8, 16) - layer * 2
			var bend: float = rng.randf_range(-5.0, 5.0)
			var body: int = [LEAF[3], LEAF[2], LEAF[1]][layer]
			for k: int in tall:
				var t: float = float(k) / float(tall)
				var x: int = roundi(x0 + bend * t * t)
				var y: int = 16 - k
				var c: int = body
				if k >= tall - 2 and layer > 0:
					c = LEAF[0] if layer == 2 else LEAF[1] # ponta ao sol
				canvas.set_px(x, y, c)
				if k < 3:
					canvas.set_px(x + 1, y, LEAF[3] if layer == 0 else body) # lâmina mais grossa no pé
	# tapa os furos entre as lâminas (senão o contorno vira pontos de INK dentro da touceira)
	var holes: Array[Vector2i] = []
	for y: int in canvas.height:
		for x: int in canvas.width:
			if canvas.is_opaque(x, y):
				continue
			var n: int = 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if canvas.inside(x + d.x, y + d.y) and canvas.is_opaque(x + d.x, y + d.y):
					n += 1
			if n >= 3:
				holes.append(Vector2i(x, y))
	for q: Vector2i in holes:
		canvas.set_px(q.x, q.y, LEAF[3])
	canvas.outline(Pal.INK)
	return canvas


## 28×18 arbusto tropical: tufos de folhas largas (gotas de 3–4 px) em domo, luz em cima à
## esquerda, sombra azulada embaixo à direita, e flores de hibisco (vermelho e magenta) em
## grupos de 2×2 com miolo claro.
static func shrub(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(28, 18)
	# três domos que se encostam: o topo fica com caroços, não um disco
	canvas.fill_ellipse(8.0, 12.0, 7.0, 5.5, LEAF[2])
	canvas.fill_ellipse(19.0, 12.0, 8.0, 5.5, LEAF[2])
	canvas.fill_ellipse(13.5, 9.0, 7.0, 6.0, LEAF[2])
	# tufos: cada um com topo claro e barriga escura (leitura de folha, não de bolha)
	var tufts: Array[Vector2i] = []
	for i: int in 11:
		tufts.append(Vector2i(rng.randi_range(4, 23), rng.randi_range(5, 15)))
	tufts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)
	for p: Vector2i in tufts:
		var lit: float = (24.0 - p.x) / 24.0 * 0.6 + (16.0 - p.y) / 16.0 * 0.4
		var top: int = LEAF[0] if lit > 0.62 else (LEAF[1] if lit > 0.35 else LEAF[2])
		var under: int = LEAF[2] if lit > 0.5 else LEAF[3]
		for dx: int in range(-1, 2):
			canvas.set_px(p.x + dx, p.y, top)
		canvas.set_px(p.x - 1, p.y + 1, under)
		canvas.set_px(p.x, p.y + 1, under)
		canvas.set_px(p.x, p.y - 1, top)
	# borda de baixo e direita na sombra (contato com o chão)
	for x: int in 28:
		for y: int in range(17, 0, -1):
			if canvas.is_opaque(x, y):
				canvas.set_px(x, y, LEAF[3])
				break
	# hibiscos
	var flowers: Array[Vector2i] = [Vector2i(7, 7), Vector2i(17, 6), Vector2i(12, 11), Vector2i(21, 11)]
	for k: int in flowers.size():
		var f: Vector2i = flowers[k]
		var petal: int = Pal.RED if k % 2 == 0 else Pal.MAGENTA
		# hibisco em cruz: pétalas em cima e dos lados, a de baixo na sombra, miolo amarelo
		canvas.set_px(f.x, f.y - 1, petal)
		canvas.set_px(f.x - 1, f.y, petal)
		canvas.set_px(f.x + 1, f.y, petal)
		canvas.set_px(f.x, f.y + 1, Pal.RED_DARK)
		canvas.set_px(f.x, f.y, Pal.YELLOW)
	canvas.outline(Pal.INK)
	return canvas


# -------------------------------------------------------------------------------- orla

## 48×40 quiosque da orla: cobertura branca larga com bisel e beiral sombreado, faixa com o
## letreiro "COCO", caixa de vidro com montantes e reflexos em diagonal, balcão com cocos
## verdes e canudos, lâmpadas sob o beiral (acendem à noite) e deck de concreto.
static func kiosk() -> PixelCanvas:
	var canvas := PixelCanvas.new(48, 40)
	# deck
	canvas.fill_rect(Rect2i(3, 35, 42, 4), METAL[1])
	canvas.hline(3, 44, 35, METAL[0])
	canvas.hline(4, 44, 38, METAL[2])
	# caixa de vidro
	var glass := Rect2i(7, 15, 34, 20)
	canvas.fill_rect(glass, Pal.SKY_MID)
	for y: int in range(glass.position.y, glass.end.y):
		for x: int in range(glass.position.x, glass.end.x):
			var c: int = Pal.SKY_MID
			if x >= glass.end.x - 8:
				c = Pal.SKY_HIGH # lado da sombra
			elif y < glass.position.y + 3:
				c = Pal.SKY_LOW # céu refletido no alto do vidro
			# reflexos em diagonal (faixas de 2 px, como num vidro grande)
			var d: int = posmod(x + y, 13)
			if d < 2 and x < glass.end.x - 8:
				c = Pal.WHITE if d == 0 else Pal.SKY_HAZE
			canvas.set_px(x, y, c)
	# montantes do vidro
	for x: int in [7, 16, 25, 34, 40]:
		canvas.vline(x, 15, 34, METAL[0] if x < 34 else METAL[1])
	canvas.hline(7, 40, 15, METAL[0])
	# balcão (bancada clara com sombra embaixo) e cocos com canudo
	canvas.hline(6, 41, 27, Pal.BONE)
	canvas.hline(6, 41, 28, METAL[1])
	canvas.hline(7, 40, 29, METAL[2])
	for x: int in [10, 14, 29]:
		canvas.set_px(x, 25, Pal.GREEN_LIGHT)
		canvas.set_px(x + 1, 25, Pal.GREEN)
		canvas.set_px(x, 26, Pal.GREEN)
		canvas.set_px(x + 1, 26, Pal.GREEN_DARK)
		canvas.vline(x + 1, 23, 24, Pal.RED) # canudo
	# vitrine de baixo: chapa com frisos
	canvas.fill_rect(Rect2i(7, 30, 34, 5), Pal.BONE)
	for x: int in range(9, 40, 4):
		canvas.vline(x, 31, 33, Pal.GREY_LIGHT)
	canvas.vline(40, 30, 34, METAL[1])
	# faixa do letreiro
	canvas.fill_rect(Rect2i(6, 9, 36, 7), Pal.ORANGE)
	canvas.hline(6, 41, 9, Pal.YELLOW)
	canvas.hline(6, 41, 15, Pal.RED_DARK)
	var tw: int = PixelFont.text_width("COCO", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(24 - tw / 2 + 1, 11), "COCO", Pal.RED_DARK, PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(24 - tw / 2, 10), "COCO", Pal.WHITE, PixelFont.SMALL, 1, 1)
	# cobertura: placa branca larga com bisel e beiral
	canvas.fill_rect(Rect2i(1, 5, 46, 4), Pal.BONE)
	canvas.hline(1, 46, 5, Pal.WHITE)
	canvas.hline(2, 46, 8, Pal.GREY_LIGHT)
	canvas.hline(3, 45, 9, Pal.YELLOW_DARK) # sombra do beiral sobre o letreiro
	canvas.fill_rect(Rect2i(14, 2, 20, 3), Pal.BONE) # caixa d'água / máquinas
	canvas.hline(14, 33, 2, Pal.WHITE)
	canvas.vline(33, 3, 4, Pal.GREY_LIGHT)
	# lâmpadas sob o beiral
	for x: int in [9, 23, 37]:
		canvas.hline(x, x + 1, 9, Pal.LAMP)
	canvas.outline(Pal.INK)
	return canvas


## 32×28 guarda-sol de praia: copa em gomos de duas cores que irradiam do topo, lado do sol
## mais claro e o da sombra mais escuro, barra recortada em arcos e haste clara inclinada
## (a sombra no chão é a do RoadsideRenderer).
static func parasol(a: int, a_dark: int, b: int, b_dark: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 28)
	var apex := Vector2(16.0, 3.0)
	# haste (2 px, luz à esquerda), levemente inclinada
	for y: int in range(9, 27):
		var x: int = 16 + (y - 9) / 9
		canvas.set_px(x, y, Pal.WHITE)
		canvas.set_px(x + 1, y, Pal.GREY_LIGHT)
	# copa: gomos pela direção a partir do topo
	for y: int in range(3, 13):
		var half: float = 1.0 + 14.0 * pow((y - 3.0) / 9.0, 0.7) # copa em domo
		for x: int in range(roundi(16.0 - half), roundi(16.0 + half)):
			var ang: float = atan2(y - apex.y + 0.5, x - apex.x + 0.5)
			var sector: int = floori(ang / (PI / 8.0))
			var lit: bool = sector >= 4 # gomos virados para a esquerda pegam o sol
			var c: int = (a if lit else a_dark) if sector % 2 == 0 else (b if lit else b_dark)
			if y == 3 or (y == 4 and absi(x - 16) < 2):
				c = Pal.WHITE # brilho do topo
			canvas.set_px(x, y, c)
	# barra em arcos (cada gomo termina num arco de 2 px)
	for x: int in range(2, 30):
		if posmod(x, 4) != 0:
			var below: int = canvas.get_px(x, 12)
			canvas.set_px(x, 13, below)
	# ponteira
	canvas.set_px(16, 1, Pal.GREY_LIGHT)
	canvas.set_px(16, 2, Pal.GREY)
	canvas.outline(Pal.INK)
	return canvas


## 40×56 posto de salva-vidas: cabine branca elevada com faixa vermelha e o número do posto,
## janelão escuro com reflexo, varanda com guarda-corpo, telhado com beiral, mastro com
## bandeira, quatro pernas de metal com travas em X e escada. Lâmpada no beiral.
static func lifeguard_post(number: String) -> PixelCanvas:
	var canvas := PixelCanvas.new(40, 56)
	# pernas e travas
	for x: int in [8, 29]:
		Props._cylinder(canvas, x, 30, 55, [METAL[0], METAL[1], METAL[2]])
	for i: int in 18:
		canvas.set_px(11 + i, 34 + i, METAL[2])
		canvas.set_px(28 - i, 34 + i, METAL[1])
	# escada (trilhos e degraus) à frente, à direita
	canvas.vline(33, 30, 55, METAL[0])
	canvas.vline(36, 30, 55, METAL[2])
	for y: int in range(33, 55, 4):
		canvas.hline(34, 35, y, METAL[1])
	# varanda (piso e guarda-corpo)
	canvas.fill_rect(Rect2i(3, 28, 34, 2), METAL[1])
	canvas.hline(3, 36, 28, METAL[0])
	canvas.hline(3, 36, 24, Pal.WHITE)
	for x: int in range(4, 37, 4):
		canvas.vline(x, 25, 27, Pal.GREY_LIGHT)
	# cabine
	var cab := Rect2i(6, 9, 28, 15)
	canvas.fill_rect(cab, Pal.BONE)
	canvas.vline(cab.position.x, cab.position.y, cab.end.y - 1, Pal.WHITE)
	canvas.fill_rect(Rect2i(cab.end.x - 4, cab.position.y, 4, cab.size.y), Pal.GREY_LIGHT) # lateral na sombra
	canvas.fill_rect(Rect2i(cab.position.x, 17, cab.size.x, 7), Pal.RED)
	canvas.hline(cab.position.x, cab.end.x - 1, 17, Pal.ORANGE)
	canvas.hline(cab.position.x, cab.end.x - 1, 23, Pal.RED_DARK)
	# placa com o número do posto: disco branco com o número em vermelho
	canvas.fill_rect(Rect2i(16, 17, 7, 7), Pal.WHITE)
	canvas.vline(22, 18, 23, Pal.GREY_LIGHT)
	canvas.hline(17, 22, 23, Pal.GREY_LIGHT)
	PixelFont.draw_text(canvas, Vector2i(18, 18), number, Pal.RED, PixelFont.SMALL, 1, 1)
	# janelão
	canvas.fill_rect(Rect2i(9, 11, 20, 6), Pal.HAZE_DARK)
	canvas.hline(9, 28, 11, Pal.SKY_HIGH)
	for k: int in 3:
		canvas.set_px(11 + k, 15 - k, Pal.SKY_LOW) # reflexo diagonal
		canvas.set_px(12 + k, 15 - k, Pal.SKY_LOW)
	canvas.vline(19, 11, 16, Pal.GREY_LIGHT)
	canvas.hline(10, 13, 16, Pal.WINDOW_WARM) # luz de dentro (acende à noite)
	# telhado com beiral
	canvas.fill_rect(Rect2i(3, 6, 34, 3), Pal.GREY_LIGHT)
	canvas.hline(3, 36, 6, Pal.WHITE)
	canvas.hline(4, 36, 8, METAL[1])
	canvas.hline(8, 9, 9, Pal.LAMP)
	# mastro e bandeira
	canvas.vline(31, 0, 5, METAL[0])
	canvas.fill_rect(Rect2i(32, 0, 6, 3), Pal.RED)
	canvas.hline(32, 37, 0, Pal.ORANGE)
	canvas.set_px(37, 2, Pal.RED_DARK)
	canvas.outline(Pal.INK)
	return canvas


## 40×32 banca de jornal: caixa de metal verde-escura com frisos, toldo, letreiro "BANCA",
## frente aberta com prateleiras de revistas coloridas (capas de 2×3 com título claro) e a
## lâmpada da vitrine.
static func newsstand() -> PixelCanvas:
	var canvas := PixelCanvas.new(40, 32)
	var body := Rect2i(2, 8, 36, 23)
	canvas.fill_rect(body, Pal.GREEN_DARK)
	canvas.vline(body.position.x, body.position.y, body.end.y - 1, Pal.GREEN)
	for x: int in range(5, 37, 3):
		canvas.vline(x, 26, 29, Pal.NIGHT_GREEN) # frisos da chapa de baixo
	canvas.hline(2, 37, 25, Pal.GREEN)
	# vitrine com revistas
	var shelf := Rect2i(6, 13, 28, 12)
	canvas.fill_rect(shelf, Pal.GREY_DARK)
	var covers: Array[int] = [Pal.RED, Pal.CYAN, Pal.YELLOW, Pal.MAGENTA, Pal.WHITE, Pal.ORANGE, Pal.SKY_MID]
	var k: int = 0
	for row: int in 3:
		var y: int = shelf.position.y + 1 + row * 4
		for x: int in range(shelf.position.x + 1, shelf.end.x - 1, 3):
			var c: int = covers[(k * 3 + row) % covers.size()]
			canvas.fill_rect(Rect2i(x, y, 2, 3), c)
			canvas.hline(x, x + 1, y, Pal.WHITE if c != Pal.WHITE else Pal.GREY_LIGHT) # cabeçalho da capa
			k += 1
		canvas.hline(shelf.position.x, shelf.end.x - 1, y + 3, Pal.GREY)
	canvas.hline(shelf.position.x, shelf.end.x - 1, shelf.position.y, Pal.WINDOW_WARM)
	# toldo listrado
	for x: int in range(1, 39):
		var c: int = Pal.WHITE if posmod(x, 6) < 3 else Pal.GREEN_LIGHT
		canvas.set_px(x, 6, c)
		canvas.set_px(x, 7, Pal.GREY_LIGHT if c == Pal.WHITE else Pal.GREEN)
	for x: int in range(1, 39, 6):
		canvas.set_px(x, 8, Pal.GREY_LIGHT)
		canvas.set_px(x + 1, 8, Pal.GREY_LIGHT)
	# letreiro
	canvas.fill_rect(Rect2i(6, 0, 28, 6), Pal.GREEN_DARK)
	canvas.hline(6, 33, 0, Pal.GREEN)
	var tw: int = PixelFont.text_width("BANCA", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(20 - tw / 2, 1), "BANCA", Pal.YELLOW, PixelFont.SMALL, 1, 1)
	canvas.outline(Pal.INK)
	return canvas


## 32×8 mureta da orla: capa de concreto clara com bisel, face com blocos e juntas
## desencontradas, pé na sombra.
static func seawall() -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 8)
	canvas.fill_rect(Rect2i(0, 1, 32, 7), Pal.GREY_LIGHT)
	canvas.hline(0, 31, 1, Pal.WHITE)
	canvas.hline(0, 31, 2, Pal.BONE)
	canvas.hline(0, 31, 3, Pal.GREY)
	for x: int in range(3, 32, 8):
		canvas.vline(x, 4, 5, Pal.GREY)
		canvas.vline(x + 4, 6, 7, Pal.GREY)
	canvas.hline(0, 31, 7, Pal.INK) # pé encostado no chão
	canvas.outline(Pal.INK)
	return canvas


## 32×40 placa de rua azul (chapa de 30×16): chapa com bisel e moldura branca, nome da avenida em duas
## linhas, em poste cilíndrico com braçadeira.
static func street_sign() -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 40)
	Props._cylinder(canvas, 15, 17, 39, [METAL[0], METAL[1], METAL[2]])
	canvas.hline(14, 18, 18, METAL[2]) # braçadeira
	var plate := Rect2i(1, 1, 30, 16)
	Props._bevel_board(canvas, plate, Pal.SKY_ZENITH, Pal.SKY_HIGH, Pal.HAZE_DARK)
	canvas.frame_rect(plate.grow(-2), Pal.WHITE)
	var t1: int = PixelFont.text_width("AV.", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(16 - t1 / 2, 3), "AV.", Pal.WHITE, PixelFont.SMALL, 1, 1)
	var t2: int = PixelFont.text_width("PRAIA", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(16 - t2 / 2, 9), "PRAIA", Pal.WHITE, PixelFont.SMALL, 1, 1)
	canvas.outline(Pal.INK)
	return canvas
