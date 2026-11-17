extends RefCounted
@warning_ignore_start("integer_division")
## F40 do teste do Pixel Engine (ticket carro-f40/01, pedido do usuário de 2026-11-17).
## O desenho vem de duas imagens geradas pelo Pixel Engine (tools/art/source/): a traseira em 3
## viradas × 3 inclinações sobre fundo verde, e a vista de cima. Este script, determinístico,
## leva esse desenho a tudo o que um carro do jogo tem (como os carros do modelo 3D):
## - cores levadas à paleta, só as dos carros do jogo (a troca de paleta de cada clima);
## - quadros 88×44 com o pé onde está o do vermelho, viradas da esquerda espelhadas;
## - variações: normal, freando (lanternas BRAKE_LIGHT), pneu sujo (terra) e sujo freando;
## - 3 fases do pneu (a linha clara desce 1 px por fase, como no modelo);
## - pontos de referência de cada quadro: escapes (2 pares), lanternas, pneus e frente;
## - os 15 tamanhos de longe (normal e freando);
## - a vista de cima nos 16 estados de pneus tirados pela equipe, e a sombra.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Car := preload("res://tools/art/car_art.gd")
const Model := preload("res://tools/art/car_model.gd")

const REAR_SOURCE := "res://tools/art/source/f40_traseira_pixel_engine.png"
## Vista de cima: gerada pelo usuário no Pixel Engine já no tamanho do quadro do pit (60×40),
## escolhida por ele entre as tentativas (2026-11-17); não precisa de redução.
const TOP_SOURCE := "res://tools/art/source/f40_cima_60x40_pixel_engine_usuario.png"
## Carro do modelo de onde vêm o lugar do pé de cada quadro e a frente (o farol).
const TEMPLATE := &"vermelho"

## Cores que a F40 pode usar: as que os carros do jogo já usam (cada clima tem o mapa delas),
## menos as reservadas aos estados (lanterna, freio, linha do pneu, terra).
const BODY_COLORS: Array[int] = [
	Pal.INK, Pal.HAZE_DARK, Pal.HAZE, Pal.RED_DARK, Pal.RED, Pal.BONE,
	Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.CAR_RED_LIGHT, Pal.CAR_RED_SHADOW, Pal.CAR_RED_HI,
	Pal.GLASS_HI, Pal.CAR_WHITE_SHADOW, Pal.CAR_WHITE_DARK, Pal.CAR_WHITE, Pal.CAR_WHITE_LIGHT,
	Pal.CAR_WHITE_HI, Pal.CAR_PURPLE_SHADOW, Pal.CAR_PURPLE_DARK, Pal.CAR_BLUE_SHADOW,
	Pal.CAR_BLUE_DARK, Pal.CAR_BLUE, Pal.CAR_BLUE_LIGHT,
]
## Contorno do desenho gerado (o tom mais escuro dele).
const OUTLINE_RGB := Color8(25, 17, 39)
## Parte de fora de cada pneu na vista de cima (px do quadro 60×40), na ordem do CarSheet.top_wheels
## e dos bits do quadro: trás-esq., trás-dir., frente-esq., frente-dir. Medidos no desenho (frente
## à direita); a linha seguinte, para dentro, é a beira da carroceria e fica.
const TOP_TIRES: Array[Rect2i] = [Rect2i(9, 2, 10, 2), Rect2i(10, 35, 9, 2), Rect2i(41, 2, 10, 2), Rect2i(41, 35, 10, 2)]

## Viradas e inclinações dos carros do jogo; a imagem gerada tem só as do meio para a direita
## (as da esquerda são o espelho).
const YAWS := 5
const PITCHES := 3
const STRAIGHT := 2

## As lanternas ficam abaixo desta fração da altura do carro (acima é vidro e asa).
const LAMP_TOP_FRACTION := 0.45

## Marcas de cada pixel do desenho.
const LAMP := 1
const EXHAUST := 2
const DARK := 4
const TIRE := 8


