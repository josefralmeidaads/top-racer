extends RefCounted
## Arte do HUD (ticket 10, redesenhada em alta fidelidade em 2026-11-16; ADR-0006), com as
## regras da skill pixel-art-studio: luz de cima à esquerda (sem pillow-shading), rampas
## com giro de matiz (sombra fria, brilho quente), contorno INK por fora, nenhum pixel
## solto. Só cores da paleta, determinístico. Composição inspirada no painel do original
## (conta-giros em arco sobre o mostrador digital), com desenho, cores e pixels nossos.
##
## Peças:
## - conta-giros em arco (`rpm_arc.png`): uma folha com um quadro por quantidade de
##   segmentos acesos (0..RPM_SEGMENTS) e um quadro de "corte" (faixa vermelha piscando);
##   o segmento da ponta acende mais forte (sensação de rotação subindo);
## - mostrador digital (`speed_panel.png` + dígitos de 7 segmentos `lcd_red.png`), caixa da
##   marcha (`gear_box.png` + `lcd_amber.png`) e a seta de troca (`shift_up.png`);
## - tubo de combustível segmentado (`fuel_frame.png`, `fuel_on.png`, `fuel_off.png`);
## - garrafas de nitro (`nitro_full.png`, `nitro_empty.png`), bandeira das voltas e os
##   pontos do mini-mapa.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Glyphs := preload("res://scripts/art/pixel_font.gd")
const Sheet := preload("res://scripts/ui/hud_sheet.gd")

# --- conta-giros em arco -----------------------------------------------------------------
## Segmentos: RPM_CURVE_SEGMENTS na curva + RPM_STRAIGHT_SEGMENTS na reta de cima.
const RPM_CURVE_SEGMENTS := Sheet.RPM_CURVE_SEGMENTS
const RPM_SEGMENTS := Sheet.RPM_SEGMENTS
const RPM_FRAME := Sheet.RPM_FRAME
const RPM_SHEET_COLUMNS := Sheet.RPM_SHEET_COLUMNS
const RPM_FLASH_FRAME := Sheet.RPM_FLASH_FRAME
## Centro da curva (local ao quadro) e raios da faixa dos segmentos (px).
const RPM_CENTER := Vector2(34, 33)
const RPM_R_IN := 26.0
const RPM_R_OUT := 32.0
## Ângulo (graus) onde a curva começa, medido da esquerda para cima.
const RPM_START_DEG := 8.4
## Fração do arco onde começa a faixa vermelha (marcada também no contorno).
const RPM_REDLINE := 0.86

## Rampas (sombra, corpo, luz, brilho) ao longo do arco: a matiz gira do verde para o
## vermelho passando pelo lima, amarelo, âmbar e laranja (degradê por segmento, sem
## pontilhado). As apagadas são a mesma matiz no escuro.
const RPM_STOPS: Array[float] = [0.30, 0.42, 0.52, 0.62, 0.72, 0.80, RPM_REDLINE, 2.0]
const RPM_RAMPS: Array = [
	[Pal.GREEN_DARK, Pal.GREEN, Pal.GREEN_LIGHT, Pal.GREEN_HI],
	[Pal.GREEN, Pal.GREEN_LIGHT, Pal.GREEN_HI, Pal.SUN],
	[Pal.OLIVE, Pal.LIME, Pal.GREEN_HI, Pal.SUN],
	[Pal.YELLOW_DARK, Pal.YELLOW, Pal.SUN, Pal.WHITE],
	[Pal.YELLOW_DARK, Pal.AMBER, Pal.YELLOW, Pal.SUN],
	[Pal.BROWN, Pal.ORANGE, Pal.AMBER, Pal.SUN],
	[Pal.CAR_RED_SHADOW, Pal.RED, Pal.TAIL_LIGHT, Pal.CAR_RED_HI],
	[Pal.RED_DARK, Pal.BRAKE_LIGHT, Pal.CAR_RED_HI, Pal.WHITE],
]
const RPM_OFF_RAMPS: Array = [
	[Pal.INK, Pal.NIGHT_GREEN, Pal.GREEN_DARK],
	[Pal.INK, Pal.NIGHT_GREEN, Pal.GREEN_DARK],
	[Pal.INK, Pal.OFF_OLIVE, Pal.OFF_OLIVE_LIGHT],
	[Pal.INK, Pal.OFF_OLIVE, Pal.OFF_OLIVE_LIGHT],
	[Pal.INK, Pal.BROWN_DARK, Pal.OFF_OLIVE_LIGHT],
	[Pal.INK, Pal.BROWN_DARK, Pal.BROWN],
	[Pal.INK, Pal.CAR_RED_SHADOW, Pal.RED_DARK],
	[Pal.INK, Pal.CAR_RED_SHADOW, Pal.RED_DARK],
]

