extends RefCounted
@warning_ignore_start("integer_division")
## Os 4 carros vistos de trás, renderizado pelo modelo de car_model.gd em 5 viradas × 3 inclinações,
## 3 fases do pneu e 4 variações de cor; a chama do nitro e a baforada das partículas.
## Desenho nosso (ADR-0006); do original só o ritmo da troca de quadros (ADR-0002).

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Model := preload("res://tools/art/car_model.gd")

## Ângulos dos quadros: virada (leve e forte, para cada lado) e inclinação (descida,
## plano, subida). Ritmo observado no original: curva leve em ~0,1 s e forte em ~0,25 s.
const YAWS_DEG: Array[float] = [-13.0, -6.0, 0.0, 6.0, 13.0]
const PITCHES_DEG: Array[float] = [-5.0, 0.0, 5.0]
## Variações de cor por quadro: normal, freando, pneu sujo, sujo e freando.
const VARIANTS := 4
## Fases da banda de rodagem: a linha clara desce 1 px por fase (o pneu rola).
const PHASES := Model.TREAD_PHASES
## Os 4 carros (ids do TuningData): cunha, GT, muscle com aerofólio e targa aberto.
const CAR_IDS: Array[StringName] = [&"vermelho", &"branco", &"roxo", &"azul"]


## Folha do carro renderizado pelo modelo (car_model.gd):
##   coluna = virada × PHASES + fase do pneu   (virada 0..4 = forte esq., leve esq., reto, leve dir., forte dir.)
##   linha  = inclinação × 4 + variação   (inclinação 0..2 = descida, plano, subida)
static func model_sheet(id: StringName) -> PixelCanvas:
	var f := Model.FRAME
	var sheet := PixelCanvas.new(f.x * YAWS_DEG.size() * PHASES, f.y * PITCHES_DEG.size() * VARIANTS)
	for pi in PITCHES_DEG.size():
		for yi in YAWS_DEG.size():
			for phase in PHASES:
				var r: Model.Render = Model.render(id, YAWS_DEG[yi], PITCHES_DEG[pi], phase)
				for v in VARIANTS:
					var frame := _canvas(Model.colors(r, id, v % 2 == 1, v >= 2))
					sheet.blit(frame, (yi * PHASES + phase) * f.x, (pi * VARIANTS + v) * f.y)
	return sheet


