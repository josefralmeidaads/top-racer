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

## Coqueiro: tronco curvo que afina, com pé inchado e raízes, cicatrizes das folhas em anéis
## curvos (sorriso: o meio do anel desce, as pontas sobem — o tronco é redondo), textura de
## casca em losangos do lado da luz e uma fenda vertical; copa com folhas de verdade
## (nervura arqueada e folíolos dos dois lados, em V, que encurtam até a ponta; os de cima ao
## sol, os de baixo na sombra), duas folhas secas penduradas, as bainhas marrons no
## miolo e um cacho de cocos verdes e maduros. `size` é a tela; o pé fica no meio de baixo.
static func palm(size: Vector2i, lean: int, fronds: int, rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(size.x, size.y)
	var w: int = size.x
	var h: int = size.y
	var base_x: float = w / 2.0
	var crown_y: int = roundi(h * 0.22)
	var trunk_top: int = crown_y + 1
	var top_x: float = base_x + lean
	# tronco
	for y: int in range(h - 1, trunk_top - 1, -1):
		var t: float = float(h - 1 - y) / float(h - 1 - trunk_top)
		var cx: float = base_x + lean * pow(t, 1.7)
		var half: float = lerpf(2.7, 1.5, t)
		if t < 0.08:
			half += (0.08 - t) * 22.0 # pé inchado
		var x0: int = roundi(cx - half)
		var x1: int = roundi(cx + half) - 1
		var width: int = x1 - x0
		for x: int in range(x0, x1 + 1):
			var k: float = float(x - x0) / maxf(1.0, float(width))
			# anel em sorriso: desce no meio, sobe nas bordas
			var bow: int = roundi(sin(PI * k) * 1.0)
			var ring: bool = posmod(y - bow + roundi(t * 5.0), 4) == 0
			var c: int = TRUNK[1]
			if k < 0.22:
				c = TRUNK[0] if not ring else TRUNK[1]
			elif k > 0.72:
				c = TRUNK[3] if ring or k > 0.9 else TRUNK[2]
			elif ring:
				c = TRUNK[2]
			elif k < 0.5 and posmod(y * 3 + x, 7) == 0:
				c = TRUNK[0] # escama da casca ao sol (losango)
			# pé mais cinzento (casca velha), com a base na sombra
			if t < 0.12 and c == TRUNK[1]:
				c = Pal.GREY_LIGHT if k < 0.5 else Pal.GREY
			canvas.set_px(x, y, c)
		# fenda vertical do lado da sombra, no meio do tronco
		if t > 0.25 and t < 0.45 and width >= 3:
			canvas.set_px(x1 - 1, y, TRUNK[3])
	# raízes e oclusão no chão
	for dx: int in range(-4, 4):
		canvas.set_px(roundi(base_x) + dx, h - 1, TRUNK[3] if dx > 0 else TRUNK[2])
	canvas.set_px(roundi(base_x) - 5, h - 1, TRUNK[2])
	canvas.set_px(roundi(base_x) + 4, h - 1, TRUNK[3])
	# copa
	var crown := Vector2(top_x, crown_y)
	var angles: Array[float] = []
	for i: int in fronds:
		angles.append(lerpf(-PI * 0.98, -PI * 0.02, float(i) / float(fronds - 1)) + rng.randf_range(-0.07, 0.07))
	angles.append(PI * 0.80)
	angles.append(PI * 0.20)
	var order: Array[int] = []
	for i: int in angles.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return sin(angles[a]) < sin(angles[b]))
	var reach: float = w * 0.47
	# folhas secas penduradas (atrás das verdes): marrom, coladas no tronco
	for side: int in [-1, 1]:
		_dead_frond(canvas, crown + Vector2(side * 1.0, 2.0), side, h * 0.22)
	for i: int in order:
		var ang: float = angles[i]
		var length: float = reach * rng.randf_range(0.84, 1.0) * (0.72 if sin(ang) > 0.0 else 1.0)
		_frond(canvas, crown, ang, length, cos(ang) > 0.3)
	# bainhas das folhas no miolo (marrom com luz)
	for dx: int in range(-2, 3):
		canvas.set_px(roundi(crown.x) + dx, crown_y, Pal.BROWN_LIGHT if dx < 0 else Pal.BROWN)
	canvas.set_px(roundi(crown.x), crown_y - 1, Pal.OLIVE_LIGHT)
	# cacho de cocos: verdes (luz OLIVE_LIGHT, corpo OLIVE, sombra BROWN_DARK) e um maduro
	# (cacho contra o tronco, abaixo da copa: verde-escuro com luz oliva, um maduro marrom)
	var nuts: Array[Vector2i] = [Vector2i(-3, 2), Vector2i(0, 2), Vector2i(-2, 4), Vector2i(1, 4), Vector2i(-1, 6)]
	for k: int in nuts.size():
		var p: Vector2i = Vector2i(roundi(crown.x), crown_y) + nuts[k]
		var ripe: bool = k == 3
		canvas.set_px(p.x, p.y, Pal.BROWN_LIGHT if ripe else Pal.OLIVE)
		canvas.set_px(p.x + 1, p.y, Pal.BROWN if ripe else Pal.GREEN_DARK)
		canvas.set_px(p.x, p.y + 1, Pal.BROWN if ripe else Pal.GREEN_DARK)
		canvas.set_px(p.x + 1, p.y + 1, Pal.BROWN_DARK)
	# furos dentro da copa viram folha escura (senão o contorno pinta pontos de INK lá dentro)
	_fill_holes(canvas, LEAF[3], crown_y + roundi(h * 0.2))
	canvas.outline(Pal.INK)
	return canvas


