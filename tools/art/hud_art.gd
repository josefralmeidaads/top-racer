extends RefCounted
## Arte do HUD (ticket 10; ADR-0006), desenhada com as regras da skill pixel-art-studio:
## luz de cima à esquerda (sem pillow-shading), rampas com variação de matiz (sombra mais
## fria, brilho mais quente: o vermelho clareia para o laranja, o amarelo para o sol),
## contorno INK só por fora, nenhum pixel solto. Só cores da paleta, determinístico.
## As barras saem em pares (apagada / acesa) para o TextureProgressBar recortar a acesa.

const Pal := preload("res://scripts/art/top_racer_palette.gd")

## Barra de rotação: 12 degraus de 5 px (contorno incluído) a cada 6 px, cada um 1 px mais
## alto que o anterior (sem dois iguais lado a lado: "doublies" da pixel-art-studio).
const RPM_SEGMENTS := 12
const RPM_SIZE := Vector2i(RPM_SEGMENTS * 6 - 1, 16)
const RPM_MIN_H := 5
## Tubo do combustível: contorno 1 px e vidro de 5×13 por dentro.
const FUEL_SIZE := Vector2i(7, 15)
## Garrafa de nitro em pé.
const BOTTLE_SIZE := Vector2i(6, 11)

## Rampas (sombra, corpo, luz, brilho) com a matiz girando para o quente na luz.
const GREEN_RAMP: Array[int] = [Pal.GREEN_DARK, Pal.GREEN, Pal.GREEN_LIGHT, Pal.GREEN_HI]
const YELLOW_RAMP: Array[int] = [Pal.YELLOW_DARK, Pal.YELLOW, Pal.SUN, Pal.WHITE]
const RED_RAMP: Array[int] = [Pal.RED_DARK, Pal.RED, Pal.ORANGE, Pal.SUN]
const OFF_RAMP: Array[int] = [Pal.ASPHALT_DARK, Pal.GREY_DARK, Pal.GREY_DARK, Pal.GREY]
const NITRO_RAMP: Array[int] = [Pal.CAR_BLUE_SHADOW, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE, Pal.CAR_BLUE_LIGHT]
const EMPTY_RAMP: Array[int] = [Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.WHITE]


static func sprites() -> Dictionary[String, PixelCanvas]:
	var out: Dictionary[String, PixelCanvas] = {}
	out["hud/rpm_off.png"] = rpm(false)
	out["hud/rpm_on.png"] = rpm(true)
	out["hud/fuel_frame.png"] = fuel_frame()
	out["hud/fuel_green.png"] = fuel_fill(GREEN_RAMP)
	out["hud/fuel_yellow.png"] = fuel_fill(YELLOW_RAMP)
	out["hud/fuel_red.png"] = fuel_fill(RED_RAMP)
	out["hud/nitro_full.png"] = bottle(NITRO_RAMP)
	out["hud/nitro_empty.png"] = bottle(EMPTY_RAMP)
	out["hud/dot_own.png"] = map_dot(YELLOW_RAMP, 3)
	out["hud/dot_rival.png"] = map_dot(RED_RAMP, 3)
	out["hud/dot_field.png"] = map_dot(OFF_RAMP, 1)
	return out


## Altura do degrau `i` (a escada sobe como a curva do conta-giros).
static func rpm_height(i: int) -> int:
	return RPM_MIN_H + i


## Rampa do degrau `i` aceso: verde até 60%, amarelo até 85%, vermelho no fim (HudFormat).
static func rpm_ramp(i: int) -> Array[int]:
	var f := (i + 0.5) / RPM_SEGMENTS
	return GREEN_RAMP if f < 0.6 else (YELLOW_RAMP if f < 0.85 else RED_RAMP)


static func rpm(lit: bool) -> PixelCanvas:
	var c := PixelCanvas.new(RPM_SIZE.x, RPM_SIZE.y)
	for i in RPM_SEGMENTS:
		var h := rpm_height(i)
		_block(c, Rect2i(i * 6, RPM_SIZE.y - h, 5, h), rpm_ramp(i) if lit else OFF_RAMP)
	return c


