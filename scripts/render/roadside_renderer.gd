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
## Tom suave da sombra (penumbra: ponta e bordas da sombra comprida).
var shadow_soft_color: Color = Color.BLACK
## Comprimento da sombra (1 = sol alto; a tarde, de sol baixo à frente, deita a sombra
## vindo para a câmera).
var shadow_stretch: float = 1.0
## Pista desta metade: a sombra nunca pisa no asfalto nem na zebra (dirigibilidade).
var road: RoadRenderer

## Pé escondido até esta quantidade de linhas ainda conta como à vista (arredondamento).
const FOOT_TOLERANCE_PX := 2
## Com o sol baixo, a sombra de contato fica só nestas linhas de baixo (nada acima do pé).
const CONTACT_ROWS_LOW_SUN := 2
## Objetos menores que isto na tela (longe, perto do horizonte) não têm sombra comprida.
const MIN_LONG_SHADOW_PX := 8
## Chão livre entre a sombra e a zebra (px).
const ROAD_MARGIN_PX := 1.0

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
	## Linhas da sombra já recortadas fora da pista: (y, x0, x1, suave 0/1) em sequência.
	var shadow_rows := PackedInt32Array()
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
## sombra só para a direita (mantido para compatibilidade; a tarde usa long_shadow_rows).
static func shadow_rect(full: Rect2i, tex: Vector2i, foot: Vector2i, stretch: float = 1.0) -> Rect2i:
	var s := float(full.size.x) / tex.x
	var x0 := full.position.x + foot.x * s
	var x1 := full.position.x + (foot.y + 1) * s
	var w := maxi(4, roundi((x1 - x0) * 1.6) + 2)
	var h := clampi(roundi(w * 0.22), 2, 12)
	var cx := (x0 + x1) / 2.0 + w * 0.2
	var left := roundi(cx - w / 2.0)
	return Rect2i(left, full.end.y + 1 - h, maxi(w, roundi(w * stretch)), h)


