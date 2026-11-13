extends RefCounted
@warning_ignore_start("integer_division")
## Objetos de beira de pista do deserto. Luz vindo do alto à esquerda, contorno de 1 px
## em INK, base no centro do pé da imagem (ver assets/sprites/README.md).
## Determinístico: aleatoriedade só por RNG com semente.
##
## Os sprites são desenhados com amostragem nearest em escalas não inteiras; traços que
## carregam significado (chevrons, letras) têm pelo menos 2–3 px.

const Pal := preload("res://scripts/art/top_racer_palette.gd")


# --- cactos ------------------------------------------------------------------

## 24×48 cacto alto de dois braços.
static func saguaro(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(24, 48)
	_pillar(canvas, 9, 3, 6, 47)
	_arm(canvas, 9, 28, 3, 14, -1)
	_arm(canvas, 14, 22, 3, 10, 1)
	_spines(canvas, rng, 18)
	canvas.outline(Pal.INK)
	return canvas


## 16×28 cacto baixo de um braço.
static func cactus_small(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(16, 28)
	_pillar(canvas, 5, 4, 5, 27)
	_arm(canvas, 10, 16, 3, 8, 1)
	_spines(canvas, rng, 8)
	canvas.outline(Pal.INK)
	return canvas


## 16×14 cacto-barril com flor amarela no topo.
static func cactus_barrel() -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 14)
	for y: int in range(2, 14):
		var t: float = (y - 7.5) / 6.5
		var half: int = roundi(6.5 * sqrt(maxf(0.0, 1.0 - t * t * 0.55)))
		for x: int in range(8 - half, 8 + half):
			var u: int = x - (8 - half)
			var c: int = Pal.GREEN
			if u < 2:
				c = Pal.GREEN_LIGHT
			elif x >= 8 + half - 2:
				c = Pal.GREEN_DARK
			elif u % 3 == 2:
				c = Pal.GREEN_DARK
			canvas.set_px(x, y, c)
	canvas.fill_rect(Rect2i(6, 0, 4, 2), Pal.YELLOW)
	canvas.set_px(7, 0, Pal.ORANGE)
	canvas.outline(Pal.INK)
	return canvas


## Tronco vertical com gomos: claro à esquerda, escuro à direita, topo arredondado.
static func _pillar(canvas: PixelCanvas, x: int, top: int, w: int, bottom: int) -> void:
	for y: int in range(top, bottom + 1):
		var inset: int = 1 if y == top else 0
		for dx: int in range(inset, w - inset):
			var c: int = Pal.GREEN
			if dx == 0:
				c = Pal.GREEN_HI
			elif dx == 1:
				c = Pal.GREEN_LIGHT
			elif dx == w - 1:
				c = Pal.GREEN_DARK
			elif dx % 2 == 1:
				c = Pal.GREEN_DARK if w > 5 else Pal.GREEN
			canvas.set_px(x + dx, y, c)


## Braço que sai do tronco em `x0` na altura `y`, vai `reach` px para o lado `dir` e sobe
## até `top` (largura `w`).
static func _arm(canvas: PixelCanvas, x0: int, y: int, w: int, top: int, dir: int) -> void:
	var reach: int = 5
	for i: int in reach:
		var x: int = x0 + dir * (i + 1) - (1 if dir < 0 else 0)
		for dy: int in w:
			canvas.set_px(x, y - dy, Pal.GREEN if dy > 0 else Pal.GREEN_DARK)
		canvas.set_px(x, y - w + 1, Pal.GREEN_LIGHT)
	var arm_x: int = x0 + dir * reach - (w - 1 if dir < 0 else 0)
	if dir > 0:
		arm_x = x0 + reach - 1
	_pillar(canvas, arm_x, top, w, y)


static func _spines(canvas: PixelCanvas, rng: RandomNumberGenerator, count: int) -> void:
	for i: int in count:
		var x: int = rng.randi_range(0, canvas.width - 1)
		var y: int = rng.randi_range(0, canvas.height - 1)
		if canvas.get_px(x, y) == Pal.GREEN:
			canvas.set_px(x, y, Pal.GREEN_HI)


# --- pedra, arbusto, poste ---------------------------------------------------------

## 24×16 arbusto seco: galhos emaranhados oliva e marrom.
static func bush(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(24, 16)
	for i: int in 22:
		var a: float = rng.randf_range(PI * 1.05, PI * 1.95)
		var length: float = rng.randf_range(5.0, 11.0)
		var c: int = [Pal.OLIVE, Pal.OLIVE_LIGHT, Pal.BROWN_LIGHT][rng.randi_range(0, 2)]
		for s: int in roundi(length):
			var x: int = roundi(12.0 + cos(a) * s * 1.1)
			var y: int = roundi(15.0 + sin(a) * s * 0.9)
			canvas.set_px(x, y, c)
			if s > 3 and rng.randf() < 0.35:
				canvas.set_px(x + 1, y, Pal.OLIVE)
	canvas.hline(9, 14, 15, Pal.BROWN)
	canvas.outline(Pal.INK)
	return canvas


## 16×64 poste de telégrafo de madeira com travessa e isoladores.
static func pole() -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 64)
	for y: int in range(4, 64):
		canvas.set_px(7, y, Pal.BROWN_LIGHT)
		canvas.set_px(8, y, Pal.BROWN)
		canvas.set_px(9, y, Pal.BROWN_DARK if y % 9 != 0 else Pal.BROWN)
	canvas.hline(1, 14, 8, Pal.BROWN_LIGHT)
	canvas.hline(1, 14, 9, Pal.BROWN_DARK)
	for x: int in [2, 5, 11, 14]:
		canvas.set_px(x, 7, Pal.GREY_LIGHT)
		canvas.set_px(x, 6, Pal.WHITE)
	canvas.set_px(7, 3, Pal.BROWN_LIGHT)
	canvas.set_px(8, 3, Pal.BROWN)
	canvas.outline(Pal.INK)
	return canvas


## 24×64 poste de luz: coluna de metal, braço para a esquerda (a pista) e luminária.
## A lâmpada usa a cor LAMP: o clima a deixa apagada de dia e acesa à noite.
static func street_lamp() -> PixelCanvas:
	var canvas := PixelCanvas.new(24, 64)
	canvas.vline(17, 6, 63, Pal.GREY_LIGHT)
	canvas.vline(18, 6, 63, Pal.GREY)
	canvas.vline(19, 8, 63, Pal.GREY_DARK)
	canvas.hline(5, 18, 5, Pal.GREY_LIGHT)
	canvas.hline(5, 18, 6, Pal.GREY_DARK)
	canvas.fill_rect(Rect2i(2, 3, 8, 3), Pal.GREY)
	canvas.hline(2, 9, 3, Pal.GREY_LIGHT)
	canvas.fill_rect(Rect2i(3, 6, 6, 2), Pal.LAMP)
	canvas.fill_rect(Rect2i(16, 60, 5, 4), Pal.GREY_DARK)
	canvas.outline(Pal.INK)
	return canvas


# --- placas e outdoors ---------------------------------------------------------------

## 32×40 placa de curva: fundo amarelo, 2 chevrons pretos de 3 px, dois postes.
## `direction` +1 aponta para a direita, -1 para a esquerda.
static func curve_sign(direction: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 40)
	_posts(canvas, [7, 23], 22, 39)
	var board := Rect2i(1, 2, 30, 20)
	canvas.fill_rect(board, Pal.YELLOW)
	canvas.hline(board.position.x + 1, board.end.x - 2, board.end.y - 2, Pal.YELLOW_DARK)
	canvas.hline(board.position.x, board.end.x - 1, board.end.y, Pal.YELLOW_DARK)
	canvas.frame_rect(board, Pal.INK)
	var y0: int = board.position.y + 3
	var y1: int = board.end.y - 4
	var mid: int = (y0 + y1) / 2
	for n: int in 2:
		var tip: int = board.position.x + 6 + n * 10
		for y: int in range(y0, y1 + 1):
			var dy: int = absi(y - mid)
			canvas.hline(tip + dy, tip + dy + 3, y, Pal.INK)
	canvas.outline(Pal.INK)
	return canvas if direction < 0 else canvas.mirrored()


## 48×44 placa do pit: "PIT" branco em fundo vermelho e seta para a direita.
static func pit_sign() -> PixelCanvas:
	var canvas := PixelCanvas.new(48, 44)
	_posts(canvas, [10, 36], 28, 43)
	var board := Rect2i(1, 2, 46, 26)
	canvas.fill_rect(board, Pal.RED)
	canvas.hline(board.position.x + 1, board.end.x - 2, board.end.y - 2, Pal.RED_DARK)
	canvas.frame_rect(board, Pal.INK)
	var text_w: int = PixelFont.text_width("PIT", PixelFont.HUD, 2, 2)
	PixelFont.draw_text(canvas, Vector2i(24 - text_w / 2, 4), "PIT", Pal.WHITE, PixelFont.HUD, 2, 2)
	# seta
	canvas.fill_rect(Rect2i(12, 21, 18, 2), Pal.WHITE)
	for i: int in 4:
		canvas.vline(30 + i, 18 + i, 25 - i, Pal.WHITE)
	canvas.outline(Pal.INK)
	return canvas


## 64×48 outdoor numa estrutura de dois postes: duas linhas de texto (marcas inventadas).
static func billboard(top_line: String, bottom_line: String, background: int, ink: int, accent: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(64, 48)
	_posts(canvas, [14, 48], 31, 47)
	canvas.hline(8, 55, 37, Pal.GREY)
	var board := Rect2i(1, 1, 62, 31)
	canvas.fill_rect(board, background)
	canvas.fill_rect(Rect2i(2, 2, 60, 2), accent)
	canvas.fill_rect(Rect2i(2, 28, 60, 2), accent)
	canvas.frame_rect(board, Pal.INK)
	var w1: int = PixelFont.text_width(top_line, PixelFont.HUD, 2, 2)
	PixelFont.draw_text(canvas, Vector2i(32 - w1 / 2, 6), top_line, ink, PixelFont.HUD, 2, 2)
	var w2: int = PixelFont.text_width(bottom_line, PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(32 - w2 / 2, 21), bottom_line, accent if accent != background else ink, PixelFont.HUD, 1, 1)
	canvas.outline(Pal.INK)
	return canvas


## Postes de duas cores (lado iluminado e lado da sombra) da linha y0 à y1.
static func _posts(canvas: PixelCanvas, columns: Array[int], y0: int, y1: int) -> void:
	for x: int in columns:
		canvas.vline(x, y0, y1, Pal.GREY_LIGHT)
		canvas.vline(x + 1, y0, y1, Pal.GREY_DARK)


## 16×16 palha seca (tumbleweed), um quadro da rotação (0–3): anéis de galhos oliva e
## marrons em volta de um miolo escuro, contorno fino.
static func tumbleweed(frame: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 16)
	var a0: float = frame * PI / 8.0
	for ring: int in 4:
		var r: float = 6.2 - ring * 1.5
		for k: int in 18:
			var a: float = a0 + TAU * k / 18.0 + ring * 0.5
			var x: int = roundi(8.0 + cos(a) * r - 0.5)
			var y: int = roundi(8.0 + sin(a) * r - 0.5)
			canvas.set_px(x, y, Pal.BROWN_LIGHT if (k + ring) % 3 == 0 else Pal.OLIVE)
	for k: int in 6:
		var a: float = a0 * 2.0 + TAU * k / 6.0
		canvas.set_px(roundi(8.0 + cos(a) * 2.5 - 0.5), roundi(8.0 + sin(a) * 2.5 - 0.5), Pal.BROWN)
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
			var c: int = ROCK_TONES[tone]
			if band % 2 == 1:
				c = PixelCanvas.dither(x, y, 5, c, ROCK_TONES[tone - 1]) # every other band slightly darker
			if pos == 1 and tone < 4:
				c = ROCK_TONES[tone + 1] # lit left edge of the facet
			for stratum: int in strata:
				if y == stratum + shifts[k] and depth > 2 and (x * 3 + stratum) % 11 != 0:
					c = ROCK_TONES[maxi(0, tone - 1)]
			if depth == 0:
				c = Pal.SAND_LIGHT if tone >= 2 else Pal.MESA_LIGHT
			elif depth == 1:
				c = ROCK_TONES[mini(4, tone + 1)]
			if y >= height - 3:
				c = Pal.MESA_SHADOW if y == height - 1 or (x + y) % 2 == 0 else Pal.MESA_DARK
			canvas.set_px(x, y, c)


## Dark cracks down the first column of every facet but the first.
static func _rock_cracks(canvas: PixelCanvas, rng: RandomNumberGenerator, shape: RockShape) -> void:
	for x: int in range(2, canvas.width - 1):
		if x != ceili(shape.edges[shape.facet[x]] - 0.5):
			continue
		for y: int in range(shape.top[x] + 2, canvas.height - 2):
			if rng.randf() < 0.8:
				canvas.set_px(x, y, Pal.MESA_SHADOW)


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
