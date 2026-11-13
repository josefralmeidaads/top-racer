extends GutTest
## Qualidade dos sprites gerados (todos os tamanhos prontos): cada sprite é uma peça só
## (pixels opacos conectados, nada solto ou desconectado) e o contorno externo é inteiro
## em ink, em qualquer tamanho.

const DIRS: Array[String] = ["res://assets/sprites/roadside", "res://assets/sprites/effects"]
const INK := 0


func _sprites() -> Array[String]:
	var out: Array[String] = []
	for root in DIRS:
		for sub in DirAccess.get_directories_at(root):
			for f in DirAccess.get_files_at(root.path_join(sub)):
				if f.get_extension() == "png":
					out.append(root.path_join(sub).path_join(f))
	out.sort()
	return out


func _image(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


## Quantas peças (componentes 8-conectados de pixels opacos) a imagem tem.
static func pieces(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var count := 0
	for y in h:
		for x in w:
			if seen[y * w + x] == 1 or img.get_pixel(x, y).a8 == 0:
				continue
			count += 1
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := p + Vector2i(dx, dy)
						if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
							continue
						if seen[q.y * w + q.x] == 1 or img.get_pixel(q.x, q.y).a8 == 0:
							continue
						seen[q.y * w + q.x] = 1
						stack.append(q)
	return count


func test_existem_sprites_para_verificar() -> void:
	assert_gt(_sprites().size(), 50)


func test_cada_tamanho_e_uma_peca_so() -> void:
	var ruins: Array[String] = []
	for path in _sprites():
		var n := pieces(_image(path))
		if n != 1:
			ruins.append("%s (%d peças)" % [path.trim_prefix("res://assets/sprites/"), n])
	assert_eq(ruins, [] as Array[String], "sprites com pedaços soltos")


func test_contorno_externo_inteiro_em_ink() -> void:
	var ink := TopRacerPalette.color(INK)
	var ruins: Array[String] = []
	for path in _sprites():
		var img := _image(path)
		var falhas := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a8 == 0:
					continue
				var borda := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					# o limite da imagem não conta (o pé dos postes encosta nele)
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and img.get_pixel(q.x, q.y).a8 == 0:
						borda = true
				if borda and not c.is_equal_approx(ink):
					falhas += 1
		if falhas > 0:
			ruins.append("%s (%d px de borda sem contorno)" % [path.trim_prefix("res://assets/sprites/"), falhas])
	assert_eq(ruins, [] as Array[String], "sprites com contorno quebrado")


func test_reducao_nao_parte_traco_fino() -> void:
	# poste de 1 px de corpo com travessa, contornado como os sprites do jogo
	var c := PixelCanvas.new(16, 64)
	c.vline(8, 6, 63, TopRacerPalette.BROWN)
	c.hline(2, 13, 8, TopRacerPalette.BROWN)
	c.outline(INK)
	assert_eq(c.pieces(), 1)
	for f in [0.75, 0.5, 0.375, 0.25, 0.19, 0.125]:
		var r := c.reduced(roundi(16 * f), roundi(64 * f), INK)
		assert_eq(r.pieces(), 1, "poste inteiro a %d%%" % roundi(f * 100))