## Linhas da elipse `r` (y, x0, x1, 0) acima de `clip_y`, com o centro em meio pixel
## inteiro: a forma não muda quando o objeto anda (não treme).
static func ellipse_rows(r: Rect2i, clip_y: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var h := r.size.y
	for row in h:
		var y := r.position.y + row
		if y >= clip_y:
			break
		var t := (row + 0.5) / h * 2.0 - 1.0
		var half := floori(r.size.x / 2.0 * sqrt(1.0 - t * t) + 0.5)
		var a := r.position.x + r.size.x / 2 - half
		var b := r.position.x + r.size.x / 2 + half
		if b > a:
			out.append_array([y, a, b, 0])
	return out


## Sombra comprida do sol baixo à frente (tarde): deita no chão vindo para a câmera, a partir
## do pé (`foot_px` = colunas de tela do pé, fim exclusivo), seguindo a perspectiva da linha
## que sai do ponto de fuga (`vanish_x` no horizonte `horizon_y`). Comprimento proporcional à
## altura do objeto e ao `stretch`; afina para a ponta. Linhas (y, x0, x1, suave): miolo
## escuro perto do pé, borda de 1 px e a ponta no tom suave (penumbra). Tudo relativo ao
## pé em pixels inteiros: o objeto andar 1 px move a sombra inteira 1 px (não treme).
## `drift` (opcional): deslocamento x do centro da sombra em cada linha, medido na pista
## desta metade (a linha paralela à beira, que acompanha as curvas); sem ele, a linha que
## sai do ponto de fuga.
## Quantas linhas tem a sombra comprida de um objeto de `full` com o sol em `stretch`.
static func long_shadow_length(full: Rect2i, stretch: float) -> int:
	return maxi(3, roundi(full.size.y * (stretch - 1.0) * 0.3)) if stretch > 1.0 else 0


static func long_shadow_rows(full: Rect2i, foot_px: Vector2i, stretch: float, vanish_x: float, horizon_y: float, drift := PackedFloat32Array()) -> PackedInt32Array:
	var out := PackedInt32Array()
	if stretch <= 1.0:
		return out
	var yb := full.end.y - 1
	var rows := long_shadow_length(full, stretch)
	var w0 := (foot_px.y - foot_px.x) * 1.3 + 2.0
	var c0 := (foot_px.x + foot_px.y) / 2.0
	var k := (c0 - vanish_x) / maxf(1.0, yb - horizon_y)
	for row in rows:
		var t := float(row) / (rows - 1)
		var w := w0 * (1.0 - 0.6 * t)
		if t > 0.8:
			w *= sqrt((1.0 - t) / 0.2) * 0.6 + 0.4
		var c := c0 + (drift[row] if row < drift.size() else k * row)
		var a := floori(c - w / 2.0 + 0.5)
		var b := maxi(a + 1, floori(c + w / 2.0 + 0.5))
		var y := yb + row
		if t > 0.6:
			out.append_array([y, a, b, 1])
		elif t > 0.15 and b - a > 2:
			out.append_array([y, a + 1, b - 1, 0, y, a, a + 1, 1, y, b - 1, b, 1])
		else:
			out.append_array([y, a, b, 0])
	return out


## Trecho `span` (x0, x1) de uma linha de sombra sem a parte que pisa na pista (`road` =
## bordas de fora da pista nessa linha). Objeto à esquerda fica com o que está à esquerda.
static func clip_off_road(span: Vector2i, road_span: Vector2, left_side: bool) -> Vector2i:
	if road_span.x > road_span.y:
		return span
	if left_side:
		return Vector2i(span.x, mini(span.y, floori(road_span.x)))
	return Vector2i(maxi(span.x, ceili(road_span.y)), span.y)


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
	item.clip_y = floori(clip_y)
	item.shadow = shadow_rect(full, tex, _foot(texture)) if with_shadow else Rect2i()
	item.shadow_rows = _shadow_rows(full, tex, _foot(texture), item.clip_y) if with_shadow else PackedInt32Array()
	item.depth_m = depth_m
	_count += 1
	_last_full = full
	return true


## Retângulo inteiro (sem o corte do morro) e o desenhado do último sprite aceito por add().
func last_full_rect() -> Rect2i:
	return _last_full


func last_drawn_rect() -> Rect2i:
	return _items[_count - 1].dest if _count > 0 else Rect2i()


## Recorta o último sprite aceito por add() ao retângulo `rect` (o vão de um túnel na frente
## dele, pistas/08): a textura acompanha o corte e a sombra também. Fora do vão por inteiro, o
## sprite sai e a função devolve false.
func clip_last(rect: Rect2i) -> bool:
	if _count == 0:
		return false
	var item := _items[_count - 1]
	var d := item.dest.intersection(rect)
	if not d.has_area():
		_count -= 1
		return false
	if d != item.dest:
		var k := item.src.size / Vector2(item.dest.size)
		item.src = Rect2(item.src.position + Vector2(d.position - item.dest.position) * k, Vector2(d.size) * k)
		item.dest = d
	var rows := PackedInt32Array()
	var r := item.shadow_rows
	for i in range(0, r.size(), 4):
		var a := maxi(r[i + 1], rect.position.x)
		var b := mini(r[i + 2], rect.end.x)
		if r[i] >= rect.position.y and r[i] < rect.end.y and b > a:
			rows.append_array([r[i], a, b, r[i + 3]])
	item.shadow_rows = rows
	return true


## Retângulos de tela dos sprites deste quadro (testes e prévias).
func item_rects() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for i in _count:
		out.append(_items[i].dest)
	return out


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


## A sombra de um objeto: a elipse de contato no pé e, com o sol baixo, a sombra comprida;
## cada linha recortada fora da pista (do lado do objeto) e acima do morro.
func _shadow_rows(full: Rect2i, tex: Vector2i, foot: Vector2i, clip_y: int) -> PackedInt32Array:
	# sem o pé à vista (morro na frente), sem sombra: nada de sombra solta acima da crista
	if full.end.y - 1 - FOOT_TOLERANCE_PX >= clip_y:
		return PackedInt32Array()
	var long := shadow_stretch > 1.0
	var contact := shadow_rect(full, tex, foot)
	if long:
		# sol à frente: a sombra de contato fica bem embaixo do pé, só nas linhas da base
		contact.position.x -= roundi(contact.size.x * 0.2)
	var rows := ellipse_rows(contact, clip_y)
	if long:
		rows = _rows_from(rows, full.end.y - CONTACT_ROWS_LOW_SUN)
	var s := float(full.size.x) / tex.x
	var foot_px := Vector2i(full.position.x + floori(foot.x * s), full.position.x + floori((foot.y + 1) * s))
	var center: float = road.center_at(full.end.y - 1) if road != null else NAN
	var vanish: float = center if not is_nan(center) else full.get_center().x
	if long and full.size.y >= MIN_LONG_SHADOW_PX:
		var horizon: float = road.horizon_y() if road != null else 0.0
		var drift := PackedFloat32Array()
		var yb := full.end.y - 1
		var hw0: float = road.half_width_at(yb) if road != null else NAN
		if not is_nan(center) and not is_nan(hw0) and hw0 > 0.0:
			# a sombra corre paralela à beira da pista (no mesmo afastamento do pé)
			var c0 := (foot_px.x + foot_px.y) / 2.0
			var off := (c0 - center) / hw0
			var last := 0.0
			for row in long_shadow_length(full, shadow_stretch):
				var cy := road.center_at(yb + row)
				var hy := road.half_width_at(yb + row)
				if not is_nan(cy) and not is_nan(hy):
					last = cy + off * hy - c0
				drift.append(last)
		for v in long_shadow_rows(full, foot_px, shadow_stretch, vanish, horizon, drift):
			rows.append(v)
	if road == null:
		return rows
	var left_side: bool = (foot_px.x + foot_px.y) / 2.0 < vanish
	var out := PackedInt32Array()
	for i in range(0, rows.size(), 4):
		var y := rows[i]
		# 1 px de chão entre a sombra e a zebra, também na linha de cima e na de baixo
		var edge := _widest_edge(y)
		var span := clip_off_road(Vector2i(rows[i + 1], rows[i + 2]), Vector2(edge.x - ROAD_MARGIN_PX, edge.y + ROAD_MARGIN_PX) if edge.x <= edge.y else edge, left_side)
		# na penumbra, pixel solto de 1 px não fica (vira ruído perto do horizonte)
		if span.y - span.x >= (2 if rows[i + 3] == 1 else 1):
			out.append_array([y, span.x, span.y, rows[i + 3]])
	return out


## Bordas da pista na linha `y` somadas às das linhas vizinhas (a sombra não encosta na
## zebra nem na diagonal).
func _widest_edge(y: int) -> Vector2:
	var e := road.edge_span(y)
	for dy: int in [-1, 1]:
		var n := road.edge_span(y + dy)
		if n.x <= n.y:
			e = Vector2(minf(e.x, n.x), maxf(e.y, n.y)) if e.x <= e.y else n
	return e


static func _rows_from(rows: PackedInt32Array, y_min: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(0, rows.size(), 4):
		if rows[i] >= y_min:
			out.append_array([rows[i], rows[i + 1], rows[i + 2], rows[i + 3]])
	return out


func _draw() -> void:
	for i in _count:
		var item := _items[i]
		var r := item.shadow_rows
		for k in range(0, r.size(), 4):
			draw_rect(Rect2(r[k + 1], r[k], r[k + 2] - r[k + 1], 1), shadow_soft_color if r[k + 3] == 1 else shadow_color)
		draw_texture_rect_region(item.texture, item.dest, item.src)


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
