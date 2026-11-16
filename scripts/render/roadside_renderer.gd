class_name RoadsideRenderer
extends Node2D
## Desenha os objetos de beira (e a palha seca) de longe para perto, cada um num
## retângulo de PIXELS INTEIROS com amostragem nearest: cada pixel da arte vira sempre o
## mesmo número de pixels da tela, então os contornos não se desencontram (o mesmo método
## do scanline-racer). Antes de cada objeto, a sombra dele no chão: uma elipse achatada
## sob o "pé" do sprite, para o lado oposto à luz (a arte é iluminada do alto à
## esquerda), que deixa o objeto cravado no chão. A RoadView decide o que vai onde.

## Cor da sombra no chão.
var shadow_color: Color = Color.BLACK
## Comprimento da sombra (1 = sol alto; a tarde estica).
var shadow_stretch: float = 1.0

var _items: Array[Item] = []
var _count: int = 0
## Pé de cada textura (primeira e última coluna opaca nas 2 linhas de baixo), calculado
## uma vez.
var _feet: Dictionary[Texture2D, Vector2i] = {}
var _last_full := Rect2i()
## Imagem de cada textura (para recortar), lida uma vez.
var _images: Dictionary[Texture2D, Image] = {}
## Textura recortada de cada item (reaproveitada entre quadros) e quantos foram recortados.
var _masked: Array[ImageTexture] = []
var _masked_count: int = 0
var _masked_rect := Rect2i()
## Anota o que recortou o último sprite (só nas prévias: monta texto).
var record_cutters: bool = false
var _last_cutters: PackedStringArray = []


class Item:
	var texture: Texture2D
	var dest: Rect2i
	var src: Rect2
	var shadow: Rect2i
	var clip_y: int
	## Distância da câmera (m): quem está mais perto cobre quem está mais longe.
	var depth_m: float


## Retângulo de tela de uma textura de `tex` px na escala `scale`, com o centro do pé em
## (x, ground_y): tamanho arredondado para pixels inteiros.
static func screen_rect(tex: Vector2i, scale: float, x: float, ground_y: float) -> Rect2i:
	var size := Vector2i(roundi(tex.x * scale), roundi(tex.y * scale))
	var bottom := roundi(ground_y)
	return Rect2i(roundi(x) - (size.x >> 1), bottom - size.y, size.x, size.y)


## Parte de `full` acima de `clip_y` (o que está abaixo é coberto pela pista da frente).
static func drawn_rect(full: Rect2i, clip_y: float) -> Rect2i:
	var height := clampi(floori(clip_y) - full.position.y, 0, full.size.y)
	return Rect2i(full.position, Vector2i(full.size.x, height))


## Região da textura mostrada em `drawn` quando a textura inteira ocupa `full`: as linhas
## de cima, na proporção das linhas desenhadas.
static func source_rect(tex: Vector2i, full: Rect2i, drawn: Rect2i) -> Rect2:
	var rows := float(tex.y) * drawn.size.y / full.size.y if full.size.y > 0 else 0.0
	return Rect2(0.0, 0.0, tex.x, rows)


## Sombra elíptica sob o pé (`foot` = primeira e última coluna da textura que tocam o
## chão), deslocada para a direita, colada na base de `full`. `stretch` > 1 estica a
## sombra só para a direita (sol baixo da tarde), com a mesma altura.
static func shadow_rect(full: Rect2i, tex: Vector2i, foot: Vector2i, stretch: float = 1.0) -> Rect2i:
	var s := float(full.size.x) / tex.x
	var x0 := full.position.x + foot.x * s
	var x1 := full.position.x + (foot.y + 1) * s
	var w := maxi(4, roundi((x1 - x0) * 1.6) + 2)
	var h := clampi(roundi(w * 0.22), 2, 12)
	var cx := (x0 + x1) / 2.0 + w * 0.2
	var left := roundi(cx - w / 2.0)
	return Rect2i(left, full.end.y + 1 - h, maxi(w, roundi(w * stretch)), h)


func clear() -> void:
	_count = 0
	_masked_count = 0


## Acrescenta um sprite com o pé em (x, ground_y), escala `scale`, cortado em `clip_y`.
## Devolve false se ele não aparece (todo atrás do morro).
func add(texture: Texture2D, scale: float, x: float, ground_y: float, clip_y: float, with_shadow: bool = true, depth_m: float = 0.0) -> bool:
	var tex := Vector2i(texture.get_size())
	var full := screen_rect(tex, scale, x, ground_y)
	var drawn := drawn_rect(full, clip_y)
	if not drawn.has_area():
		return false
	if _count == _items.size():
		_items.append(Item.new())
	var item := _items[_count]
	item.texture = texture
	item.dest = drawn
	item.src = source_rect(tex, full, drawn)
	item.shadow = shadow_rect(full, tex, _foot(texture), shadow_stretch) if with_shadow else Rect2i()
	item.clip_y = floori(clip_y)
	item.depth_m = depth_m
	_count += 1
	_last_full = full
	return true


## Retângulo inteiro (sem o corte do morro) e o desenhado do último sprite aceito por add().
func last_full_rect() -> Rect2i:
	return _last_full