# --- mostradores de 7 segmentos -----------------------------------------------------------
const DIGIT := Sheet.DIGIT
const DIGIT_BLANK := Sheet.DIGIT_BLANK
## Segmentos acesos por dígito (a, b, c, d, e, f, g).
const SEVEN: Array[String] = [
	"abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg",
]
## Rampas (fantasma, corpo, luz, brilho) dos dígitos.
const LCD_RED: Array[int] = [Pal.GHOST_RED, Pal.RED, Pal.BRAKE_LIGHT, Pal.TAIL_LIGHT]
const LCD_AMBER: Array[int] = [Pal.GHOST_AMBER, Pal.AMBER, Pal.YELLOW, Pal.SUN]
const SPEED_PANEL := Vector2i(73, 20)
const GEAR_BOX := Vector2i(15, 20)

# --- combustível ---------------------------------------------------------------------------
const FUEL_SEGMENTS := Sheet.FUEL_SEGMENTS
## Tubo: contorno + bisel + vidro; os segmentos (5 × 2 a cada 3 px) ficam no vidro.
const FUEL_SIZE := Vector2i(11, 60)
const FUEL_TUBE := Rect2i(0, 7, 11, 45)
const FUEL_FILL := Rect2i(3, 10, 5, FUEL_SEGMENTS * 3)

# --- nitro, bandeira, pontos ----------------------------------------------------------------
const BOTTLE_SIZE := Vector2i(10, 20)
const FLAG_SIZE := Vector2i(11, 11)

const NITRO_BODY: Array[int] = [Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE_HI, Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE_SHADOW]
const EMPTY_BODY: Array[int] = [Pal.GREY, Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.ASPHALT_DARK, Pal.INK]
const YELLOW_RAMP: Array[int] = [Pal.YELLOW_DARK, Pal.YELLOW, Pal.SUN, Pal.WHITE]
const RED_RAMP: Array[int] = [Pal.RED_DARK, Pal.RED, Pal.TAIL_LIGHT, Pal.CAR_RED_HI]
const OFF_RAMP: Array[int] = [Pal.ASPHALT_DARK, Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT]


static func sprites() -> Dictionary[String, PixelCanvas]:
	var out: Dictionary[String, PixelCanvas] = {}
	out["hud/rpm_arc.png"] = rpm_sheet()
	out["hud/speed_panel.png"] = bezel_panel(SPEED_PANEL, true)
	out["hud/gear_box.png"] = bezel_panel(GEAR_BOX, false)
	out["hud/lcd_red.png"] = digit_sheet(LCD_RED)
	out["hud/lcd_amber.png"] = digit_sheet(LCD_AMBER)
	out["hud/shift_up.png"] = shift_arrow()
	out["hud/fuel_frame.png"] = fuel_frame()
	out["hud/fuel_on.png"] = fuel_segments(true)
	out["hud/fuel_off.png"] = fuel_segments(false)
	out["hud/nitro_full.png"] = bottle(true)
	out["hud/nitro_empty.png"] = bottle(false)
	out["hud/lap_flag.png"] = lap_flag()
	out["hud/dot_own.png"] = map_dot(YELLOW_RAMP, 3)
	out["hud/dot_rival.png"] = map_dot(RED_RAMP, 3)
	out["hud/dot_field.png"] = map_dot(OFF_RAMP, 1)
	return out


