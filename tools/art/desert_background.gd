extends RefCounted
@warning_ignore_start("integer_division")
## Fundo do deserto em camadas de parallax (de trás para a frente: céu, nuvens,
## cidade e serra ao longe, mesas e dunas). Todas as camadas têm 512 px de largura e
## emendam sem costura: cada padrão por coluna repete com período que divide 512 e
## cada carimbo (nuvem, prédio) dá a volta com posmod.
##
## Contrato de emenda: cada função recebe `x_origin`, a coordenada do padrão na coluna
## 0. Pintar com x_origin = WIDTH tem de dar exatamente os mesmos pixels que com 0
## (tools/art/check_tiling.gd verifica isso). Degradês só em faixas com dithering.

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const WIDTH: int = 512

## Faixas do céu, do alto (zênite) até o horizonte: Vector2i(cor, linhas). Com a tela
## dividida só as ~30 linhas de baixo aparecem (horizonte na linha 30 de 112); as 32
## de cima, em zênite, só servem à tela cheia.
const SKY_BANDS: Array[Vector2i] = [
	Vector2i(Pal.SKY_ZENITH, 38), Vector2i(Pal.SKY_HIGH, 6), Vector2i(Pal.SKY_MID, 6),
	Vector2i(Pal.SKY_LOW, 7), Vector2i(Pal.SKY_HAZE, 7),
]
const SUN_CENTRE := Vector2(388.0, 42.0)
const SUN_RADIUS: float = 6.0


## 512×64 céu opaco: faixas com 4 linhas de dithering entre elas e o sol.
static func sky(x_origin: int = 0) -> PixelCanvas:
	var height: int = 0
	for band: Vector2i in SKY_BANDS:
		height += band.y
	var canvas := PixelCanvas.new(WIDTH, height)
	canvas.fill_dithered_bands(0, SKY_BANDS, 4, 3, 3, x_origin)
	_paint_sun(canvas, x_origin)
	return canvas


## Sol com halo em dithering, núcleo branco e borda amarela.
static func _paint_sun(canvas: PixelCanvas, x_origin: int) -> void:
	var halo: float = SUN_RADIUS + 4.0
	for y: int in range(floori(SUN_CENTRE.y - halo), ceili(SUN_CENTRE.y + halo) + 1):
		for dx: int in range(-ceili(halo), ceili(halo) + 1):
			var px: float = dx + 0.5
			var py: float = y + 0.5 - SUN_CENTRE.y
			var d: float = sqrt(px * px + py * py)
			var column: int = posmod(roundi(SUN_CENTRE.x) + dx - x_origin, WIDTH)
			var pattern_x: int = column + x_origin
			if d <= SUN_RADIUS - 2.5:
				canvas.set_px(column, y, Pal.WHITE)
			elif d <= SUN_RADIUS:
				canvas.set_px(column, y, Pal.SUN)
			elif d <= SUN_RADIUS + 2.0:
				canvas.set_px(column, y, PixelCanvas.dither(pattern_x, y, 8, canvas.get_px(column, y), Pal.SKY_HAZE))
			elif d <= halo:
				canvas.set_px(column, y, PixelCanvas.dither(pattern_x, y, 3, canvas.get_px(column, y), Pal.SKY_HAZE))


