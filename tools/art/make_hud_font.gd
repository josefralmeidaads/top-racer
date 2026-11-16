extends SceneTree
## Gera as fontes do HUD (ticket 10) a partir de PixelGlyphs.HUD: um atlas PNG por cor e um
## arquivo BMFont (.fnt, texto) que o Godot importa como FontFile. Cada glifo tem contorno
## de 1 px em INK (8 vizinhos) já desenhado, porque fonte de bitmap não tem contorno no
## Godot; por isso há um arquivo por cor de texto. Só cores da paleta. Determinístico.
##
## Rodar (raiz do projeto):  godot --headless --path . -s res://tools/art/make_hud_font.gd
## (o generate.sh roda este script e confere o determinismo de assets/fonts/).

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Canvas := preload("res://scripts/art/pixel_canvas.gd")
const Glyphs := preload("res://scripts/art/pixel_font.gd")

const OUT: String = "res://assets/fonts/"
## Linhas de um glifo com acento (as maiúsculas têm 7 e ficam embaixo).
const ROWS: int = 9
const COLUMNS: int = 16
## nome -> [rampa (brilho, corpo, sombra, sombra funda), escala]. Cada glifo sai em
## degradê vertical (fileira de cima no brilho, as de baixo na sombra: luz de cima, giro de
## matiz para o quente no alto), com contorno INK — o "metal" dos mostradores de arcade.
const FONTS: Dictionary[String, Array] = {
	"hud_white": [[Pal.WHITE, Pal.WHITE, Pal.CAR_WHITE_LIGHT, Pal.GREY_LIGHT], 1],
	"hud_red": [[Pal.CAR_RED_HI, Pal.BRAKE_LIGHT, Pal.RED, Pal.RED], 1],
	"hud_yellow": [[Pal.SUN, Pal.YELLOW, Pal.AMBER, Pal.AMBER], 1],
	"hud_big": [[Pal.SUN, Pal.YELLOW, Pal.AMBER, Pal.ORANGE], 2],
}
## Fontes pequenas (3×5, PixelFont.SMALL) para os rótulos: nome -> [brilho, corpo].
const SMALL_FONTS: Dictionary[String, Array] = {
	"hud_small_grey": [Pal.WHITE, Pal.GREY_LIGHT],
	"hud_small_red": [Pal.TAIL_LIGHT, Pal.RED],
	"hud_small_yellow": [Pal.SUN, Pal.YELLOW],
}


func _init() -> void:
	for font_name: String in FONTS:
		var spec: Array = FONTS[font_name]
		write(font_name, spec[0], spec[1])
	for font_name: String in SMALL_FONTS:
		write_small(font_name, SMALL_FONTS[font_name])
	print("fontes do HUD: %d (%d glifos cada) + %d pequenas" % [FONTS.size(), Glyphs.HUD.size(), SMALL_FONTS.size()])
	quit()


## Ordem estável dos glifos (por código), para o atlas sair sempre igual.
static func chars() -> Array[String]:
	var out: Array[String] = []
	for ch: String in Glyphs.HUD:
		out.append(ch)
	out.sort_custom(func(a: String, b: String) -> bool: return a.unicode_at(0) < b.unicode_at(0))
	return out


static func cell_size(scale: int) -> Vector2i:
	return Vector2i(5 * scale + 2, ROWS * scale + 2)


## Um glifo com contorno, no canto do quadro dele (as maiúsculas encostam embaixo), em
## degradê: 1ª fileira do traço no brilho, as 2 últimas na sombra (a última na funda).
static func glyph(ch: String, ramp: Array, scale: int) -> Canvas:
	var size := cell_size(scale)
	var c := Canvas.new(size.x, size.y)
	var rows: Array = Glyphs.HUD[ch]
	var top := (ROWS - rows.size()) * scale + 1
	var cap_top := (ROWS - 7) * scale + 1
	var cap_rows := 7 * scale
	for gy: int in rows.size():
		var row: String = rows[gy]
		for gx: int in row.length():
			if row[gx] != "#":
				continue
			for sy in scale:
				var py := top + gy * scale + sy
				var k := py - cap_top
				var colour: int = ramp[1]
				if k < scale:
					colour = ramp[0]
				elif k >= cap_rows - scale:
					colour = ramp[3]
				elif k >= cap_rows - 2 * scale:
					colour = ramp[2]
				for sx in scale:
					c.set_px(1 + gx * scale + sx, py, colour)
	c.outline(Pal.INK, true)
	return c


static func write(font_name: String, colour: Array, scale: int) -> void:
	var list := chars()
	var cell := cell_size(scale)
	var rows := ceili(float(list.size()) / COLUMNS)
	var atlas := Canvas.new(cell.x * COLUMNS, cell.y * rows)
	var lines: Array[String] = []
	lines.append('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=0,0 outline=0' % [font_name, cell.y])
	lines.append("common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % [cell.y, cell.y - 1, atlas.width, atlas.height])
	lines.append('page id=0 file="%s.png"' % font_name)
	lines.append("chars count=%d" % list.size())
	for i: int in list.size():
		var at := Vector2i(i % COLUMNS, i / COLUMNS) * cell
		atlas.blit(glyph(list[i], colour, scale), at.x, at.y)
		# avanço = 5 colunas + 1 de espaço; o contorno (1 px de cada lado) cai no espaço
		lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=-1 yoffset=0 xadvance=%d page=0 chnl=15" % [list[i].unicode_at(0), at.x, at.y, cell.x, cell.y, 6 * scale])
	atlas.save_png(OUT + font_name + ".png")
	var f := FileAccess.open(OUT + font_name + ".fnt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


## Fonte pequena: glifos 3×5 de PixelFont.SMALL, as 2 fileiras de cima no brilho, contorno
## INK (8 vizinhos); quadro 5×7, avanço de 4 px.
static func write_small(font_name: String, ramp: Array) -> void:
	var list: Array[String] = []
	for ch: String in Glyphs.SMALL:
		list.append(ch)
	list.sort_custom(func(a: String, b: String) -> bool: return a.unicode_at(0) < b.unicode_at(0))
	var cell := Vector2i(5, 7)
	var rows := ceili(float(list.size()) / COLUMNS)
	var atlas := Canvas.new(cell.x * COLUMNS, cell.y * rows)
	var lines: Array[String] = []
	lines.append('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=0,0 outline=0' % [font_name, cell.y])
	lines.append("common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % [cell.y, cell.y - 1, atlas.width, atlas.height])
	lines.append('page id=0 file="%s.png"' % font_name)
	lines.append("chars count=%d" % list.size())
	for i: int in list.size():
		var at := Vector2i(i % COLUMNS, i / COLUMNS) * cell
		var g := Canvas.new(cell.x, cell.y)
		var glyph_rows: Array = Glyphs.SMALL[list[i]]
		for gy: int in glyph_rows.size():
			for gx: int in String(glyph_rows[gy]).length():
				if String(glyph_rows[gy])[gx] == "#":
					g.set_px(1 + gx, 1 + gy, ramp[0] if gy < 2 else ramp[1])
		g.outline(Pal.INK, true)
		atlas.blit(g, at.x, at.y)
		lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=-1 yoffset=0 xadvance=4 page=0 chnl=15" % [list[i].unicode_at(0), at.x, at.y, cell.x, cell.y])
	atlas.save_png(OUT + font_name + ".png")
	var f := FileAccess.open(OUT + font_name + ".fnt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