# === conta-giros ============================================================================

## Comprimento da curva medido no raio do meio (px).
static func _curve_length() -> float:
	return (RPM_R_IN + RPM_R_OUT) * 0.5 * deg_to_rad(90.0 - RPM_START_DEG)


## Onde fica o pixel (x, y) do quadro no arco: [segmento ou -1, fileira 0 (de fora) ..,
## dentro da faixa com contorno]. Fileira -1 = contorno de fora, 6 = contorno de dentro.
## Na reta, cada segmento tem 2 colunas acesas e 1 de vão; na curva, o vão é o último terço.
static func rpm_cell(x: int, y: int) -> Dictionary:
	var p := Vector2(x + 0.5, y + 0.5)
	var r: float
	var seg := -1
	var gap := false
	var s_pos: float
	if p.x <= RPM_CENTER.x:
		var d := p - RPM_CENTER
		r = d.length()
		var a := rad_to_deg(atan2(-d.y, -d.x))
		var pitch := (90.0 - RPM_START_DEG) / RPM_CURVE_SEGMENTS
		s_pos = (a - RPM_START_DEG) / pitch
		seg = floori(s_pos)
		# vão de ~1 px em qualquer raio (como na reta): mede o resto do segmento em pixels
		var rest_px := (1.0 - (s_pos - seg)) * deg_to_rad(pitch) * r
		gap = rest_px < 1.05
	else:
		r = RPM_CENTER.y - p.y
		var col := x - int(RPM_CENTER.x)
		s_pos = RPM_CURVE_SEGMENTS + col / 3.0
		seg = RPM_CURVE_SEGMENTS + col / 3
		gap = col % 3 == 2
	var row := floori(RPM_R_OUT - r)
	var in_band := r >= RPM_R_IN and r < RPM_R_OUT and seg >= 0 and seg < RPM_SEGMENTS
	var in_plate := r >= RPM_R_IN - 1.0 and r < RPM_R_OUT + 1.0 and s_pos >= -0.35 and s_pos < RPM_SEGMENTS
	return {"segment": seg if in_band and not gap else -1, "row": row, "plate": in_plate, "s": s_pos}


## Índice da faixa de cor do segmento `i` (RPM_STOPS).
static func rpm_stop(i: int) -> int:
	var f := (i + 0.5) / RPM_SEGMENTS
	for k in RPM_STOPS.size():
		if f < RPM_STOPS[k]:
			return k
	return RPM_STOPS.size() - 1


## Um quadro: `lit` segmentos acesos; `flash` acende a zona vermelha no brilho máximo.
static func rpm_frame(lit: int, flash: bool = false) -> PixelCanvas:
	var c := PixelCanvas.new(RPM_FRAME.x, RPM_FRAME.y)
	for y in RPM_FRAME.y:
		for x in RPM_FRAME.x:
			var cell := rpm_cell(x, y)
			if not cell.plate:
				continue
			var seg: int = cell.segment
			if seg < 0:
				# contorno/vãos: tinta; o contorno de fora da faixa vermelha fica vinho
				var red_edge: bool = cell.row < 0 and (cell.s / RPM_SEGMENTS) >= RPM_REDLINE
				c.set_px(x, y, Pal.RED_DARK if red_edge else Pal.INK)
				continue
			c.set_px(x, y, _rpm_px(seg, cell.row, lit, flash))
	return c


## Cor de um pixel aceso/apagado: fileira de fora na luz, miolo no corpo, de dentro na
## sombra; a ponta (último aceso) com a luz no brilho e o corpo na luz.
static func _rpm_px(seg: int, row: int, lit: int, flash: bool) -> int:
	var k := rpm_stop(seg)
	var rows := int(RPM_R_OUT - RPM_R_IN)
	if seg >= lit and not (flash and k == RPM_STOPS.size() - 1):
		var off: Array = RPM_OFF_RAMPS[k]
		if row == 0:
			return off[2]
		return off[0] if row == rows - 1 else off[1]
	var ramp: Array = RPM_RAMPS[k]
	var tip := seg == lit - 1 or (flash and k == RPM_STOPS.size() - 1)
	if row == 0:
		return ramp[3] if tip else ramp[2]
	if row == 1:
		return ramp[2] if tip else ramp[1]
	if row == rows - 1:
		return ramp[0]
	return ramp[2] if tip and row == 2 else ramp[1]


