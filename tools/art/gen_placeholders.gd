extends SceneTree
## Gera a arte placeholder do deserto (ADR-0006): determinística, paleta fixa, sem
## anti-aliasing nem gradiente suave. A arte final (ticket 14) substitui estes PNGs
## mantendo nomes e tamanhos (ver assets/sprites/README.md).
##
## Rodar na raiz do projeto:
##   godot --headless --path . -s res://tools/art/gen_placeholders.gd

const OUT := "res://assets/sprites/"

const SKY := [Color8(43, 95, 179), Color8(63, 127, 208), Color8(100, 163, 230), Color8(156, 201, 242)]
const DUNE_FAR := Color8(201, 154, 91)
const DUNE_NEAR := Color8(168, 116, 63)
const CACTUS := Color8(60, 138, 58)
const CACTUS_DARK := Color8(42, 102, 41)
const CACTUS_LIGHT := Color8(89, 169, 87)
const POST := Color8(74, 74, 74)
const BOARD := Color8(242, 194, 48)
const BOARD_EDGE := Color8(184, 138, 20)
const INK := Color8(30, 30, 30)
const WHITE := Color8(242, 242, 242)
const RED := Color8(200, 48, 44)


func _init() -> void:
	_save(_sky(), "sky_desert.png")
	_save(_dunes(), "dunes_desert.png")
	_save(_cactus(), "cactus.png")
	var sign_right := _curve_sign()
	_save(sign_right, "sign_curve_right.png")
	var sign_left := sign_right.duplicate() as Image
	sign_left.flip_x()
	_save(sign_left, "sign_curve_left.png")
	_save(_pit_sign(), "sign_pits.png")
	print("placeholders gerados em ", OUT)
	quit()


func _save(img: Image, file: String) -> void:
	var err := img.save_png(ProjectSettings.globalize_path(OUT + file))
	assert(err == OK, "falhou ao salvar " + file)


func _new(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## Céu em faixas chapadas, mais claro perto do horizonte (embaixo). 256×96.
func _sky() -> Image:
	var img := _new(256, 96)
	var bands := [40, 24, 18, 14]
	var y := 0
	for i in bands.size():
		img.fill_rect(Rect2i(0, y, 256, bands[i]), SKY[i])
		y += bands[i]
	return img


## Silhueta de dunas que repete a cada 512 px (senos de período inteiro). 512×20.
func _dunes() -> Image:
	var img := _new(512, 20)
	for x in 512:
		var t := TAU * x / 512.0
		var far := 9.0 + 4.0 * sin(t * 2.0) + 2.0 * sin(t * 5.0 + 1.0)
		var near := 4.0 + 3.0 * sin(t * 3.0 + 2.0) + 1.5 * sin(t * 7.0)
		for y in 20:
			var height := 20 - y
			if height <= roundi(near):
				img.set_pixel(x, y, DUNE_NEAR)
			elif height <= roundi(far):
				img.set_pixel(x, y, DUNE_FAR)
	return img


## Cacto de dois braços. 16×32, base no pé da imagem.
func _cactus() -> Image:
	var img := _new(16, 32)
	_pillar(img, 6, 2, 4, 30)
	_pillar(img, 1, 9, 3, 9)
	img.fill_rect(Rect2i(1, 17, 6, 3), CACTUS)
	_pillar(img, 12, 6, 3, 9)
	img.fill_rect(Rect2i(9, 13, 6, 3), CACTUS)
	return img


func _pillar(img: Image, x: int, y: int, w: int, h: int) -> void:
	img.fill_rect(Rect2i(x, y, w, h), CACTUS)
	img.fill_rect(Rect2i(x, y, 1, h), CACTUS_LIGHT)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), CACTUS_DARK)


## Placa amarela com chevron preto apontando para a direita, num poste. 16×24.
func _curve_sign() -> Image:
	var img := _new(16, 24)
	img.fill_rect(Rect2i(7, 12, 2, 12), POST)
	img.fill_rect(Rect2i(0, 0, 16, 13), BOARD_EDGE)
	img.fill_rect(Rect2i(1, 1, 14, 11), BOARD)
	for i in 5:
		img.fill_rect(Rect2i(4 + i, 2 + i, 3, 1), INK)
		img.fill_rect(Rect2i(4 + i, 10 - i, 3, 1), INK)
	return img


## Placa "PIT" branca com borda vermelha, em dois postes. 24×24.
func _pit_sign() -> Image:
	var img := _new(24, 24)
	img.fill_rect(Rect2i(3, 12, 2, 12), POST)
	img.fill_rect(Rect2i(19, 12, 2, 12), POST)
	img.fill_rect(Rect2i(0, 0, 24, 13), RED)
	img.fill_rect(Rect2i(1, 1, 22, 11), WHITE)
	var glyphs := {
		"P": ["111", "101", "111", "100", "100"],
		"I": ["111", "010", "010", "010", "111"],
		"T": ["111", "010", "010", "010", "010"],
	}
	var x := 5
	for ch in "PIT":
		var rows: Array = glyphs[ch]
		for gy in rows.size():
			for gx in 3:
				if rows[gy][gx] == "1":
					img.fill_rect(Rect2i(x + gx * 2, 2 + gy * 2 - 1, 2, 2), INK)
		x += 6
	return img