## 512×28 nuvens achatadas de deserto: corpo claro, topo branco, barriga sombreada.
## Transparente no resto. A cena faz esta camada deslizar devagar sozinha.
static func clouds(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 28
	var canvas := PixelCanvas.new(WIDTH, height)
	for i: int in 7:
		var centre_x: int = rng.randi_range(0, WIDTH - 1)
		var base_y: int = 6 + i * 3 + rng.randi_range(0, 2)
		var length: int = rng.randi_range(28, 80)
		var thick: int = rng.randi_range(2, 4)
		var puffs: int = rng.randi_range(2, 4)
		for p: int in puffs:
			var px: int = centre_x + (p - puffs / 2) * length / (puffs + 1)
			var rx: int = length / (puffs + 1) + rng.randi_range(2, 8)
			var ry: int = thick + rng.randi_range(-1, 2)
			for dy: int in range(-ry, 1):
				var span: int = roundi(rx * sqrt(1.0 - float(dy * dy) / float(ry * ry + 1)))
				for dx: int in range(-span, span + 1):
					var y: int = base_y + dy
					var c: int = Pal.CLOUD
					if dy == -ry or (dy == -ry + 1 and absi(dx) < span - 2):
						c = Pal.WHITE
					elif dy >= -1:
						c = Pal.CLOUD_SHADE
					canvas.set_px(posmod(px + dx - x_origin, WIDTH), y, c)
		# base reta, típica de nuvem de tempo seco
		for dx: int in range(-length / 2, length / 2):
			canvas.set_px(posmod(centre_x + dx - x_origin, WIDTH), base_y + 1, Pal.CLOUD_SHADE)
	return canvas


## Ruído 1D periódico em WIDTH, amostrado em x (espaçamento da grade `cell`).
static func _wrap_noise(values: Array[float], cell: int, x: int) -> float:
	var n: int = values.size()
	var i: int = posmod(x, WIDTH) / cell
	var u: float = float(posmod(x, WIDTH) % cell) / float(cell)
	u = u * u * (3.0 - 2.0 * u)
	return lerpf(values[i % n], values[(i + 1) % n], u)


static func _random_values(rng: RandomNumberGenerator, count: int) -> Array[float]:
	var out: Array[float] = []
	for i: int in count:
		out.append(rng.randf())
	return out


## 512×32 distância: serra azulada pela névoa e a silhueta de uma cidade com torres
## (desenho nosso, sem prédios reais). A linha de baixo encosta no horizonte.
static func far(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 32
	var canvas := PixelCanvas.new(WIDTH, height)
	var big: Array[float] = _random_values(rng, 8) # célula 64
	var small: Array[float] = _random_values(rng, 32) # célula 16
	# a cordilheira lá atrás tem semente própria (a cidade e a serra da frente não mudam)
	var back: Array[float] = _random_values(PixelCanvas.seeded_rng(rng_seed + 1), 4) # célula 128
	for column: int in WIDTH:
		var x: int = column + x_origin
		var back_top: int = height - 6 - roundi(_wrap_noise(back, 128, x) * 18.0)
		for y: int in range(back_top, height):
			canvas.set_px(column, y, Pal.CLOUD if y == back_top else Pal.CLOUD_SHADE)
	for column: int in WIDTH:
		var x: int = column + x_origin
		var ridge: float = _wrap_noise(big, 64, x) * 0.75 + _wrap_noise(small, 16, x) * 0.25
		var top: int = height - 3 - roundi(ridge * 11.0)
		for y: int in range(top, height):
			var c: int = Pal.HAZE_LIGHT
			if y == top:
				c = Pal.SKY_HAZE
			elif y > height - 5:
				c = PixelCanvas.dither(x, y, 8, Pal.HAZE_LIGHT, Pal.HAZE)
			canvas.set_px(column, y, c)
	_paint_city(canvas, rng, x_origin)
	return canvas


## Aglomerado de torres na frente da serra. Janelas em grade, topo iluminado à esquerda.
static func _paint_city(canvas: PixelCanvas, rng: RandomNumberGenerator, x_origin: int) -> void:
	var height: int = canvas.height
	var start: int = 96
	var x: int = start
	while x < start + 132:
		var w: int = rng.randi_range(5, 11)
		var h: int = rng.randi_range(8, 24)
		var middle: float = 1.0 - absf(float(x - start - 66) / 66.0)
		h = roundi(h * (0.55 + 0.6 * middle))
		var top: int = height - h
		# torres altas e largas têm um recuo (andares de cima mais estreitos)
		var setback: int = 2 if w >= 8 and h >= 16 else 0
		var setback_y: int = top + h / 3
		for dx: int in w:
			var column: int = posmod(x + dx - x_origin, WIDTH)
			var narrow: bool = dx < setback or dx >= w - setback
			for y: int in range(top, height):
				if narrow and y < setback_y:
					continue
				var left: int = setback if narrow == false and y < setback_y else 0
				var right: int = w - 1 - (setback if y < setback_y else 0)
				var c: int = Pal.HAZE if dx > left else Pal.HAZE_LIGHT
				if dx == right:
					c = Pal.HAZE_DARK
				elif y == top or (narrow and y == setback_y):
					c = Pal.HAZE_LIGHT # laje do topo ao sol
				elif dx > 0 and (y - top) % 3 == 1 and dx % 2 == 1 and y < height - 2:
					# janela: algumas acendem à noite (o clima troca a cor), outras ficam escuras
					var lit: int = (x + dx) * 7 + y * 13
					c = Pal.WINDOW_WARM if lit % 5 < 2 else (Pal.WINDOW_ORANGE if lit % 5 == 2 else Pal.HAZE_LIGHT)
				canvas.set_px(column, y, c)
		# antena em algumas torres
		if h > 17:
			for y: int in range(top - 4, top):
				canvas.set_px(posmod(x + w / 2 - x_origin, WIDTH), y, Pal.HAZE_DARK)
		x += w + rng.randi_range(-2, 1)
	# torre-agulha com observatório (genérica)
	var needle: int = start + 40
	for y: int in range(2, height):
		canvas.set_px(posmod(needle - x_origin, WIDTH), y, Pal.HAZE)
		canvas.set_px(posmod(needle + 1 - x_origin, WIDTH), y, Pal.HAZE_DARK)
	for dx: int in range(-3, 5):
		canvas.set_px(posmod(needle + dx - x_origin, WIDTH), 7, Pal.HAZE_DARK)
		canvas.set_px(posmod(needle + dx - x_origin, WIDTH), 6, Pal.HAZE)
	canvas.set_px(posmod(needle - 2 - x_origin, WIDTH), 5, Pal.HAZE_LIGHT)


## 512×22 mesas de rocha vermelha (topo plano, paredões com estratos) atrás de
## dunas baixas. A linha de baixo encosta no horizonte.
static func near(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 22
	var canvas := PixelCanvas.new(WIDTH, height)
	var mesa_top := PackedInt32Array()
	mesa_top.resize(WIDTH)
	mesa_top.fill(height)
	for i: int in 4:
		var centre: int = 40 + i * 128 + rng.randi_range(-24, 24)
		var half: int = rng.randi_range(20, 38)
		var tall: int = rng.randi_range(10, 17)
		var foot: int = half + rng.randi_range(6, 10)
		for dx: int in range(-foot, foot + 1):
			var column: int = posmod(centre + dx - x_origin, WIDTH)
			var t: int = height - tall
			if absi(dx) > half:
				t += (absi(dx) - half) * tall / (foot - half + 1)
			mesa_top[column] = mini(mesa_top[column], t)
	for column: int in WIDTH:
		var x: int = column + x_origin
		var top: int = mesa_top[column]
		var slope: int = mesa_top[(column + 1) % WIDTH] - mesa_top[(column - 1 + WIDTH) % WIDTH]
		# ravina (verniz do deserto): risco escuro contínuo descendo do topo em algumas colunas
		# (períodos que dividem 512: a camada emenda sem costura)
		var gully: bool = posmod(x * 5 + 3, 32) == 0
		for y: int in range(top, height):
			var depth: int = y - top
			var c: int = Pal.MESA
			if y == top:
				c = Pal.MESA_LIGHT if slope <= 0 else Pal.MESA
			elif slope > 0:
				c = Pal.MESA_SHADOW if depth < 3 else Pal.MESA_DARK # encosta na sombra
			elif slope < 0 and depth < 2:
				c = Pal.MESA_LIGHT # encosta ao sol
			elif depth % 5 == 3:
				c = Pal.MESA_DARK # sombra sob o ressalto do estrato
			elif depth % 5 == 2 and posmod(x * 7, 16) < 11:
				c = Pal.MESA_LIGHT # ressalto ao sol (quebrado, não uma régua)
			if gully and depth >= 2 and depth <= 7 and slope == 0:
				c = Pal.MESA_DARK
			if y >= height - 3 and c == Pal.MESA:
				c = Pal.MESA_DARK # talude no pé
			canvas.set_px(column, y, c)
	# dunas na frente
	var dune: Array[float] = _random_values(rng, 16) # célula 32
	for column: int in WIDTH:
		var x: int = column + x_origin
		var top: int = height - 2 - roundi(_wrap_noise(dune, 32, x) * 5.0)
		var crest_lit: bool = _wrap_noise(dune, 32, x + 2) < _wrap_noise(dune, 32, x)
		for y: int in range(top, height):
			var c: int = Pal.SAND
			if y == top:
				c = Pal.SAND_LIGHT if crest_lit else Pal.SAND
			elif not crest_lit and y - top < 3:
				c = Pal.SAND_DARK
			elif y >= height - 2:
				c = PixelCanvas.dither(x, y, 8, Pal.SAND, Pal.SAND_DARK)
			canvas.set_px(column, y, c)
	return canvas