static func rpm_sheet() -> PixelCanvas:
	var frames := RPM_FLASH_FRAME + 1
	var rows := ceili(float(frames) / RPM_SHEET_COLUMNS)
	var c := PixelCanvas.new(RPM_FRAME.x * RPM_SHEET_COLUMNS, RPM_FRAME.y * rows)
	for f in frames:
		var frame := rpm_frame(RPM_SEGMENTS, true) if f == RPM_FLASH_FRAME else rpm_frame(f)
		var at := Sheet.rpm_region(f).position
		c.blit(frame, at.x, at.y)
	return c


# === mostradores ===========================================================================

## Moldura com bisel de metal (luz em cima/à esquerda, sombra embaixo/à direita), cantos
## arredondados, fundo de vidro escuro com um reflexo diagonal no canto de cima.
static func bezel_panel(size: Vector2i, glare: bool) -> PixelCanvas:
	var c := PixelCanvas.new(size.x, size.y)
	var r := Rect2i(Vector2i.ZERO, size)
	c.frame_rect(r, Pal.INK)
	var b := r.grow(-1)
	c.hline(b.position.x, b.end.x - 1, b.position.y, Pal.GREY_LIGHT)
	c.vline(b.position.x, b.position.y, b.end.y - 1, Pal.GREY_LIGHT)
	c.hline(b.position.x, b.end.x - 1, b.end.y - 1, Pal.GREY_DARK)
	c.vline(b.end.x - 1, b.position.y, b.end.y - 1, Pal.GREY_DARK)
	# quinas do bisel em meio-tom (a luz faz a curva) e o brilho no canto da luz
	c.set_px(b.end.x - 1, b.position.y, Pal.GREY)
	c.set_px(b.position.x, b.end.y - 1, Pal.GREY)
	c.set_px(b.position.x + 1, b.position.y, Pal.WHITE)
	c.set_px(b.position.x, b.position.y + 1, Pal.WHITE)
	var inner := b.grow(-1)
	c.frame_rect(inner, Pal.INK)
	c.fill_rect(inner.grow(-1), Pal.NIGHT_SKY_TOP)
	if glare:
		# reflexo do vidro: faixa diagonal de 2 px no terço da esquerda
		var g := inner.grow(-1)
		for y in g.size.y:
			for w in 2:
				var x := g.position.x + 9 + (g.size.y - 1 - y) / 2 + w
				if g.has_point(Vector2i(x, g.position.y + y)) and y < g.size.y / 2 + 2:
					c.set_px(x, g.position.y + y, Pal.NIGHT_SKY)
	# cantos arredondados
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(size.x - 1, 0), Vector2i(0, size.y - 1), Vector2i(size.x - 1, size.y - 1)]:
		c.set_px(corner.x, corner.y, PixelCanvas.TRANSPARENT)
	return c