## Desenho do Pixel Engine em índices da paleta, com as marcas de cada pixel.
class Art:
	var canvas: PixelCanvas
	var marks: PackedByteArray

	func _init(w: int, h: int) -> void:
		canvas = PixelCanvas.new(w, h)
		marks = PackedByteArray()
		marks.resize(w * h)

	func mark(x: int, y: int) -> int:
		return marks[y * canvas.width + x] if canvas.inside(x, y) else 0

	func set_mark(x: int, y: int, m: int) -> void:
		marks[y * canvas.width + x] = m

	func crop(r: Rect2i) -> Art:
		var out := Art.new(r.size.x, r.size.y)
		for y in r.size.y:
			for x in r.size.x:
				out.canvas.set_px(x, y, canvas.get_px(r.position.x + x, r.position.y + y))
				out.set_mark(x, y, mark(r.position.x + x, r.position.y + y))
		return out

	func mirrored() -> Art:
		var out := Art.new(canvas.width, canvas.height)
		out.canvas = canvas.mirrored()
		for y in canvas.height:
			for x in canvas.width:
				out.set_mark(canvas.width - 1 - x, y, mark(x, y))
		return out

	func bbox() -> Rect2i:
		var r := Rect2i()
		var first := true
		for y in canvas.height:
			for x in canvas.width:
				if canvas.is_opaque(x, y):
					var p := Rect2i(x, y, 1, 1)
					r = p if first else r.merge(p)
					first = false
		return r


## Um quadro de trás pronto para as variações, com os pontos de referência (no quadro).
class RearFrame:
	var art: Art
	var exhausts := PackedVector2Array()
	var lamps := PackedVector2Array()
	var rear_tires := PackedVector2Array()
	var front := Vector2.ZERO


static var _nearest_cache: Dictionary[int, int] = {}


## Cor da paleta (entre BODY_COLORS) mais perto de `c`, pela distância "redmean".
static func nearest(c: Color) -> int:
	var key := (c.r8 << 16) | (c.g8 << 8) | c.b8
	if _nearest_cache.has(key):
		return _nearest_cache[key]
	var best := BODY_COLORS[0]
	var best_d := INF
	for i in BODY_COLORS:
		var p := Pal.color(i)
		var rm := (c.r8 + p.r8) * 0.5
		var dr := float(c.r8 - p.r8)
		var dg := float(c.g8 - p.g8)
		var db := float(c.b8 - p.b8)
		var d := (2.0 + rm / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - rm) / 256.0) * db * db
		if d < best_d:
			best_d = d
			best = i
	_nearest_cache[key] = best
	return best


## Lataria: o desenho gerado é mais claro que a rampa do vermelho, e a cor mais perto puxava
## tudo para o rosado (revisor: "salmão, não Ferrari"). Os vermelhos vão para a rampa pelo
## brilho: o tom médio da lataria vira RED e o rosado fica só no brilho.
const RED_RAMP: Array[int] = [Pal.CAR_RED_SHADOW, Pal.RED_DARK, Pal.RED, Pal.CAR_RED_LIGHT, Pal.CAR_RED_HI]
const RED_STEPS: Array[float] = [45.0, 75.0, 125.0, 170.0]


static func red_ramp(c: Color) -> int:
	var lum := 0.299 * c.r8 + 0.587 * c.g8 + 0.114 * c.b8
	if c.r8 <= c.g8 + 40 or c.r8 <= c.b8 + 30 or lum < 25.0:
		return nearest(c)
	var k := 0
	while k < RED_STEPS.size() and lum >= RED_STEPS[k]:
		k += 1
	return RED_RAMP[k]


static func outline() -> int:
	return nearest(OUTLINE_RGB)


## Lê uma imagem gerada: o verde do fundo some (a borda verde escura do anti-aliasing vira
## contorno), o resto vai para a paleta; marca lanterna (laranja), escape (cinza) e escuro.
static func load_art(path: String) -> Art:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	var art := Art.new(img.get_width(), img.get_height())
	var ink := outline()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var r := c.r8
			var g := c.g8
			var b := c.b8
			if g > r + 10 and g > b + 10:
				if g < 80:
					art.canvas.set_px(x, y, ink)
					art.set_mark(x, y, DARK)
				continue
			art.canvas.set_px(x, y, red_ramp(c))
			var m := 0
			if r > 180 and g >= 100 and g <= 215 and r - b > 60 and _hue(c) >= 15.0 and _hue(c) <= 45.0:
				m |= LAMP
			elif absi(r - g) < 25 and absi(g - b) < 25 and (r + g + b) / 3 >= 70 and (r + g + b) / 3 <= 180:
				m |= EXHAUST
			if maxi(r, maxi(g, b)) < 70:
				m |= DARK
			art.set_mark(x, y, m)
	return art


static func _hue(c: Color) -> float:
	return c.h * 360.0


