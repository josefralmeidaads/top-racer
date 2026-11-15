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
## nome -> [cor do traço, escala]
const FONTS: Dictionary[String, Array] = {
	"hud_white": [Pal.WHITE, 1],
	"hud_red": [Pal.RED, 1],
	"hud_yellow": [Pal.YELLOW, 1],
	"hud_big": [Pal.YELLOW, 2],
}


func _init() -> void:
	for font_name: String in FONTS:
		var spec: Array = FONTS[font_name]
		write(font_name, spec[0], spec[1])
	print("fontes do HUD: %d (%d glifos cada)" % [FONTS.size(), Glyphs.HUD.size()])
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


## Um glifo com contorno, no canto do quadro dele (as maiúsculas encostam embaixo).
static func glyph(ch: String, colour: int, scale: int) -> Canvas:
	var size := cell_size(scale)
	var c := Canvas.new(size.x, size.y)
	var rows: Array = Glyphs.HUD[ch]
	var top := (ROWS - rows.size()) * scale + 1
	for gy: int in rows.size():
		var row: String = rows[gy]
		for gx: int in row.length():
			if row[gx] == "#":
				c.fill_rect(Rect2i(1 + gx * scale, top + gy * scale, scale, scale), colour)
	c.outline(Pal.INK, true)
	return c


static func write(font_name: String, colour: int, scale: int) -> void:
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
