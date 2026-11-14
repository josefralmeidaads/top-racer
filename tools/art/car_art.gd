extends RefCounted
@warning_ignore_start("integer_division")
## Os 4 carros vistos de trás, renderizado pelo modelo de car_model.gd em 5 viradas × 3 inclinações,
## 2 fases do pneu e 4 variações de cor; a chama do nitro e a baforada das partículas.
## Desenho nosso (ADR-0006); do original só o ritmo da troca de quadros (ADR-0002).

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Model := preload("res://tools/art/car_model.gd")

## Ângulos dos quadros: virada (leve e forte, para cada lado) e inclinação (descida,
## plano, subida). Ritmo observado no original: curva leve em ~0,1 s e forte em ~0,25 s.
const YAWS_DEG: Array[float] = [-13.0, -6.0, 0.0, 6.0, 13.0]
const PITCHES_DEG: Array[float] = [-5.0, 0.0, 5.0]
## Variações de cor por quadro: normal, freando, pneu sujo, sujo e freando.
const VARIANTS := 4
## Os 4 carros (ids do TuningData): cunha, GT, muscle com aerofólio e targa aberto.
const CAR_IDS: Array[StringName] = [&"vermelho", &"branco", &"roxo", &"azul"]


## Folha do carro renderizado pelo modelo (car_model.gd):
##   coluna = virada × 2 + fase do pneu   (virada 0..4 = forte esq., leve esq., reto, leve dir., forte dir.)
##   linha  = inclinação × 4 + variação   (inclinação 0..2 = descida, plano, subida)
static func model_sheet(id: StringName) -> PixelCanvas:
	var f := Model.FRAME
	var sheet := PixelCanvas.new(f.x * YAWS_DEG.size() * 2, f.y * PITCHES_DEG.size() * VARIANTS)
	for pi in PITCHES_DEG.size():
		for yi in YAWS_DEG.size():
			for phase in 2:
				var r: Model.Render = Model.render(id, YAWS_DEG[yi], PITCHES_DEG[pi], phase)
				for v in VARIANTS:
					var frame := _canvas(Model.colors(r, id, v % 2 == 1, v >= 2))
					sheet.blit(frame, (yi * 2 + phase) * f.x, (pi * VARIANTS + v) * f.y)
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


static func _canvas(colors: PackedInt32Array) -> PixelCanvas:
	var c := PixelCanvas.new(Model.FRAME.x, Model.FRAME.y)
	for i in colors.size():
		if colors[i] >= 0:
			c.set_px(i % Model.FRAME.x, i / Model.FRAME.x, colors[i])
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
## direção à câmera: um jato que abre para baixo.
static func flame(frame: int) -> PixelCanvas:
	var c := PixelCanvas.new(12, 12)
	var rng := PixelCanvas.seeded_rng(4401 + frame * 17)
	var layers: Array[Vector3i] = [Vector3i(Pal.RED, 6, 0), Vector3i(Pal.ORANGE, 4, 1), Vector3i(Pal.YELLOW, 3, 1), Vector3i(Pal.WHITE, 1, 2)]
	var length := 9 + (frame % 2) * 2
	for layer in layers:
		var r: float = layer.y
		for y in length:
			var t := float(y) / length
			var half := r * (0.45 + 0.55 * sin(t * PI * 0.85)) + rng.randf_range(-0.6, 0.6)
			var cx := 5.5 + rng.randf_range(-0.4, 0.4) * (1.0 - t)
			for x in 12:
				if absf(x + 0.5 - cx) < half and y >= layer.z:
					c.set_px(x, y, layer.x)
	return c


## Brilho de uma lanterna acesa (21×11, 2 quadros): 0 = acesa (halo pontilhado), 1 =
## freando (halo maior e mais forte). O meio fica vazio: a lente desenhada aparece.
static func lamp_glow() -> PixelCanvas:
	var c := PixelCanvas.new(42, 11)
	for frame in 2:
		var rx := 7.5 if frame == 0 else 10.5
		var ry := 3.5 if frame == 0 else 5.5
		for y in 11:
			for x in 21:
				var d := Vector2((x + 0.5 - 10.5) / rx, (y + 0.5 - 5.5) / ry)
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
					c.set_px(frame * 21 + x, y, col)
	return c


## Reflexo do fogo do nitro no asfalto (26×7, 4 quadros que tremulam): miolo amarelo,
## anel laranja e borda pontilhada.
static func nitro_glow() -> PixelCanvas:
	var c := PixelCanvas.new(26 * 4, 7)
	for frame in 4:
		var rng := PixelCanvas.seeded_rng(5501 + frame * 13)
		var rx := 12.0 + rng.randf_range(-1.5, 1.0)
		var ry := 3.0 + rng.randf_range(-0.4, 0.4)
		for y in 7:
			for x in 26:
				var r := Vector2((x + 0.5 - 13.0) / rx, (y + 0.5 - 3.5) / ry).length()
				var col := -1
				if r < 0.35:
					col = Pal.YELLOW
				elif r < 0.7:
					col = Pal.ORANGE
				elif r < 1.0 and (x + y + frame) % 2 == 0:
					col = Pal.ORANGE
				if col >= 0:
					c.set_px(frame * 26 + x, y, col)
	return c
