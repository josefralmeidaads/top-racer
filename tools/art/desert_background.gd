extends RefCounted
@warning_ignore_start("integer_division")
## Fundo do deserto em camadas de parallax (de trás para a frente: céu, nuvens,
## cidade e serra ao longe, mesas e dunas), pintado em MEIA resolução: o gerador amplia
## 2×, então cada pixel e cada ponto do dithering vira um bloco 2×2 (ar de cartucho).
## As camadas têm WIDTH = 256 px aqui (512 depois de ampliadas) e emendam sem costura:
## cada padrão por coluna repete com período que divide WIDTH e cada carimbo (nuvem,
## prédio) dá a volta com posmod.
##
## Contrato de emenda: cada função recebe `x_origin`, a coordenada do padrão na coluna
## 0. Pintar com x_origin = WIDTH tem de dar exatamente os mesmos pixels que com 0
## (tools/art/check_tiling.gd verifica isso). Degradês só em faixas com dithering.

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const WIDTH: int = 256

## Faixas do céu, do alto (zênite) até o horizonte: Vector2i(cor, linhas). Com a tela
## dividida só as ~15 linhas de baixo (30 depois de ampliadas) aparecem; as de cima, em
## zênite, só servem à tela cheia.
const SKY_BANDS: Array[Vector2i] = [
	Vector2i(Pal.SKY_ZENITH, 19), Vector2i(Pal.SKY_HIGH, 3), Vector2i(Pal.SKY_MID, 3),
	Vector2i(Pal.SKY_LOW, 4), Vector2i(Pal.SKY_HAZE, 3),
]
const SUN_CENTRE := Vector2(194.0, 22.0)
const SUN_RADIUS: float = 3.2


## 256×32 (512×64 final) céu opaco: faixas com dithering entre elas e o sol.
static func sky(x_origin: int = 0) -> PixelCanvas:
	var height: int = 0
	for band: Vector2i in SKY_BANDS:
		height += band.y
	var canvas := PixelCanvas.new(WIDTH, height)
	canvas.fill_dithered_bands(0, SKY_BANDS, 2, 5, 5, x_origin)
	_paint_sun(canvas, x_origin)
	return canvas


## Sol: núcleo branco, borda amarela e um anel de halo em dithering.
static func _paint_sun(canvas: PixelCanvas, x_origin: int) -> void:
	var halo: float = SUN_RADIUS + 1.6
	for y: int in range(floori(SUN_CENTRE.y - halo), ceili(SUN_CENTRE.y + halo) + 1):
		for dx: int in range(-ceili(halo), ceili(halo) + 1):
			var px: float = dx + 0.5
			var py: float = y + 0.5 - SUN_CENTRE.y
			var d: float = sqrt(px * px + py * py)
			var column: int = posmod(roundi(SUN_CENTRE.x) + dx - x_origin, WIDTH)
			var pattern_x: int = column + x_origin
			if d <= SUN_RADIUS - 1.2:
				canvas.set_px(column, y, Pal.WHITE)
			elif d <= SUN_RADIUS:
				canvas.set_px(column, y, Pal.SUN)
			elif d <= halo:
				canvas.set_px(column, y, PixelCanvas.dither(pattern_x, y, 8, canvas.get_px(column, y), Pal.SKY_HAZE))