## Folha de coqueiro: nervura que sobe um pouco e cai em arco; folíolos dos dois lados, em
## V caído (o de fora mais comprido), mais longos no meio e curtos na ponta. Do lado da sombra
## (`shade`) e embaixo, tons escuros; em cima e perto do miolo, ao sol, com brilho.
static func _frond(canvas: PixelCanvas, root: Vector2, ang: float, length: float, shade: bool) -> void:
	var dir := Vector2.from_angle(ang)
	var steps: int = maxi(8, roundi(length * 1.6))
	var last := Vector2i(-999, -999)
	var up: bool = dir.y < -0.2
	for i: int in range(1, steps + 1):
		var s: float = float(i) / float(steps)
		var p: Vector2 = root + dir * length * s + Vector2(0.0, length * 0.6 * s * s - length * 0.14 * s)
		var q := Vector2i(roundi(p.x), roundi(p.y))
		if q == last:
			continue
		last = q
		# tangente da nervura e o lado de fora (perpendicular que aponta para baixo)
		var tangent := (dir + Vector2(0.0, 1.2 * s - 0.14)).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		if normal.y < 0.0:
			normal = -normal
		var spine: int = LEAF[3] if shade and s > 0.5 else (LEAF[2] if shade else (LEAF[0] if s < 0.3 and up else LEAF[1]))
		if s < 0.1:
			continue
		canvas.set_px(q.x, q.y, spine)
		# folíolos a cada 2 passos: a folha fica "penteada", com vãos (não uma massa)
		if i % 2 == 1:
			continue
		var leaflet: float = 3.6 * sin(PI * clampf(s * 1.05, 0.0, 1.0)) + 0.8
		# folíolo de baixo (fora): pende na direção da normal, puxado para trás da folha
		var hang := (normal * 0.9 - tangent * 0.45).normalized()
		for k: int in range(1, roundi(leaflet) + 1):
			var r := Vector2i(roundi(p.x + hang.x * k), roundi(p.y + hang.y * k))
			if canvas.is_opaque(r.x, r.y):
				continue
			var c: int = LEAF[2] if k <= 1 and not shade else LEAF[3]
			canvas.set_px(r.x, r.y, c)
		# folíolo de cima (dentro): mais curto, ao sol
		var lift := (-normal * 0.8 - tangent * 0.5).normalized()
		for k: int in range(1, roundi(leaflet * 0.55) + 1):
			var r := Vector2i(roundi(p.x + lift.x * k), roundi(p.y + lift.y * k))
			if canvas.is_opaque(r.x, r.y):
				continue
			canvas.set_px(r.x, r.y, LEAF[2] if shade else (LEAF[0] if k == 1 and s < 0.5 and up else LEAF[1]))
		canvas.set_px(q.x, q.y, spine)


## Folha seca pendurada rente ao tronco: nervura marrom que cai quase reta, com fiapos.
static func _dead_frond(canvas: PixelCanvas, root: Vector2, side: int, length: float) -> void:
	for k: int in roundi(length):
		var x: int = roundi(root.x + side * (1.5 + k * 0.18))
		var y: int = roundi(root.y + k)
		canvas.set_px(x, y, Pal.BROWN_LIGHT if side < 0 else Pal.BROWN)
		if k > 1 and k % 2 == 0:
			canvas.set_px(x + side, y, Pal.OLIVE if side < 0 else Pal.BROWN_DARK)


## Coqueiros pendem para a pista: `facing` -1 = à direita da pista (copa para a esquerda),
## +1 = à esquerda da pista (copa para a direita). A luz continua de cima à esquerda.
static func palm_tall(facing: int = -1) -> PixelCanvas:
	return palm(Vector2i(60, 100), 8 * facing, 8, 4101)