## Faixas (início, fim exclusivo) de colunas ou linhas com tinta.
static func _runs(art: Art, columns: bool) -> Array[Vector2i]:
	var n := art.canvas.width if columns else art.canvas.height
	var m := art.canvas.height if columns else art.canvas.width
	var out: Array[Vector2i] = []
	var start := -1
	for i in n + 1:
		var any := false
		if i < n:
			for j in m:
				if art.canvas.is_opaque(i, j) if columns else art.canvas.is_opaque(j, i):
					any = true
					break
		if any and start < 0:
			start = i
		elif not any and start >= 0:
			out.append(Vector2i(start, i))
			start = -1
	return out


## O pé (última linha) e o meio do vermelho do modelo no quadro (virada, inclinação).
static func _template_box(yaw: int, pitch: int) -> Rect2i:
	var r: Model.Render = Model.render(TEMPLATE, Car.YAWS_DEG[yaw], Car.PITCHES_DEG[pitch], 0)
	var box := Rect2i()
	var first := true
	for i in r.mat.size():
		if r.mat[i] >= 0:
			var p := Rect2i(i % r.size.x, i / r.size.x, 1, 1)
			box = p if first else box.merge(p)
			first = false
	return box


## Os 15 quadros de trás (índice = inclinação × 5 + virada), sem variação de cor.
static func rear_frames() -> Array[RearFrame]:
	var src := load_art(REAR_SOURCE)
	var cols := _runs(src, true)
	var rows := _runs(src, false)
	assert(cols.size() == 3 and rows.size() == 3, "a traseira gerada tem 3 × 3 carros")
	var out: Array[RearFrame] = []
	out.resize(Car.PITCHES_DEG.size() * Car.YAWS_DEG.size())
	for p in PITCHES:
		for c in cols.size():
			var yaw := STRAIGHT + c
			var cell := src.crop(Rect2i(cols[c].x, rows[p].x, cols[c].y - cols[c].x, rows[p].y - rows[p].x))
			var tight := cell.crop(cell.bbox())
			var box := _template_box(yaw, p)
			var art := Art.new(Model.FRAME.x, Model.FRAME.y)
			var ox := roundi(box.get_center().x - tight.canvas.width / 2.0)
			var oy := box.end.y - tight.canvas.height
			for y in tight.canvas.height:
				for x in tight.canvas.width:
					var v := tight.canvas.get_px(x, y)
					if v != PixelCanvas.TRANSPARENT and art.canvas.inside(ox + x, oy + y):
						art.canvas.set_px(ox + x, oy + y, v)
						art.set_mark(ox + x, oy + y, tight.mark(x, y))
			clean_orphans(art.canvas, art)
			fill_holes(art.canvas)
			_mark_tires_and_lamps(art)
			out[p * YAWS + yaw] = _anchored(art, yaw, p)
			if yaw > STRAIGHT:
				out[p * YAWS + (YAWS - 1 - yaw)] = _anchored(art.mirrored(), YAWS - 1 - yaw, p)
	return out


## Limpeza da skill pixel-art-studio (sem pixel solto): o pixel opaco sem nenhum vizinho
## (8 direções) da mesma cor, ruído do desenho gerado, fica com a cor mais comum dos vizinhos
## opacos (empate: a de menor índice). Lanternas e escapes (`art` marcados) ficam como estão.
static func clean_orphans(c: PixelCanvas, art: Art = null) -> void:
	var src := c.duplicate_canvas()
	for y in c.height:
		for x in c.width:
			var v := src.get_px(x, y)
			if v == PixelCanvas.TRANSPARENT or (art != null and art.mark(x, y) & (LAMP | EXHAUST)):
				continue
			var counts: Dictionary[int, int] = {}
			var same := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var n := src.get_px(x + dx, y + dy) if src.inside(x + dx, y + dy) else PixelCanvas.TRANSPARENT
					if n == PixelCanvas.TRANSPARENT:
						continue
					if n == v:
						same = true
					counts[n] = counts.get(n, 0) + 1
			if same or counts.is_empty():
				continue
			var best := -1
			var best_n := 0
			for k in counts:
				if counts[k] > best_n or (counts[k] == best_n and k < best):
					best = k
					best_n = counts[k]
			c.set_px(x, y, best)


