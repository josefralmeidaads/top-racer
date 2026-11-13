extends RefCounted
## Texturas de grão do chão e do asfalto, em MEIA resolução (16×16, ampliadas 2× para
## 32×32). O render desenha a pista linha a linha e aplica estas texturas em perspectiva:
## perto, cada grão vira um bloco de vários pixels; longe, o render troca pela cor lisa.
## Pontos independentes por pixel: a textura repete sem costura.

const Pal := preload("res://scripts/art/top_racer_palette.gd")


## `base` com pontos `light` e `dark` em `density` (0–1) dos pixels.
static func grain(base: int, light: int, dark: int, density: float, rng_seed: int) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var canvas := PixelCanvas.new(16, 16)
	canvas.fill(base)
	for y: int in 16:
		for x: int in 16:
			var r: float = rng.randf()
			if r < density * 0.45:
				canvas.set_px(x, y, light)
			elif r < density:
				canvas.set_px(x, y, dark)
	return canvas


## Empilha o tom claro (em cima) e o escuro (embaixo) numa textura só (16×32): o render
## escolhe a metade pela linha e desenha o chão inteiro num único lote.
static func pair(light: PixelCanvas, dark: PixelCanvas) -> PixelCanvas:
	var canvas := PixelCanvas.new(light.width, light.height + dark.height)
	canvas.blit(light, 0, 0)
	canvas.blit(dark, 0, light.height)
	return canvas