static func palm_short(facing: int = -1) -> PixelCanvas:
	return palm(Vector2i(48, 60), 5 * facing, 7, 4102)


# ------------------------------------------------------------------ capim e grama

## 24×20 touceira de capim-colonião: lâminas que saem do pé em leque e se curvam, em 3
## camadas (fundo escuro, meio, frente clara), umas secas (oliva) e pendões de semente
## (espigas claras e curvadas) em algumas; furos tapados para o contorno não entrar.
static func tall_grass(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(24, 20)
	canvas.hline(9, 14, 19, LEAF[3])
	for layer: int in 3:
		for b: int in 6:
			var x0: float = 11.0 + rng.randf_range(0.0, 2.0)
			var tall: int = rng.randi_range(9, 17) - layer * 2
			var bend: float = rng.randf_range(-8.0, 8.0)
			var dry: bool = rng.randf() < 0.18
			var body: int = Pal.OLIVE if dry else [LEAF[3], LEAF[2], LEAF[1]][layer]
			var tip := Vector2i(-1, -1)
			for k: int in tall:
				var t: float = float(k) / float(tall)
				# as de fora tombam nos últimos 3 px
				var droop: float = signf(bend) * 1.5 if k >= tall - 3 and absf(bend) > 5.0 else 0.0
				var x: int = roundi(x0 + bend * t * t + droop)
				var y: int = 18 - k
				var c: int = body
				if k >= tall - 2 and layer > 0 and not dry:
					c = LEAF[0] if layer == 2 else LEAF[1]
				canvas.set_px(x, y, c)
				if k < 3:
					canvas.set_px(x + 1, y, LEAF[3] if layer == 0 else body)
				tip = Vector2i(x, y)
			# pendão: espiga de 3 px curvada para o lado da lâmina, clara (BONE/OLIVE_LIGHT)
			if layer > 0 and b % 3 == 0:
				var sx: int = 1 if bend >= 0.0 else -1
				canvas.set_px(tip.x, tip.y - 1, Pal.OLIVE_LIGHT)
				canvas.set_px(tip.x + sx, tip.y - 1, Pal.BONE) # encostado na ponta
				canvas.set_px(tip.x + sx, tip.y - 2, Pal.OLIVE_LIGHT)
	_fill_holes(canvas, LEAF[3])
	canvas.outline(Pal.INK)
	return canvas


## 26×8 grama rasteira: tapete baixo de folhinhas em dente de serra, trevos claros e
## florzinhas brancas e amarelas (grupos de 2 px), para quebrar o chão liso perto da pista.
static func grass_patch(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(26, 8)
	for x: int in range(1, 25):
		var edge: float = sin(PI * float(x) / 25.0)
		var top: int = 7 - roundi(edge * 3.0) - [0, 1, 2, 1][posmod(x / 2, 4)] * int(edge > 0.4) # serrilha
		for y: int in range(top, 8):
			var c: int = LEAF[2]
			if y == top:
				c = LEAF[1] if x < 16 else LEAF[2]
			elif y >= 6:
				c = LEAF[3]
			canvas.set_px(x, y, c)
	# trevos (3 px em L, claros) e flores
	for k: int in 4:
		var x: int = rng.randi_range(3, 20)
		canvas.set_px(x, 5, LEAF[0])
		canvas.set_px(x + 1, 5, LEAF[1])
		canvas.set_px(x, 4, LEAF[1])
	# flores dentro da massa, sem simetria
	var spots: Array[Vector2i] = [Vector2i(5, 6), Vector2i(13, 5), Vector2i(19, 6)]
	for k: int in spots.size():
		var f: Vector2i = spots[k] + Vector2i(rng.randi_range(0, 1), 0)
		var flower: int = Pal.WHITE if k != 1 else Pal.YELLOW
		canvas.set_px(f.x, f.y, flower)
		canvas.set_px(f.x + 1, f.y, Pal.BONE if k != 1 else Pal.YELLOW_DARK)
	canvas.outline(Pal.INK)
	return canvas


## Tapa os furos (transparentes com 3+ vizinhos opacos), senão o contorno vira pontos de INK.
static func _fill_holes(canvas: PixelCanvas, colour: int, max_y: int = -1) -> void:
	var holes: Array[Vector2i] = []
	for y: int in (canvas.height if max_y < 0 else mini(max_y, canvas.height)):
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
		canvas.set_px(q.x, q.y, colour)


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


# --------------------------------------------------------------------------- outdoors

## 64×48 outdoor do Rio: painel com moldura de metal em bisel (parafusos com escorrido de
## ferrugem), cartaz ilustrado com emendas do papel, três luminárias pescoço-de-ganso em cima
## (LAMP: acendem à noite), passarela embaixo e um mastro de perfil I com flanges e base.
## `art`: &"coco" (coco verde aberto com canudo e gotas geladas) ou &"radio" (pôr do sol no
## mar com ondas de rádio).
static func billboard(art: StringName) -> PixelCanvas:
	var canvas := PixelCanvas.new(64, 48)
	# mastro em I: alma escura, flanges claras, base com chapa e oclusão
	canvas.fill_rect(Rect2i(29, 34, 6, 14), METAL[2])
	canvas.vline(29, 34, 47, METAL[0])
	canvas.vline(30, 34, 47, METAL[1])
	canvas.vline(34, 34, 47, METAL[1])
	canvas.hline(26, 37, 46, METAL[1])
	canvas.hline(26, 37, 47, METAL[3])
	canvas.hline(26, 37, 45, METAL[0])
	# passarela com guarda-corpo
	canvas.hline(4, 59, 34, METAL[0])
	canvas.hline(4, 59, 35, METAL[2])
	for x: int in range(5, 59, 6):
		canvas.set_px(x, 36, METAL[2])
	# painel com moldura em bisel
	var board := Rect2i(1, 4, 62, 30)
	Props._bevel_board(canvas, board, METAL[1], METAL[0], METAL[2])
	var panel := board.grow(-2)
	if art == &"coco":
		_poster_coco(canvas, panel)
	else:
		_poster_radio(canvas, panel)
	# parafusos da moldura com ferrugem escorrendo
	for x: int in [3, 60]:
		canvas.set_px(x, 6, Pal.GREY_LIGHT)
		canvas.set_px(x, 31, Pal.GREY_LIGHT)
		canvas.set_px(x, 32, Pal.BROWN)
		canvas.set_px(x, 33, Pal.BROWN_DARK)
	# luminárias pescoço-de-ganso: haste que sai de cima e cabeça com lente LAMP
	for x: int in [12, 31, 50]:
		canvas.vline(x, 1, 3, METAL[0])
		canvas.hline(x - 2, x, 0, METAL[1])
		canvas.hline(x - 4, x - 2, 1, METAL[2])
		canvas.hline(x - 4, x - 3, 2, Pal.LAMP)
	canvas.outline(Pal.INK)
	return canvas


## Cartaz do coco gelado: céu claro com uma nuvem, faixa de mar, coco verde aberto (polpa
## branca à mostra, casca com luz/corpo/sombra), canudo listrado e gotas de água gelada; à
## direita o nome com sombra e a faixa amarela.
static func _poster_coco(canvas: PixelCanvas, panel: Rect2i) -> void:
	for y: int in range(panel.position.y, panel.end.y):
		var c: int = Pal.SKY_LOW if y < panel.position.y + 9 else (Pal.SKY_HAZE if y < panel.position.y + 18 else Pal.SKY_MID)
		canvas.hline(panel.position.x, panel.end.x - 1, y, c)
	var sea_y: int = panel.end.y - 5
	for x: int in range(panel.position.x, panel.end.x):
		canvas.set_px(x, sea_y, Pal.SKY_HIGH)
		if posmod(x * 5, 11) < 2:
			canvas.set_px(x, sea_y + 1, Pal.WHITE) # espuma irregular
	# nuvem
	for x: int in range(4, 12):
		canvas.set_px(x, panel.position.y + 3, Pal.WHITE)
		if x > 5 and x < 10:
			canvas.set_px(x, panel.position.y + 2, Pal.WHITE)
		canvas.set_px(x, panel.position.y + 4, Pal.CLOUD_SHADE)
	# coco: disco com rampa de verde (luz em cima à esquerda) e a tampa cortada mostrando a polpa
	var c := Vector2(15.5, 21.0)
	for y: int in range(12, 31):
		for x: int in range(6, 26):
			var d := (Vector2(x + 0.5, y + 0.5) - c) / Vector2(9.0, 8.5)
			if d.length() > 1.0:
				continue
			var lit: float = -d.x * 0.6 - d.y * 0.8
			var col: int = LEAF[3]
			if lit > 0.55:
				col = LEAF[0]
			elif lit > 0.1:
				col = LEAF[1]
			elif lit > -0.45:
				col = LEAF[2]
			canvas.set_px(x, y, col)
	for x: int in range(10, 21):
		canvas.set_px(x, 14, Pal.GREEN_DARK)
		if x > 10 and x < 20:
			canvas.set_px(x, 13, Pal.BONE)
	canvas.hline(12, 18, 12, Pal.WHITE)
	# canudo listrado (vermelho e branco) saindo inclinado
	for k: int in 9:
		canvas.set_px(17 + k / 2, 12 - k, Pal.RED if k % 3 != 0 else Pal.WHITE)
		canvas.set_px(18 + k / 2, 12 - k, Pal.RED_DARK if k % 3 != 0 else Pal.GREY_LIGHT)
	# gotas geladas na casca (2 px: brilho + corpo)
	for p: Vector2i in [Vector2i(9, 19), Vector2i(21, 22), Vector2i(12, 26), Vector2i(19, 17)]:
		canvas.set_px(p.x, p.y, Pal.WHITE)
		canvas.set_px(p.x, p.y + 1, Pal.SKY_LOW)
	# nome
	var tw: int = PixelFont.text_width("COCO", PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(44 - tw / 2 + 1, 9), "COCO", Pal.WHITE, PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(44 - tw / 2, 8), "COCO", Pal.GREEN_DARK, PixelFont.HUD, 1, 1)
	canvas.fill_rect(Rect2i(30, 18, 29, 7), Pal.YELLOW)
	canvas.hline(30, 58, 18, Pal.SUN)
	canvas.hline(30, 58, 24, Pal.YELLOW_DARK)
	var t2: int = PixelFont.text_width("GELADO", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(44 - t2 / 2, 19), "GELADO", Pal.GREEN_DARK, PixelFont.SMALL, 1, 1)


## Cartaz da rádio: pôr do sol em faixas (laranja ao amarelo), sol meio afundado no mar com
## o reflexo em traços, torre de rádio à esquerda com três arcos de onda e o nome à direita.
static func _poster_radio(canvas: PixelCanvas, panel: Rect2i) -> void:
	var bands: Array[int] = [Pal.SUNSET_VIOLET, Pal.SUNSET_ROSE, Pal.ORANGE, Pal.SUNSET_GLOW]
	for y: int in range(panel.position.y, panel.end.y):
		var k: int = clampi((y - panel.position.y) * bands.size() / (panel.size.y - 6), 0, bands.size() - 1)
		canvas.hline(panel.position.x, panel.end.x - 1, y, bands[k])
	var sea_y: int = panel.end.y - 6
	for y: int in range(sea_y, panel.end.y):
		canvas.hline(panel.position.x, panel.end.x - 1, y, Pal.SKY_HIGH if y > sea_y else Pal.HAZE_DARK)
	# sol: meio disco com borda amarela, núcleo claro
	var sc := Vector2(52.0, sea_y)
	for y: int in range(sea_y - 8, sea_y):
		for x: int in range(43, 61):
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(sc)
			if d < 8.5:
				canvas.set_px(x, y, Pal.SUN if d < 6.0 else Pal.YELLOW)
	# reflexo do sol na água (traços que encolhem para baixo)
	for k: int in 4:
		var half: int = 6 - k
		canvas.hline(roundi(sc.x) - half, roundi(sc.x) + half - 1 - (k % 2), sea_y + 1 + k, Pal.SUNSET_GLOW if k < 2 else Pal.ORANGE)
	# torre de rádio (treliça) e ondas
	for y: int in range(panel.position.y + 6, sea_y):
		var spread: int = (y - panel.position.y - 6) / 6
		canvas.set_px(10 - spread, y, Pal.INK)
		canvas.set_px(10 + spread, y, Pal.INK)
		if posmod(y, 3) == 0:
			canvas.hline(10 - spread, 10 + spread, y, Pal.INK)
	canvas.set_px(10, panel.position.y + 4, Pal.RED)
	canvas.set_px(10, panel.position.y + 5, Pal.INK)
	for r: int in [3, 6, 9]:
		for a: int in range(-50, 51, 6):
			var ang: float = deg_to_rad(float(a))
			canvas.set_px(roundi(10.5 + cos(ang) * r), roundi(panel.position.y + 5 + sin(ang) * r), Pal.WHITE)
	var tw: int = PixelFont.text_width("PRAIA", PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(42 - tw / 2 + 1, 8), "PRAIA", Pal.RED_DARK, PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(42 - tw / 2, 7), "PRAIA", Pal.WHITE, PixelFont.HUD, 1, 1)
	var t2: int = PixelFont.text_width("98 FM", PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(38 - t2 / 2 + 1, 16), "98 FM", Pal.RED_DARK, PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(38 - t2 / 2, 15), "98 FM", Pal.SUN, PixelFont.SMALL, 1, 1)