## Buraco transparente fechado dentro do carro (o vão sob a asa, revisor: "aparece a pista por
## ele"): vira o escuro do contorno. Só o transparente ligado à borda do quadro é fundo.
static func fill_holes(c: PixelCanvas) -> void:
	var outside := {}
	var todo: Array[Vector2i] = []
	for x in c.width:
		todo.append(Vector2i(x, 0))
		todo.append(Vector2i(x, c.height - 1))
	for y in c.height:
		todo.append(Vector2i(0, y))
		todo.append(Vector2i(c.width - 1, y))
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		if outside.has(p) or not c.inside(p.x, p.y) or c.is_opaque(p.x, p.y):
			continue
		outside[p] = true
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(p + d)
	var ink := outline()
	for y in c.height:
		for x in c.width:
			if not c.is_opaque(x, y) and not outside.has(Vector2i(x, y)):
				c.set_px(x, y, ink)


## Pneus: o escuro das 4 últimas linhas, nas colunas dos pneus que tocam o chão. Lanternas:
## além da lanterna laranja de fora, a vermelha de dentro (os tons quentes até 7 px para o
## meio, nas mesmas linhas).
static func _mark_tires_and_lamps(art: Art) -> void:
	var box := art.bbox()
	var bottom := box.end.y - 1
	var spans: Array[Vector2i] = []
	var start := -1
	for x in art.canvas.width + 1:
		var on := x < art.canvas.width and art.canvas.is_opaque(x, bottom)
		if on and start < 0:
			start = x
		elif not on and start >= 0:
			spans.append(Vector2i(start, x))
			start = -1
	for y in range(bottom - 3, bottom + 1):
		for s in spans:
			for x in range(s.x - 1, s.y + 1):
				if art.mark(x, y) & DARK:
					art.set_mark(x, y, art.mark(x, y) | TIRE)
	var mid := box.get_center().x
	# lanterna só na metade de baixo (a traseira); no vidro o laranja é reflexo (code-review)
	var lamp_top := box.position.y + box.size.y * LAMP_TOP_FRACTION
	var lamps: Array[Vector2i] = []
	for y in art.canvas.height:
		for x in art.canvas.width:
			if not art.mark(x, y) & LAMP:
				continue
			if y < lamp_top:
				art.set_mark(x, y, art.mark(x, y) & ~LAMP)
			else:
				lamps.append(Vector2i(x, y))
	_round_lamps(art, lamps, mid)


## Cada lanterna (mancha laranja de fora e a vermelha de dentro, até 7 px para o meio) vira um
## "+" de 3×3 no centro dela: redonda no tamanho do jogo (revisor: pareciam setas). O que
## sobra da mancha volta a ser a tela preta da traseira.
static func _round_lamps(art: Art, lamps: Array[Vector2i], mid: float) -> void:
	for q in lamps:
		var step := 1 if q.x < mid else -1
		for k in range(1, 8):
			var x := q.x + step * k
			var c := Pal.color(art.canvas.get_px(x, q.y)) if art.canvas.is_opaque(x, q.y) else Color.BLACK
			var warm := c.r8 >= 100 and c.r8 - c.g8 >= 50 and c.r8 - c.b8 >= 40
			if warm and art.mark(x, q.y) & (EXHAUST | TIRE) == 0:
				art.set_mark(x, q.y, art.mark(x, q.y) | LAMP)
	var seen := {}
	var ink := outline()
	var plus: Array[Vector2i] = []
	for y in art.canvas.height:
		for x in art.canvas.width:
			if not art.mark(x, y) & LAMP or seen.has(Vector2i(x, y)):
				continue
			var blob: Array[Vector2i] = []
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				blob.append(p)
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n: Vector2i = p + d
					if art.mark(n.x, n.y) & LAMP and not seen.has(n):
						seen[n] = true
						todo.append(n)
			if blob.size() < 2:
				continue
			var sum := Vector2.ZERO
			for p in blob:
				sum += Vector2(p)
				art.canvas.set_px(p.x, p.y, ink)
				art.set_mark(p.x, p.y, art.mark(p.x, p.y) & ~LAMP)
			var c := Vector2i((sum / blob.size()).round())
			for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				plus.append(c + d)
	for p in plus:
		if art.canvas.inside(p.x, p.y):
			art.canvas.set_px(p.x, p.y, Pal.TAIL_LIGHT)
			art.set_mark(p.x, p.y, art.mark(p.x, p.y) | LAMP)


