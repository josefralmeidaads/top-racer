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

## 32×20 pedra de arenito vermelho, faces claras no alto à esquerda.
static func rock(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(32, 20)
	var lumps: Array[Vector3] = []
	for i: int in 4:
		lumps.append(Vector3(rng.randf_range(9.0, 23.0), rng.randf_range(10.0, 15.0), rng.randf_range(5.0, 9.0)))
	for y: int in 20:
		for x: int in 32:
			var inside: bool = false
			var light: float = 0.0
			for l: Vector3 in lumps:
				var dx: float = (x + 0.5 - l.x) / (l.z * 1.3)
				var dy: float = (y + 0.5 - l.y) / l.z
				if dx * dx + dy * dy <= 1.0 and y < 19:
					inside = true
					light = maxf(light, -dx * 0.6 - dy * 0.8)
			if not inside:
				continue
			var c: int = Pal.MESA
			if light > 0.55:
				c = Pal.MESA_LIGHT
			elif light < -0.45:
				c = Pal.MESA_SHADOW
			elif light < -0.05:
				c = Pal.MESA_DARK
			if y >= 17:
				c = Pal.MESA_SHADOW
			canvas.set_px(x, y, c)
	canvas.outline(Pal.INK)
	return canvas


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