## Um degrau: contorno INK, corpo com a coluna da esquerda na luz e a da direita na sombra
## (a luz vem de cima à esquerda); a linha de cima do miolo também na luz. Sem pixel solto.
static func _block(c: PixelCanvas, r: Rect2i, ramp: Array[int]) -> void:
	c.frame_rect(r, Pal.INK)
	var inner := r.grow(-1)
	c.fill_rect(inner, ramp[1])
	c.vline(inner.position.x, inner.position.y, inner.end.y - 1, ramp[2])
	c.vline(inner.end.x - 1, inner.position.y + 1, inner.end.y - 1, ramp[0])
	c.hline(inner.position.x, inner.end.x - 1, inner.position.y, ramp[2])


## Tubo vazio do combustível: contorno, vidro escuro com o reflexo em "L" no alto e à
## esquerda (luz de cima à esquerda) e a marca da reserva (25%) dos dois lados.
static func fuel_frame() -> PixelCanvas:
	var c := PixelCanvas.new(FUEL_SIZE.x, FUEL_SIZE.y)
	var r := Rect2i(Vector2i.ZERO, FUEL_SIZE)
	c.frame_rect(r, Pal.INK)
	var inner := r.grow(-1)
	c.fill_rect(inner, Pal.ASPHALT_DARK)
	c.vline(inner.position.x, inner.position.y, inner.end.y - 3, Pal.GREY)
	c.hline(inner.position.x, inner.end.x - 2, inner.position.y, Pal.GREY)
	c.vline(inner.position.x + 1, inner.position.y + 1, inner.position.y + 4, Pal.GREY_DARK)
	var reserve_y := inner.end.y - 1 - roundi(inner.size.y * 0.25)
	c.set_px(0, reserve_y, Pal.RED)
	c.set_px(FUEL_SIZE.x - 1, reserve_y, Pal.RED)
	return c


## O líquido (só o miolo, com borda transparente: o contorno fica no tubo) com a luz na
## esquerda e uma lâmina de brilho de 2 px.
static func fuel_fill(ramp: Array[int]) -> PixelCanvas:
	var c := PixelCanvas.new(FUEL_SIZE.x, FUEL_SIZE.y)
	var inner := Rect2i(Vector2i.ZERO, FUEL_SIZE).grow(-1)
	c.fill_rect(inner, ramp[1])
	c.vline(inner.position.x, inner.position.y, inner.end.y - 1, ramp[2])
	c.vline(inner.position.x + 1, inner.position.y, inner.position.y + 1, ramp[3])
	c.vline(inner.end.x - 1, inner.position.y, inner.end.y - 1, ramp[0])
	return c


## Garrafa de nitro em pé: válvula cinza, ombro, corpo cilíndrico com faixa clara do rótulo.
static func bottle(ramp: Array[int]) -> PixelCanvas:
	var c := PixelCanvas.new(BOTTLE_SIZE.x, BOTTLE_SIZE.y)
	# válvula (luz à esquerda) e gargalo; uma linha livre em cima para o contorno
	c.vline(2, 1, 2, Pal.GREY_LIGHT)
	c.vline(3, 1, 2, Pal.GREY)
	c.hline(2, 3, 3, ramp[1])
	# corpo cilíndrico: luz na esquerda, sombra na direita
	c.fill_rect(Rect2i(1, 4, 4, 6), ramp[1])
	c.vline(1, 4, 9, ramp[2])
	c.vline(4, 4, 9, ramp[0])
	# faixa do rótulo, seguindo a mesma luz
	var label_light := Pal.WHITE if ramp == NITRO_RAMP else Pal.GREY_LIGHT
	var label_shade := Pal.GREY_LIGHT if ramp == NITRO_RAMP else Pal.GREY
	c.hline(1, 2, 6, label_light)
	c.hline(3, 4, 6, label_shade)
	c.outline(Pal.INK, false)
	return c


## Ponto do mini-mapa: miolo de `core` px com contorno INK (lê em cima do traço branco);
## os grandes com a linha de cima na luz.
static func map_dot(ramp: Array[int], core: int) -> PixelCanvas:
	var c := PixelCanvas.new(core + 2, core + 2)
	c.fill_rect(Rect2i(1, 1, core, core), ramp[1] if core > 1 else ramp[3])
	if core > 1:
		c.hline(1, core, 1, ramp[2])
	# contorno só nos 4 vizinhos: os cantos ficam abertos e o ponto fica redondo
	c.outline(Pal.INK, false)
	return c