## Pontos de referência do quadro: centro de cada lado das lanternas e dos escapes, o pé de
## cada pneu de trás e a frente do vermelho do modelo (o farol).
static func _anchored(art: Art, yaw: int, pitch: int) -> RearFrame:
	var f := RearFrame.new()
	f.art = art
	var r: Model.Render = Model.render(TEMPLATE, Car.YAWS_DEG[yaw], Car.PITCHES_DEG[pitch], 0)
	var pipe_mid := (r.exhausts[0].x + r.exhausts[r.exhausts.size() - 1].x) / 2.0
	var lamp_px: Array[Vector2] = []
	var pipe_px: Array[Vector2] = []
	var box := art.bbox()
	for y in art.canvas.height:
		for x in art.canvas.width:
			var m := art.mark(x, y)
			var at := Vector2(x + 0.5, y + 0.5)
			if m & LAMP:
				lamp_px.append(at)
			elif m & EXHAUST and absf(at.x - pipe_mid) <= 10.0 and y >= box.end.y - 10 and y <= box.end.y - 3:
				pipe_px.append(at)
	f.lamps = _two_sides(lamp_px, r.lamps)
	# os 4 escapes da F40 ficam juntos no meio: um ponto só (o jogo desenha então uma chama larga
	# e um reflexo, centrados); duas chamas largas a ±2 px viravam uma mancha
	var pairs := _two_sides(pipe_px, PackedVector2Array([r.exhausts[0], r.exhausts[r.exhausts.size() - 1]]))
	var pipe := (pairs[0] + pairs[1]) / 2.0
	f.exhausts = PackedVector2Array([pipe, pipe])
	# pé de cada pneu de trás: o meio dos pixels de pneu de cada lado do meio do carro, no chão
	var bottom := box.end.y - 1
	var car_mid := (r.rear_tires[0].x + r.rear_tires[1].x) / 2.0
	var sides: Array[Array] = [[], []]
	for y in range(bottom - 3, bottom + 1):
		for x in art.canvas.width:
			if art.mark(x, y) & TIRE:
				sides[0 if x + 0.5 < car_mid else 1].append(x + 0.5)
	f.rear_tires = PackedVector2Array()
	for k in 2:
		var xs: Array = sides[k]
		if xs.is_empty():
			f.rear_tires.append(r.rear_tires[k])
		else:
			f.rear_tires.append(Vector2((xs.min() + xs.max()) / 2.0, bottom + 0.5))
	f.front = r.front
	return f


## Centro dos pontos de cada lado (esquerda, direita), separados pelo meio deles; sem pontos
## de um lado, o ponto de reserva (do modelo).
static func _two_sides(points: Array[Vector2], fallback: PackedVector2Array) -> PackedVector2Array:
	if points.is_empty():
		return fallback
	var mid := 0.0
	for p in points:
		mid += p.x
	mid /= points.size()
	var sums := [Vector2.ZERO, Vector2.ZERO]
	var counts := [0, 0]
	for p in points:
		var side := 0 if p.x < mid else 1
		sums[side] += p
		counts[side] += 1
	var out := PackedVector2Array()
	for side in 2:
		out.append(sums[side] / counts[side] if counts[side] > 0 else fallback[side])
	return out


## Quadro com a variação de cor: lanternas (acesas freando), linha do pneu na fase e terra.
static func variant(f: RearFrame, braking: bool, dirty: bool, phase: int) -> PixelCanvas:
	var art := f.art
	var out := art.canvas.duplicate_canvas()
	for y in art.canvas.height:
		for x in art.canvas.width:
			var m := art.mark(x, y)
			if m & LAMP:
				out.set_px(x, y, Pal.BRAKE_LIGHT if braking else Pal.TAIL_LIGHT)
			elif m & TIRE and art.mark(x - 1, y) & TIRE and art.mark(x + 1, y) & TIRE:
				if posmod(y - phase, Model.TREAD_PERIOD) == 0:
					out.set_px(x, y, Pal.TREAD_LINE)
				if dirty:
					var h := Model._hash(x, y)
					if h < 0.24:
						out.set_px(x, y, Pal.GREEN if h < 0.11 else (Pal.GREEN_DARK if h < 0.18 else Pal.BROWN))
	return out


## Folha de trás no formato dos carros do jogo (CarArt.model_sheet).
static func rear_sheet(frames: Array[RearFrame]) -> PixelCanvas:
	var fs := Model.FRAME
	var sheet := PixelCanvas.new(fs.x * YAWS * Car.PHASES, fs.y * PITCHES * Car.VARIANTS)
	for p in PITCHES:
		for y in YAWS:
			var f := frames[p * YAWS + y]
			for phase in Car.PHASES:
				for v in Car.VARIANTS:
					sheet.blit(variant(f, v % 2 == 1, v >= 2, phase), (y * Car.PHASES + phase) * fs.x, (p * Car.VARIANTS + v) * fs.y)
	return sheet