## Pontos de referência de cada quadro (sem variação de cor): escapes, pneus de trás e
## frente do carro, na tela do quadro. Índice = inclinação × 5 + virada.
static func model_anchors(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pi in PITCHES_DEG.size():
		for yi in YAWS_DEG.size():
			var r: Model.Render = Model.render(id, YAWS_DEG[yi], PITCHES_DEG[pi], 0)
			out.append({exhausts = r.exhausts, rear_tires = r.rear_tires, lamps = r.lamps, front = r.front})
	return out


## Tamanhos dos carros de longe (adversários na pista), do maior ao menor: o mesmo
## modelo desenhado direto em cada escala (1 = o quadro do carro do jogador, a 3,8 m da
## câmera). Os degraus dos objetos de beira e mais 4 bem pequenos: o pelotão aparece até
## perto do horizonte (~75 m), como no original (só a composição).
const FAR_SCALES: Array[float] = [1.0, 0.875, 0.75, 0.625, 0.5, 0.4375, 0.375, 0.3125, 0.25, 0.1875, 0.125, 0.1, 0.08, 0.065, 0.05]
## Variações de longe: normal e freando (sem fase do pneu, sem sujeira).
const FAR_VARIANTS := 2


## Folha dos carros de longe: uma linha por tamanho (FAR_SCALES), e nela, quadro a quadro,
## virada × FAR_VARIANTS + freando, no plano. Cada quadro tem a largura inteira do quadro
## escalado (o pé do carro no meio) e vai até a última linha com tinta (o pé no chão).
## Devolve {canvas, rects}: rects na ordem tamanho → virada → variação.
static func far_sheet(id: StringName) -> Dictionary:
	var rows: Array[Array] = []
	var width := 0
	var height := 0
	for scale in FAR_SCALES:
		var frames: Array[PixelCanvas] = []
		var bottom := 0
		for yi in YAWS_DEG.size():
			var r: Model.Render = Model.render(id, YAWS_DEG[yi], 0.0, 0, scale)
			for v in FAR_VARIANTS:
				var c := _canvas(Model.colors(r, id, v == 1, false), r.size)
				frames.append(c)
				bottom = maxi(bottom, _last_row(c) + 1)
		rows.append([frames, bottom])
		width = maxi(width, frames[0].width * frames.size())
		height += bottom
	var sheet := PixelCanvas.new(width, height)
	var rects: Array[Rect2i] = []
	var y := 0
	for row in rows:
		var frames: Array = row[0]
		var h: int = row[1]
		for k in frames.size():
			var c: PixelCanvas = frames[k]
			var cell := Rect2i(k * c.width, y, c.width, h)
			var cut := PixelCanvas.new(c.width, h)
			cut.blit(c, 0, 0)
			sheet.blit(cut, cell.position.x, cell.position.y)
			rects.append(cell)
		y += h
	return {canvas = sheet, rects = rects}


## Quadros de cada tamanho na folha de efeitos de longe: halo (2: aceso, freando), chama
## (4 de 1 escape, 4 de 2 juntos), reflexo do nitro (idem).
const FX_LAMP := 0
const FX_FLAME := 2
const FX_GLOW := 10
const FX_SPRAY := 18
const FX_PER_SCALE := 22
## Spray: linha do chão dentro do quadro (no tamanho 1) e meia distância entre as rodas.
const SPRAY_SIZE := Vector2i(96, 18)
const SPRAY_GROUND := 12
const SPRAY_WHEEL_X := 25.0


## Efeitos do carro de longe (iguais aos do carro grande, desenhados em cada FAR_SCALES):
## linha = tamanho, quadros na ordem FX_*. Devolve {canvas, rects}.
static func far_effects() -> Dictionary:
	var rows: Array[Array] = []
	var width := 0
	var height := 0
	for scale in FAR_SCALES:
		var cells: Array[PixelCanvas] = []
		var lamp := lamp_glow(scale)
		for f in 2:
			cells.append(_cell(lamp, f, 2))
		for wide in [false, true]:
			for f in 4:
				cells.append(flame(f, wide, scale))
		for wide in [false, true]:
			var glow := nitro_glow(wide, scale)
			for f in 4:
				cells.append(_cell(glow, f, 4))
		for f in 4:
			cells.append(spray(f, scale))
		var w := 0
		var h := 0
		for c in cells:
			w += c.width
			h = maxi(h, c.height)
		rows.append([cells, h])
		width = maxi(width, w)
		height += h
	var sheet := PixelCanvas.new(width, height)
	var rects: Array[Rect2i] = []
	var y := 0
	for row in rows:
		var x := 0
		for c: PixelCanvas in row[0]:
			sheet.blit(c, x, y)
			rects.append(Rect2i(x, y, c.width, c.height))
			x += c.width
		y += row[1]
	return {canvas = sheet, rects = rects}


## Quadro `i` de `n` lado a lado.
static func _cell(strip: PixelCanvas, i: int, n: int) -> PixelCanvas:
	var w := strip.width / n
	var out := PixelCanvas.new(w, strip.height)
	for y in strip.height:
		for x in w:
			var v := strip.get_px(i * w + x, y)
			if v != PixelCanvas.TRANSPARENT:
				out.set_px(x, y, v)
	return out


static func _last_row(c: PixelCanvas) -> int:
	for y in range(c.height - 1, -1, -1):
		for x in c.width:
			if c.is_opaque(x, y):
				return y
	return -1


static func _canvas(colors: PackedInt32Array, size: Vector2i = Model.FRAME) -> PixelCanvas:
	var c := PixelCanvas.new(size.x, size.y)
	for i in colors.size():
		if colors[i] >= 0:
			c.set_px(i % size.x, i / size.x, colors[i])
	c.outline(Pal.INK)
	return c


## Baforada de fumaça, poeira ou água: máscara branca 4×4 que a partícula tinge com uma
## cor da paleta (branco × cor = a cor, sem misturar).
static func puff() -> PixelCanvas:
	var c := PixelCanvas.new(4, 4)
	c.fill_rect(Rect2i(1, 0, 2, 4), Pal.WHITE)
	c.fill_rect(Rect2i(0, 1, 4, 2), Pal.WHITE)
	return c


## Chama do nitro, quadro `frame` (0..3) de 12×12: núcleo branco, amarelo, laranja e
## ponta vermelha, recortada e tremida (sementes fixas). Vista de trás, sai do escape em
## direção à câmera: um jato que abre para baixo. `wide`: a chama de 2 escapes juntos
## (16×14, mais larga e mais comprida: o fogo dos dois se mistura).
static func flame(frame: int, wide: bool = false, scale: float = 1.0) -> PixelCanvas:
	var w := maxi(1, roundi((16 if wide else 12) * scale))
	var c := PixelCanvas.new(w, maxi(1, roundi((14 if wide else 12) * scale)))
	var rng := PixelCanvas.seeded_rng((4501 if wide else 4401) + frame * 17)
	var k := (1.45 if wide else 1.0) * scale
	var layers: Array[Vector3i] = [Vector3i(Pal.RED, 6, 0), Vector3i(Pal.ORANGE, 4, 1), Vector3i(Pal.YELLOW, 3, 1), Vector3i(Pal.WHITE, 1, 2)]
	var length := maxi(1, roundi(((11 if wide else 9) + (frame % 2) * 2) * scale))
	for layer in layers:
		var r: float = layer.y * k
		var start := roundi(layer.z * scale)
		for y in length:
			var t := float(y) / length
			var half := r * (0.45 + 0.55 * sin(t * PI * 0.85)) + rng.randf_range(-0.6, 0.6) * scale
			var cx := w / 2.0 - 0.5 + rng.randf_range(-0.4, 0.4) * (1.0 - t) * scale
			for x in w:
				if absf(x + 0.5 - cx) < half and y >= start:
					c.set_px(x, y, layer.x)
	return c


## Spray de água dos pneus de trás no asfalto molhado (88×16 no tamanho 1, a linha do chão
## em SPRAY_GROUND): quadros 0–1 fraco, 2–3 forte. Em cada roda, um leque de névoa que
## sobe pelos lados e espirra para trás (para a câmera): miolo cinza-claro, borda de gotas
## brancas e espaçadas (sem pontilhado regular), giro de matiz frio na sombra de baixo.
## De longe (tamanho pequeno) vira um tufo de 2–3 px por roda.
static func spray(frame: int, scale: float = 1.0) -> PixelCanvas:
	var w := maxi(2, roundi(SPRAY_SIZE.x * scale))
	var h := maxi(2, roundi(SPRAY_SIZE.y * scale))
	var c := PixelCanvas.new(w, h)
	var heavy := frame >= 2
	var g := roundi(SPRAY_GROUND * scale)
	var rng := PixelCanvas.seeded_rng(7301 + frame * 31)
	for side: int in [-1, 1]:
		var cx := w / 2.0 + side * SPRAY_WHEEL_X * scale
		if scale < 0.3:
			# de longe: um tufo de 2 px ao lado da roda (nunca na borda do quadro)
			var px := clampi(floori(cx + side * scale * 4.0), 1, w - 2)
			var py := clampi(g - 1, 0, h - 1)
			c.set_px(px, py, Pal.CLOUD)
			if heavy:
				c.set_px(px, maxi(0, py - 1), Pal.WHITE)
			continue
		var rx := (10.0 + (4.0 if heavy else 0.0) + (frame % 2)) * scale
		var up := (6.0 + (4.0 if heavy else 0.0)) * scale
		var down := (3.0 + (2.0 if heavy else 0.0)) * scale
		var ox := cx + side * 2.0 * scale
		for y in h:
			for x in w:
				# por dentro (embaixo do carro) a névoa acaba logo depois do pneu
				if side * (x + 0.5 - cx) < -8.0 * scale:
					continue
				var dx := (x + 0.5 - ox) / rx
				var dy := y + 0.5 - g
				var ry := up if dy < 0.0 else down
				# a névoa afunila para cima
				var taper := 1.0 + maxf(0.0, -dy / ry) * 0.6
				var d := Vector2(dx * taper, dy / ry).length()
				# fronteira clara/fria serrilhada (alterna entre 3 linhas)
				var below := dy > float(posmod(x, 3) - 1)
				if d < 0.62:
					c.set_px(x, y, Pal.CLOUD_SHADE if below else Pal.CLOUD)
				elif d < 0.95 and posmod(x + y, 2) == 0:
					# borda em xadrez que rareia para fora e para cima
					c.set_px(x, y, Pal.CLOUD_SHADE if below else Pal.CLOUD)
		# gotas em leque, saindo do pneu para fora e para cima (1×2 na diagonal)
		var drops := (6 if heavy else 3) if scale >= 0.5 else (2 if heavy else 1)
		for k in drops:
			var ang := deg_to_rad(rng.randf_range(20.0, 70.0))
			var dist := rng.randf_range(1.0, 1.35)
			var px := floori(ox + side * cos(ang) * rx * dist)
			var py := floori(g - sin(ang) * up * dist)
			if px < 1 or px > w - 2 or py < 0 or py >= h - 1:
				continue
			c.set_px(px, py, Pal.WHITE)
			var tail := Vector2i(px - side, py + 1)
			if tail.x >= 1 and tail.x <= w - 2 and c.get_px(tail.x, tail.y) == PixelCanvas.TRANSPARENT:
				c.set_px(tail.x, tail.y, Pal.CLOUD)
	return c


## Brilho de uma lanterna acesa (21×11, 2 quadros): 0 = acesa (halo pontilhado), 1 =
## freando (halo maior e mais forte). O meio fica vazio: a lente desenhada aparece.
static func lamp_glow(scale: float = 1.0) -> PixelCanvas:
	var fw := maxi(1, roundi(21 * scale))
	var fh := maxi(1, roundi(11 * scale))
	var c := PixelCanvas.new(fw * 2, fh)
	for frame in 2:
		var rx := (7.5 if frame == 0 else 10.5) * scale
		var ry := (3.5 if frame == 0 else 5.5) * scale
		for y in fh:
			for x in fw:
				var d := Vector2((x + 0.5 - fw / 2.0) / rx, (y + 0.5 - fh / 2.0) / ry)
				var r := d.length()
				if r >= 1.0 or r < 0.45:
					continue
				var odd := (x + y) % 2 == 0
				var col := -1
				if frame == 1 and r < 0.68:
					col = Pal.BRAKE_LIGHT if odd else Pal.TAIL_LIGHT
				elif odd:
					col = Pal.TAIL_LIGHT
				if col >= 0:
					c.set_px(frame * fw + x, y, col)
	return c


## Reflexo do fogo do nitro no asfalto (26×7, 4 quadros que tremulam): miolo amarelo,
## anel laranja e borda pontilhada. `wide`: o da chama de 2 escapes juntos (32×9).
static func nitro_glow(wide: bool = false, scale: float = 1.0) -> PixelCanvas:
	var w := maxi(1, roundi((32 if wide else 26) * scale))
	var h := maxi(1, roundi((9 if wide else 7) * scale))
	var c := PixelCanvas.new(w * 4, h)
	for frame in 4:
		var rng := PixelCanvas.seeded_rng((5601 if wide else 5501) + frame * 13)
		var rx := ((15.0 if wide else 12.0) + rng.randf_range(-1.5, 1.0)) * scale
		var ry := ((3.8 if wide else 3.0) + rng.randf_range(-0.4, 0.4)) * scale
		for y in h:
			for x in w:
				var r := Vector2((x + 0.5 - w / 2.0) / rx, (y + 0.5 - h / 2.0) / ry).length()
				var col := -1
				if r < 0.35:
					col = Pal.YELLOW
				elif r < 0.7:
					col = Pal.ORANGE
				elif r < 1.0 and (x + y + frame) % 2 == 0:
					col = Pal.ORANGE
				if col >= 0:
					c.set_px(frame * w + x, y, col)
	return c


## Carro visto de cima (cena de pit), do mesmo modelo: 16 quadros lado a lado, um para
## cada combinação de rodas sem pneu (bits de Model._faces: 1 trás-esq., 2 trás-dir.,
## 4 frente-esq., 8 frente-dir.).
static func top_sheet(id: StringName) -> PixelCanvas:
	var f := Model.TOP_FRAME
	var sheet := PixelCanvas.new(f.x * 16, f.y)
	for mask in 16:
		var r: Model.Render = Model.render_top(id, mask)
		sheet.blit(_canvas(Model.colors(r, id, false, false), f), mask * f.x, 0)
	return sheet


## Sombra do carro de cima: a silhueta dele em asfalto escuro.
static func top_shadow(id: StringName) -> PixelCanvas:
	var f := Model.TOP_FRAME
	var r: Model.Render = Model.render_top(id, 0)
	var c := PixelCanvas.new(f.x, f.y)
	for i in r.mat.size():
		if r.mat[i] >= 0:
			c.set_px(i % f.x, i / f.x, Pal.ASPHALT_DARK)
	return c


## Centro de cada roda e a frente na vista de cima, relativos ao meio do quadro.
static func top_anchors(id: StringName) -> Dictionary:
	var r: Model.Render = Model.render_top(id, 0)
	var mid := Vector2(Model.TOP_FRAME) / 2.0
	var wheels := PackedVector2Array()
	for p in r.rear_tires:
		wheels.append(p - mid)
	return {wheels = wheels, front = r.front - mid}