## 256×14 (512×28 final) nuvens achatadas de deserto: topo branco, corpo claro, base
## reta sombreada. Transparente no resto. A cena faz esta camada deslizar com o vento.
static func clouds(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 14
	var canvas := PixelCanvas.new(WIDTH, height)
	for i: int in 6:
		var centre_x: int = rng.randi_range(0, WIDTH - 1)
		var base_y: int = 3 + i * 2 + rng.randi_range(0, 1)
		var length: int = rng.randi_range(12, 34)
		for p: int in rng.randi_range(2, 3):
			var px: int = centre_x + rng.randi_range(-length / 3, length / 3)
			var rx: int = rng.randi_range(4, 9)
			var ry: int = rng.randi_range(1, 2)
			for dy: int in range(-ry, 1):
				var span: int = rx - absi(dy) * 2
				for dx: int in range(-span, span + 1):
					var c: int = Pal.WHITE if dy == -ry else Pal.CLOUD
					canvas.set_px(posmod(px + dx - x_origin, WIDTH), base_y + dy, c)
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


## 256×16 (512×32 final) distância: serra azulada pela névoa e uma cidade de torres
## (desenho nosso, sem prédios reais). A linha de baixo encosta no horizonte.
static func far(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 16
	var canvas := PixelCanvas.new(WIDTH, height)
	var big: Array[float] = _random_values(rng, 8) # célula 32
	var small: Array[float] = _random_values(rng, 32) # célula 8
	for column: int in WIDTH:
		var x: int = column + x_origin
		var ridge: float = _wrap_noise(big, 32, x) * 0.75 + _wrap_noise(small, 8, x) * 0.25
		var top: int = height - 2 - roundi(ridge * 5.0)
		for y: int in range(top, height):
			canvas.set_px(column, y, Pal.SKY_HAZE if y == top else Pal.HAZE_LIGHT)
	_paint_city(canvas, rng, x_origin)
	return canvas


## Aglomerado de torres na frente da serra: face clara à esquerda, escura à direita,
## janelas em grade.
static func _paint_city(canvas: PixelCanvas, rng: RandomNumberGenerator, x_origin: int) -> void:
	var height: int = canvas.height
	var start: int = 48
	var x: int = start
	while x < start + 64:
		var w: int = rng.randi_range(3, 5)
		var middle: float = 1.0 - absf(float(x - start - 32) / 32.0)
		var h: int = roundi(rng.randi_range(4, 11) * (0.6 + 0.55 * middle))
		var top: int = height - h
		for dx: int in w:
			var column: int = posmod(x + dx - x_origin, WIDTH)
			for y: int in range(top, height):
				var c: int = Pal.HAZE
				if dx == 0:
					c = Pal.HAZE_LIGHT
				elif dx == w - 1:
					c = Pal.HAZE_DARK
				elif (y - top) % 2 == 1 and y < height - 1:
					c = Pal.HAZE_LIGHT
				canvas.set_px(column, y, c)
		x += w
	# torre-agulha com observatório (genérica)
	var needle: int = start + 20
	for y: int in range(1, height):
		canvas.set_px(posmod(needle - x_origin, WIDTH), y, Pal.HAZE_DARK)
	canvas.hline(posmod(needle - 1 - x_origin, WIDTH), posmod(needle + 1 - x_origin, WIDTH), 3, Pal.HAZE_DARK)


## 256×11 (512×22 final) mesas de rocha vermelha (topo plano, paredões com estratos)
## atrás de dunas baixas. A linha de baixo encosta no horizonte.
static func near(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 11
	var canvas := PixelCanvas.new(WIDTH, height)
	var mesa_top := PackedInt32Array()
	mesa_top.resize(WIDTH)
	mesa_top.fill(height)
	for i: int in 4:
		var centre: int = 20 + i * 64 + rng.randi_range(-12, 12)
		var half: int = rng.randi_range(10, 19)
		var tall: int = rng.randi_range(5, 9)
		var foot: int = half + rng.randi_range(3, 5)
		for dx: int in range(-foot, foot + 1):
			var column: int = posmod(centre + dx - x_origin, WIDTH)
			var t: int = height - tall
			if absi(dx) > half:
				t += (absi(dx) - half) * tall / (foot - half + 1)
			mesa_top[column] = mini(mesa_top[column], t)
	for column: int in WIDTH:
		var top: int = mesa_top[column]
		var slope: int = mesa_top[(column + 1) % WIDTH] - mesa_top[(column - 1 + WIDTH) % WIDTH]
		for y: int in range(top, height):
			var c: int = Pal.MESA
			if y == top:
				c = Pal.MESA_LIGHT
			elif slope > 0:
				c = Pal.MESA_DARK
			elif (y - top) % 3 == 2:
				c = Pal.MESA_DARK
			canvas.set_px(column, y, c)
	# dunas na frente
	var dune: Array[float] = _random_values(rng, 16) # célula 16
	for column: int in WIDTH:
		var x: int = column + x_origin
		var top: int = height - 1 - roundi(_wrap_noise(dune, 16, x) * 3.0)
		var lit: bool = _wrap_noise(dune, 16, x + 1) < _wrap_noise(dune, 16, x)
		for y: int in range(top, height):
			var c: int = Pal.SAND
			if y == top:
				c = Pal.SAND_LIGHT if lit else Pal.SAND_DARK
			canvas.set_px(column, y, c)
	return canvas