func last_drawn_rect() -> Rect2i:
	return _items[_count - 1].dest if _count > 0 else Rect2i()


## Os sprites já aceitos que estão mais perto que `depth_m` e cobrem parte de `rect`.
func occluders_of(rect: Rect2i, depth_m: float) -> Array[Item]:
	var out: Array[Item] = []
	for i in _count:
		var item := _items[i]
		if item.depth_m < depth_m and item.dest.intersects(rect):
			out.append(item)
	return out


## Recorta o último sprite aceito por add() onde os `occluders` (sprites de outro renderer,
## mais perto da câmera) têm tinta: ele fica atrás deles, pixel a pixel, como no original.
func cut_last(occluders: Array[Item]) -> void:
	if _count == 0 or occluders.is_empty():
		return
	var item := _items[_count - 1]
	var img := _image_of(item.texture).get_region(Rect2i(item.src))
	if img.get_size() != item.dest.size:
		img.resize(item.dest.size.x, item.dest.size.y, Image.INTERPOLATE_NEAREST)
	var cleared := 0
	_last_cutters.clear()
	for o in occluders:
		var n := mask_image(img, item.dest, _image_of(o.texture), o.dest, o.src)
		if n > 0 and record_cutters:
			_last_cutters.append("%s %s %s %d" % [o.texture.resource_path.get_base_dir().get_file() + "/" + o.texture.resource_path.get_file() if o.texture.resource_path != "" else o.texture.get_class(), o.dest, o.src, n])
		cleared += n
	if cleared == 0:
		return
	while _masked.size() < _count:
		_masked.append(ImageTexture.new())
	var tex := _masked[_count - 1]
	if tex.get_size() == Vector2(img.get_size()):
		tex.update(img)
	else:
		tex.set_image(img)
	item.texture = tex
	item.src = Rect2(Vector2.ZERO, Vector2(item.dest.size))
	_masked_count += 1
	_masked_rect = item.dest


## Quantos sprites deste quadro foram recortados por outros mais perto, e onde ficou o
## último deles (prévias).
func masked_count() -> int:
	return _masked_count


func last_masked_rect() -> Rect2i:
	return _masked_rect


func last_cutters() -> PackedStringArray:
	return _last_cutters


## Apaga de `img` (desenhada na tela em `at`) os pixels cobertos pela tinta de `occluder`
## (a região `occluder_src` dele, desenhada em `occluder_dest`). Devolve quantos pixels com
## tinta de `img` sumiram.
static func mask_image(img: Image, at: Rect2i, occluder: Image, occluder_dest: Rect2i, occluder_src: Rect2) -> int:
	var overlap := at.intersection(occluder_dest)
	if not overlap.has_area():
		return 0
	var cleared := 0
	var sx := occluder_src.size.x / occluder_dest.size.x
	var sy := occluder_src.size.y / occluder_dest.size.y
	var clear := Color(0, 0, 0, 0)
	for y in range(overlap.position.y, overlap.end.y):
		var ty := clampi(floori(occluder_src.position.y + (y - occluder_dest.position.y + 0.5) * sy), 0, occluder.get_height() - 1)
		for x in range(overlap.position.x, overlap.end.x):
			var tx := clampi(floori(occluder_src.position.x + (x - occluder_dest.position.x + 0.5) * sx), 0, occluder.get_width() - 1)
			if occluder.get_pixel(tx, ty).a > 0.5 and img.get_pixel(x - at.position.x, y - at.position.y).a > 0.5:
				img.set_pixel(x - at.position.x, y - at.position.y, clear)
				cleared += 1
	return cleared


func _image_of(texture: Texture2D) -> Image:
	if not _images.has(texture):
		var img := texture.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_images[texture] = img
	return _images[texture]


func commit() -> void:
	queue_redraw()


func item_count() -> int:
	return _count


func _draw() -> void:
	for i in _count:
		var item := _items[i]
		if item.shadow.has_area():
			_ellipse(item.shadow, item.clip_y)
		draw_texture_rect_region(item.texture, item.dest, item.src)


## Elipse cheia, linha a linha, em pixels inteiros; linhas abaixo de `clip_y` ficam de fora.
func _ellipse(r: Rect2i, clip_y: int) -> void:
	var h := r.size.y
	var cx := r.position.x + r.size.x / 2.0
	for row in h:
		var y := r.position.y + row
		if y >= clip_y:
			break
		var t := (row + 0.5) / h * 2.0 - 1.0
		var half := r.size.x / 2.0 * sqrt(1.0 - t * t)
		var a := roundi(cx - half)
		var b := roundi(cx + half)
		if b > a:
			draw_rect(Rect2(a, y, b - a, 1), shadow_color)


func _foot(texture: Texture2D) -> Vector2i:
	if _feet.has(texture):
		return _feet[texture]
	var img := texture.get_image()
	var foot := Vector2i(0, img.get_width() - 1)
	if img != null:
		var lo := img.get_width()
		var hi := -1
		for y in range(maxi(0, img.get_height() - 2), img.get_height()):
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5:
					lo = mini(lo, x)
					hi = maxi(hi, x)
		if hi >= lo:
			foot = Vector2i(lo, hi)
	_feet[texture] = foot
	return foot
