extends RefCounted
@warning_ignore_start("integer_division")
## Objetos de beira de pista do deserto, pintados em MEIA resolução: o gerador amplia
## 2× (cada pixel da arte vira um bloco 2×2, com contorno de 2 px), o que dá o ar rústico
## de cartucho de 16 bits. Poucos tons por material (sombra, base, luz), luz do alto à
## esquerda, base no centro do pé da imagem (ver assets/sprites/README.md).
## Determinístico: aleatoriedade só por RNG com semente.

const Pal := preload("res://scripts/art/top_racer_palette.gd")


# --- cactos ------------------------------------------------------------------

## 12×24 (24×48 final) cacto alto de dois braços.
static func saguaro() -> PixelCanvas:
	var canvas := PixelCanvas.new(12, 24)
	_pillar(canvas, 4, 1, 4, 23)
	_arm(canvas, 3, 14, 1, 7, -1)
	_arm(canvas, 8, 11, 10, 5, 1)
	canvas.outline(Pal.INK)
	return canvas


## 8×14 (16×28 final) cacto baixo de um braço.
static func cactus_small() -> PixelCanvas:
	var canvas := PixelCanvas.new(8, 14)
	_pillar(canvas, 2, 2, 3, 13)
	_arm(canvas, 5, 8, 6, 4, 1)
	canvas.outline(Pal.INK)
	return canvas


## 8×7 (16×14 final) cacto-barril com flor amarela no topo.
static func cactus_barrel() -> PixelCanvas:
	var canvas := PixelCanvas.new(8, 7)
	canvas.fill_rect(Rect2i(1, 2, 6, 5), Pal.GREEN)
	canvas.fill_rect(Rect2i(2, 1, 4, 1), Pal.GREEN)
	canvas.vline(1, 2, 6, Pal.GREEN_LIGHT)
	canvas.vline(2, 1, 1, Pal.GREEN_LIGHT)
	canvas.vline(6, 2, 6, Pal.GREEN_DARK)
	canvas.vline(4, 2, 6, Pal.GREEN_DARK)
	canvas.hline(3, 4, 0, Pal.YELLOW)
	canvas.outline(Pal.INK)
	return canvas


## Tronco: coluna clara à esquerda, base, sombra à direita; topo com um pixel a menos.
static func _pillar(canvas: PixelCanvas, x: int, top: int, w: int, bottom: int) -> void:
	for y: int in range(top, bottom + 1):
		for dx: int in w:
			if y == top and (dx == 0 or dx == w - 1):
				continue
			var c: int = Pal.GREEN
			if dx == 0:
				c = Pal.GREEN_LIGHT
			elif dx == w - 1:
				c = Pal.GREEN_DARK
			canvas.set_px(x + dx, y, c)


## Braço: sai do tronco na coluna `x0` (a primeira fora dele) na altura `y`, vai até a
## coluna `x_end` e sobe até `top`. `dir` -1 = para a esquerda, +1 = direita.
static func _arm(canvas: PixelCanvas, x0: int, y: int, x_end: int, top: int, dir: int) -> void:
	var x: int = x0
	while x != x_end + dir:
		canvas.set_px(x, y, Pal.GREEN_DARK)
		canvas.set_px(x, y - 1, Pal.GREEN)
		x += dir
	var col: int = x_end
	for yy: int in range(top, y - 1):
		canvas.set_px(col, yy, Pal.GREEN if dir > 0 else Pal.GREEN_LIGHT)
		canvas.set_px(col - dir, yy, Pal.GREEN_LIGHT if dir > 0 else Pal.GREEN)
	canvas.set_px(col, top - 1, Pal.GREEN)


# --- pedra, arbusto, poste ---------------------------------------------------------