## Pixels de cada segmento num dígito 9×14 (2 px de espessura, pontas chanfradas).
static func segment_pixels(seg: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match seg:
		"a", "g", "d":
			var y0: int = {"a": 0, "g": 6, "d": 12}[seg]
			for x in range(2, 7):
				out.append(Vector2i(x, y0))
				out.append(Vector2i(x, y0 + 1))
			# chanfro: a fileira de fora 1 px mais curta de cada lado
			var outer := y0 if seg != "d" else y0 + 1
			if seg == "g":
				outer = -1
			if outer >= 0:
				out.erase(Vector2i(2, outer))
				out.erase(Vector2i(6, outer))
		"f", "b", "e", "c":
			var x0: int = 0 if seg in ["f", "e"] else 7
			var top: bool = seg in ["f", "b"]
			var y_from := 1 if top else 8
			var y_to := 5 if top else 12
			for y in range(y_from, y_to + 1):
				out.append(Vector2i(x0, y))
				out.append(Vector2i(x0 + 1, y))
			# chanfro nas pontas (coluna de fora mais curta)
			var outer_x := x0 if seg in ["f", "e"] else x0 + 1
			out.erase(Vector2i(outer_x, y_from))
			out.erase(Vector2i(outer_x, y_to))
	return out


## Um dígito: fantasma de todos os segmentos e os acesos por cima com luz na fileira /
## coluna de cima-esquerda e um ponto de brilho.
static func digit(d: int, ramp: Array[int]) -> PixelCanvas:
	var c := PixelCanvas.new(DIGIT.x, DIGIT.y)
	for seg in "abcdefg":
		for p in segment_pixels(seg):
			c.set_px(p.x, p.y, ramp[0])
	if d < 0 or d > 9:
		return c
	for seg in SEVEN[d]:
		var pts := segment_pixels(seg)
		var horizontal := seg in ["a", "g", "d"]
		var min_v := 99
		for p in pts:
			min_v = mini(min_v, p.y if horizontal else p.x)
		for p in pts:
			var on_light := (p.y if horizontal else p.x) == min_v
			c.set_px(p.x, p.y, ramp[2] if on_light else ramp[1])
		# brilho: 2 px no começo da fileira/coluna de luz (luz de cima à esquerda)
		var light: Array[Vector2i] = []
		for p in pts:
			if (p.y if horizontal else p.x) == min_v:
				light.append(p)
		light.sort_custom(func(u: Vector2i, v: Vector2i) -> bool: return u.x + u.y < v.x + v.y)
		c.set_px(light[0].x, light[0].y, ramp[3])
		c.set_px(light[1].x, light[1].y, ramp[3])
	return c


static func digit_sheet(ramp: Array[int]) -> PixelCanvas:
	var c := PixelCanvas.new(DIGIT.x * (DIGIT_BLANK + 1), DIGIT.y)
	for d in DIGIT_BLANK + 1:
		c.blit(digit(d if d < DIGIT_BLANK else -1, ramp), d * DIGIT.x, 0)
	return c


## Seta de "troque a marcha": verde vivo com contorno, ponta na luz.
static func shift_arrow() -> PixelCanvas:
	var c := PixelCanvas.new(7, 7)
	var shape: Array[String] = [".......", "...#...", "..###..", ".#####.", "..###..", "..###..", "......."]
	for y in shape.size():
		for x in 7:
			if shape[y][x] == "#":
				var col := Pal.GREEN_HI if y <= 2 else (Pal.GREEN_LIGHT if x <= 3 else Pal.GREEN)
				c.set_px(x, y, col)
	c.outline(Pal.INK, false)
	return c


# === combustível ===========================================================================

## Tubo do combustível: "F" em cima e "E" embaixo (fonte pequena com contorno), bisel de
## metal, vidro escuro e a marca da reserva (25%) em vermelho no bisel dos dois lados.
static func fuel_frame() -> PixelCanvas:
	var c := PixelCanvas.new(FUEL_SIZE.x, FUEL_SIZE.y)
	_small_text(c, Vector2i(4, 1), "F", Pal.WHITE, Pal.GREY_LIGHT)
	_small_text(c, Vector2i(4, FUEL_TUBE.end.y + 1), "E", Pal.TAIL_LIGHT, Pal.RED)
	var t := FUEL_TUBE
	c.frame_rect(t, Pal.INK)
	var b := t.grow(-1)
	c.vline(b.position.x, b.position.y, b.end.y - 1, Pal.GREY_LIGHT)
	c.hline(b.position.x, b.end.x - 1, b.position.y, Pal.GREY_LIGHT)
	c.vline(b.end.x - 1, b.position.y, b.end.y - 1, Pal.GREY_DARK)
	c.hline(b.position.x, b.end.x - 1, b.end.y - 1, Pal.GREY_DARK)
	c.set_px(b.position.x, b.position.y, Pal.WHITE)
	c.set_px(b.end.x - 1, b.position.y, Pal.GREY)
	c.set_px(b.position.x, b.end.y - 1, Pal.GREY)
	var glass := b.grow(-1)
	c.fill_rect(glass, Pal.INK)
	for corner: Vector2i in [t.position, Vector2i(t.end.x - 1, t.position.y), Vector2i(t.position.x, t.end.y - 1), t.end - Vector2i.ONE]:
		c.set_px(corner.x, corner.y, PixelCanvas.TRANSPARENT)
	# reserva: entre o 3º e o 4º segmento de baixo
	var reserve_y := FUEL_FILL.end.y - roundi(FUEL_SEGMENTS * 0.25) * 3
	c.set_px(b.position.x, reserve_y, Pal.RED)
	c.set_px(b.end.x - 1, reserve_y, Pal.RED)
	return c


## Rampa (sombra, corpo, luz) do segmento de combustível `i` (0 = o de baixo).
static func fuel_ramp(i: int, lit: bool) -> Array[int]:
	var f := (i + 0.5) / FUEL_SEGMENTS
	if not lit:
		if f < 0.25:
			return [Pal.INK, Pal.CAR_RED_SHADOW, Pal.RED_DARK]
		if f < 0.5:
			return [Pal.INK, Pal.OFF_OLIVE, Pal.OFF_OLIVE_LIGHT]
		return [Pal.INK, Pal.NIGHT_GREEN, Pal.GREEN_DARK]
	if f < 0.15:
		return [Pal.CAR_RED_SHADOW, Pal.RED, Pal.TAIL_LIGHT]
	if f < 0.25:
		return [Pal.RED_DARK, Pal.ORANGE, Pal.AMBER]
	if f < 0.38:
		return [Pal.YELLOW_DARK, Pal.AMBER, Pal.YELLOW]
	if f < 0.5:
		return [Pal.YELLOW_DARK, Pal.YELLOW, Pal.SUN]
	if f < 0.62:
		return [Pal.OLIVE, Pal.LIME, Pal.GREEN_HI]
	return [Pal.GREEN_DARK, Pal.GREEN, Pal.GREEN_LIGHT]


## Só os segmentos (o vidro do tubo fica no quadro); 5 × 2 a cada 3 px, de baixo para cima.
static func fuel_segments(lit: bool) -> PixelCanvas:
	var c := PixelCanvas.new(FUEL_FILL.size.x, FUEL_FILL.size.y)
	for i in FUEL_SEGMENTS:
		var ramp := fuel_ramp(i, lit)
		var y := FUEL_FILL.size.y - 1 - i * 3 - 1
		c.hline(0, FUEL_FILL.size.x - 1, y, ramp[2])
		c.hline(0, FUEL_FILL.size.x - 1, y + 1, ramp[1])
		c.set_px(FUEL_FILL.size.x - 1, y + 1, ramp[0])
		c.set_px(FUEL_FILL.size.x - 2, y + 1, ramp[0])
	return c


# === nitro =================================================================================

## Garrafa de nitro em pé (8 × 18 + contorno): manopla vermelha da válvula, haste e colar
## cromados, ombro arredondado, corpo cilíndrico (luz, brilho especular, corpo, sombra,
## sombra funda), rótulo branco com a faixa vermelha e o anel da base.
static func bottle(full: bool) -> PixelCanvas:
	var c := PixelCanvas.new(BOTTLE_SIZE.x, BOTTLE_SIZE.y)
	var body: Array[int] = NITRO_BODY if full else EMPTY_BODY
	# manopla da válvula (em T) e haste
	c.hline(2, 6, 1, Pal.RED if full else Pal.RED_DARK)
	c.set_px(2, 1, Pal.TAIL_LIGHT if full else Pal.RED)
	c.set_px(6, 1, Pal.RED_DARK if full else Pal.CAR_RED_SHADOW)
	c.set_px(4, 2, Pal.GREY_LIGHT)
	c.set_px(5, 2, Pal.GREY)
	# colar cromado
	c.hline(3, 6, 3, Pal.GREY)
	c.set_px(3, 3, Pal.WHITE)
	c.set_px(6, 3, Pal.GREY_DARK)
	# ombro: 4 px, depois o corpo inteiro (6 px)
	var shoulder: Array[int] = [body[0], body[1], body[3], body[4]]
	for k in 4:
		c.set_px(3 + k, 4, shoulder[k])
	# corpo cilíndrico
	for y in range(5, 17):
		for k in 6:
			c.set_px(2 + k, y, body[k])
	# rótulo (2 fileiras brancas + faixa vermelha), seguindo a mesma luz do cilindro
	var label_light: Array[int] = [Pal.GREY_LIGHT, Pal.WHITE, Pal.WHITE, Pal.CAR_WHITE_LIGHT, Pal.GREY_LIGHT, Pal.GREY]
	var label_dim: Array[int] = [Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.GREY_DARK]
	var stripe_full: Array[int] = [Pal.TAIL_LIGHT, Pal.CAR_RED_HI, Pal.TAIL_LIGHT, Pal.RED, Pal.RED_DARK, Pal.CAR_RED_SHADOW]
	var stripe_dim: Array[int] = [Pal.RED, Pal.TAIL_LIGHT, Pal.RED, Pal.RED_DARK, Pal.CAR_RED_SHADOW, Pal.CAR_RED_SHADOW]
	var lab: Array[int] = label_light if full else label_dim
	var stripe: Array[int] = stripe_full if full else stripe_dim
	for k in 6:
		c.set_px(2 + k, 9, lab[k])
		c.set_px(2 + k, 10, stripe[k])
		c.set_px(2 + k, 11, lab[k])
	# anel da base
	for k in 6:
		c.set_px(2 + k, 17, [Pal.GREY, Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.GREY_DARK, Pal.ASPHALT_DARK][k])
	if not full:
		# vazia: um nível de gás congelado no fundo (gelo claro) mostra que esvaziou
		c.set_px(3, 15, Pal.SNOW_SHADE)
		c.set_px(4, 15, Pal.SNOW_SHADE)
	c.outline(Pal.INK, false)
	return c


## Bandeira quadriculada no mastro (contador de voltas).
static func lap_flag() -> PixelCanvas:
	var c := PixelCanvas.new(FLAG_SIZE.x, FLAG_SIZE.y)
	c.vline(1, 1, 9, Pal.GREY_LIGHT)
	c.set_px(1, 1, Pal.SUN)
	for y in range(1, 6):
		for x in range(2, 9):
			var check := ((x - 2) / 2 + (y - 1) / 2) % 2 == 0
			# ondulação: a ponta de baixo da bandeira desce 1 px no meio
			c.set_px(x, y + (1 if x >= 5 and x <= 6 else 0), Pal.WHITE if check else Pal.INK)
	c.outline(Pal.INK, false)
	return c


## Ponto do mini-mapa: miolo de `core` px com contorno INK (lê em cima do traço branco);
## os grandes com a quina de cima-esquerda no brilho e a de baixo-direita na sombra.
static func map_dot(ramp: Array[int], core: int) -> PixelCanvas:
	var c := PixelCanvas.new(core + 2, core + 2)
	c.fill_rect(Rect2i(1, 1, core, core), ramp[1] if core > 1 else ramp[3])
	if core > 1:
		c.hline(1, core, 1, ramp[2])
		c.set_px(1, 1, ramp[3])
		c.set_px(core, core, ramp[0])
	# contorno só nos 4 vizinhos: os cantos ficam abertos e o ponto fica redondo
	c.outline(Pal.INK, false)
	return c


## Texto pequeno (3×5) em duas tonalidades (luz em cima) com contorno INK.
static func _small_text(c: PixelCanvas, at: Vector2i, text: String, light: int, body: int) -> void:
	var tmp := PixelCanvas.new(Glyphs.text_width(text) + 2, 7)
	Glyphs.draw_text(tmp, Vector2i(1, 1), text, body)
	for x in tmp.width:
		for y in 3:
			if tmp.get_px(x, y) == body:
				tmp.set_px(x, y, light)
	tmp.outline(Pal.INK, true)
	c.blit(tmp, at.x - 1, at.y - 1)