## Folha de longe (como CarArt.far_sheet): por tamanho, virada × (normal, freando), no plano,
## reduzida do quadro grande com a redução de cartucho (cor mais frequente, contorno refeito).
static func far_sheet(frames: Array[RearFrame]) -> Dictionary:
	var rows: Array[Array] = []
	var width := 0
	var height := 0
	var ink := outline()
	for scale in Car.FAR_SCALES:
		var cells: Array[PixelCanvas] = []
		var bottom := 0
		var w := ceili(Model.FRAME.x * scale)
		var h := ceili(Model.FRAME.y * scale)
		for yi in YAWS:
			for v in Car.FAR_VARIANTS:
				var big := variant(frames[YAWS + yi], v == 1, false, 0)
				var c := big if scale == 1.0 else big.reduced(w, h, ink)
				cells.append(c)
				bottom = maxi(bottom, Car._last_row(c) + 1)
		rows.append([cells, bottom])
		width = maxi(width, w * cells.size())
		height += bottom
	var sheet := PixelCanvas.new(width, height)
	var rects: Array[Rect2i] = []
	var y := 0
	for row in rows:
		var cells: Array = row[0]
		var hh: int = row[1]
		for k in cells.size():
			var c: PixelCanvas = cells[k]
			var cut := PixelCanvas.new(c.width, hh)
			cut.blit(c, 0, 0)
			sheet.blit(cut, k * c.width, y)
			rects.append(Rect2i(k * c.width, y, c.width, hh))
		y += hh
	return {canvas = sheet, rects = rects}


# --- vista de cima (pit) --------------------------------------------------------------

static var _top_cache: PixelCanvas


## A vista de cima gerada, na paleta e sem pixel solto (já no tamanho do quadro).
static func _top_base() -> PixelCanvas:
	if _top_cache == null:
		var art := load_art(TOP_SOURCE)
		assert(art.canvas.width == Model.TOP_FRAME.x and art.canvas.height == Model.TOP_FRAME.y, "vista de cima em 60×40")
		clean_orphans(art.canvas)
		_top_cache = art.canvas
	return _top_cache


## Quadro de cima com os pneus de `mask` tirados (bit i = TOP_TIRES[i]): sai a parte do pneu que
## fica para fora da carroceria e no lugar dela fica o cubo da roda (contorno com o meio cinza,
## encostado na lataria), como no carro do modelo.
static func top_frame(mask: int) -> PixelCanvas:
	var out := _top_base().duplicate_canvas()
	var ink := outline()
	for i in TOP_TIRES.size():
		if mask & (1 << i) == 0:
			continue
		var t := TOP_TIRES[i]
		out.fill_rect(t, PixelCanvas.TRANSPARENT)
		var lower := t.get_center().y > out.height / 2.0
		var hub := Rect2i(roundi(t.get_center().x) - 2, t.position.y, 4, 2)
		out.fill_rect(hub, ink)
		out.hline(hub.position.x + 1, hub.end.x - 2, hub.position.y + (0 if lower else 1), Pal.GREY)
	return out


static func top_sheet() -> PixelCanvas:
	var f := Model.TOP_FRAME
	var sheet := PixelCanvas.new(f.x * 16, f.y)
	for mask in 16:
		sheet.blit(top_frame(mask), mask * f.x, 0)
	return sheet


static func top_shadow() -> PixelCanvas:
	var full := top_frame(0)
	var c := PixelCanvas.new(full.width, full.height)
	for y in full.height:
		for x in full.width:
			if full.is_opaque(x, y):
				c.set_px(x, y, Pal.ASPHALT_DARK)
	return c


## Centro de cada roda (o pneu inteiro: a parte de fora e a linha da beira) e a frente do carro,
## relativos ao meio do quadro (como CarArt.top_anchors).
static func top_anchors() -> Dictionary:
	var mid := Vector2(Model.TOP_FRAME) / 2.0
	var wheels := PackedVector2Array()
	for t in TOP_TIRES:
		var whole := t.grow_side(SIDE_BOTTOM, 1) if t.position.y < mid.y else t.grow_side(SIDE_TOP, 1)
		wheels.append(Vector2(whole.position) + Vector2(whole.size) / 2.0 - mid)
	var base := _top_base()
	var front := 0
	for y in base.height:
		for x in base.width:
			if base.is_opaque(x, y):
				front = maxi(front, x + 1)
	return {wheels = wheels, front = Vector2(front, mid.y) - mid}