## 16×10 (32×20 final) pedra de arenito vermelho: topo claro, face escura embaixo.
static func rock(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(16, 10)
	var lumps: Array[Vector3] = []
	for i: int in 3:
		lumps.append(Vector3(rng.randf_range(5.0, 11.0), rng.randf_range(5.5, 7.0), rng.randf_range(3.0, 4.5)))
	for y: int in 10:
		for x: int in 16:
			var inside: bool = false
			var light: float = -1.0
			for l: Vector3 in lumps:
				var dx: float = (x + 0.5 - l.x) / (l.z * 1.35)
				var dy: float = (y + 0.5 - l.y) / l.z
				if dx * dx + dy * dy <= 1.0 and y < 9:
					inside = true
					light = maxf(light, -dx * 0.6 - dy * 0.8)
			if not inside:
				continue
			var c: int = Pal.MESA
			if light > 0.45:
				c = Pal.MESA_LIGHT
			elif light < -0.2 or y >= 7:
				c = Pal.MESA_DARK
			canvas.set_px(x, y, c)
	canvas.outline(Pal.INK)
	return canvas


## 12×8 (24×16 final) arbusto seco: tufo oliva com galhos marrons.
static func bush(rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(12, 8)
	for y: int in range(1, 8):
		for x: int in range(1, 11):
			var dx: float = (x + 0.5 - 6.0) / 5.0
			var dy: float = (y + 0.5 - 7.0) / 6.0
			if dx * dx + dy * dy > 1.0 or rng.randf() < 0.22:
				continue
			var c: int = Pal.OLIVE
			if y < 3 or (x < 5 and rng.randf() < 0.5):
				c = Pal.OLIVE_LIGHT
			elif rng.randf() < 0.25:
				c = Pal.BROWN
			canvas.set_px(x, y, c)
	canvas.outline(Pal.INK)
	return canvas


## 8×32 (16×64 final) poste de telégrafo com travessa e isoladores.
static func pole() -> PixelCanvas:
	var canvas := PixelCanvas.new(8, 32)
	canvas.vline(3, 2, 31, Pal.BROWN_LIGHT)
	canvas.vline(4, 2, 31, Pal.BROWN_DARK)
	canvas.hline(0, 7, 4, Pal.BROWN)
	for x: int in [0, 2, 5, 7]:
		canvas.set_px(x, 3, Pal.WHITE)
	canvas.outline(Pal.INK)
	return canvas


# --- placas e outdoors ---------------------------------------------------------------

## 16×20 (32×40 final) placa de curva amarela com 2 chevrons pretos, dois postes.
## `direction` +1 aponta para a direita, -1 para a esquerda.
static func curve_sign(direction: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(16, 20)
	_posts(canvas, [3, 11], 11, 19)
	var board := Rect2i(1, 1, 14, 10)
	canvas.fill_rect(board, Pal.YELLOW)
	canvas.hline(2, 13, 9, Pal.YELLOW_DARK)
	for n: int in 2:
		var tip: int = 3 + n * 5
		for y: int in range(2, 9):
			var dy: int = absi(y - 5)
			canvas.hline(tip + dy, tip + dy + 1, y, Pal.INK)
	canvas.outline(Pal.INK)
	return canvas if direction < 0 else canvas.mirrored()


## 24×22 (48×44 final) placa "PIT" branca em fundo vermelho, com seta.
static func pit_sign() -> PixelCanvas:
	var canvas := PixelCanvas.new(24, 22)
	_posts(canvas, [5, 18], 14, 21)
	var board := Rect2i(1, 1, 22, 13)
	canvas.fill_rect(board, Pal.RED)
	canvas.hline(2, 21, 12, Pal.RED_DARK)
	var w: int = PixelFont.text_width("PIT", PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(12 - w / 2, 2), "PIT", Pal.WHITE, PixelFont.HUD, 1, 1)
	canvas.hline(7, 15, 10, Pal.WHITE)
	canvas.vline(15, 9, 11, Pal.WHITE)
	canvas.set_px(16, 10, Pal.WHITE)
	canvas.outline(Pal.INK)
	return canvas


## 32×24 (64×48 final) outdoor em dois postes: nome grande e linha pequena (marcas
## inventadas).
static func billboard(top_line: String, bottom_line: String, background: int, ink: int, accent: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(32, 24)
	_posts(canvas, [7, 23], 16, 23)
	var board := Rect2i(0, 0, 32, 16)
	canvas.fill_rect(board, background)
	canvas.hline(1, 30, 1, accent)
	canvas.hline(1, 30, 14, accent)
	var w1: int = PixelFont.text_width(top_line, PixelFont.HUD, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(16 - w1 / 2, 2), top_line, ink, PixelFont.HUD, 1, 1)
	var w2: int = PixelFont.text_width(bottom_line, PixelFont.SMALL, 1, 1)
	PixelFont.draw_text(canvas, Vector2i(16 - w2 / 2, 9), bottom_line, ink, PixelFont.SMALL, 1, 1)
	canvas.outline(Pal.INK)
	return canvas


## 10×10 (20×20 final) palha seca (tumbleweed), um quadro da rotação (0–3).
static func tumbleweed(frame: int) -> PixelCanvas:
	var canvas := PixelCanvas.new(10, 10)
	var a0: float = frame * PI / 8.0
	for ring: int in 3:
		var r: float = 3.6 - ring * 1.1
		for k: int in 10:
			var a: float = a0 + TAU * k / 10.0 + ring * 0.6
			var x: int = roundi(5.0 + cos(a) * r - 0.5)
			var y: int = roundi(5.0 + sin(a) * r - 0.5)
			canvas.set_px(x, y, Pal.BROWN_LIGHT if (k + ring) % 3 == 0 else Pal.OLIVE)
	for k: int in 4:
		var a: float = a0 * 2.0 + TAU * k / 4.0
		canvas.set_px(roundi(5.0 + cos(a) * 1.8 - 0.5), roundi(5.0 + sin(a) * 1.8 - 0.5), Pal.BROWN)
	canvas.outline(Pal.INK)
	return canvas


## Postes de duas cores (lado iluminado e lado da sombra) da linha y0 à y1.
static func _posts(canvas: PixelCanvas, columns: Array[int], y0: int, y1: int) -> void:
	for x: int in columns:
		canvas.vline(x, y0, y1, Pal.GREY_LIGHT)
		canvas.vline(x + 1, y0, y1, Pal.GREY_DARK)
