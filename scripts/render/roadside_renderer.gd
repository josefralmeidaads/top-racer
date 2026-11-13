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

var _items: Array[Item] = []
var _count: int = 0
## Pé de cada textura (primeira e última coluna opaca nas 2 linhas de baixo), calculado
## uma vez.
var _feet: Dictionary[Texture2D, Vector2i] = {}
var _last_full := Rect2i()


class Item:
	var texture: Texture2D
	var dest: Rect2i
	var src: Rect2
	var shadow: Rect2i
	var clip_y: int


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
## chão), deslocada para a direita, colada na base de `full`.
static func shadow_rect(full: Rect2i, tex: Vector2i, foot: Vector2i) -> Rect2i:
	var s := float(full.size.x) / tex.x
	var x0 := full.position.x + foot.x * s
	var x1 := full.position.x + (foot.y + 1) * s
	var w := maxi(4, roundi((x1 - x0) * 1.6) + 2)
	var h := clampi(roundi(w * 0.22), 2, 12)
	var cx := (x0 + x1) / 2.0 + w * 0.2
	return Rect2i(roundi(cx - w / 2.0), full.end.y + 1 - h, w, h)


func clear() -> void:
	_count = 0


## Acrescenta um sprite com o pé em (x, ground_y), escala `scale`, cortado em `clip_y`.
## Devolve false se ele não aparece (todo atrás do morro).
func add(texture: Texture2D, scale: float, x: float, ground_y: float, clip_y: float, with_shadow: bool = true) -> bool:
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
	item.shadow = shadow_rect(full, tex, _foot(texture)) if with_shadow else Rect2i()
	item.clip_y = floori(clip_y)
	_count += 1
	_last_full = full
	return true


## Retângulo inteiro (sem o corte do morro) e o desenhado do último sprite aceito por add().
func last_full_rect() -> Rect2i:
	return _last_full


func last_drawn_rect() -> Rect2i:
	return _items[_count - 1].dest if _count > 0 else Rect2i()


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
