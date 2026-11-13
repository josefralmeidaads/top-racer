class_name PixelCanvas
extends RefCounted
## Indexed pixel canvas for the art generators.
## Every cell holds a palette index or TRANSPARENT; nothing is ever blended,
## so the output can only contain palette colours and full transparency.
## Also hosts the few helpers every generator shares: the ordered-dither
## matrix, dithered colour bands and the seeded RNG.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const TRANSPARENT: int = -1
## 4x4 Bayer matrix, row-major; values 0..15.
const BAYER_4: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const NEIGHBOURS_4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const NEIGHBOURS_8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var width: int
var height: int
var data: PackedInt32Array


func _init(canvas_width: int, canvas_height: int) -> void:
	width = canvas_width
	height = canvas_height
	data = PackedInt32Array()
	data.resize(width * height)
	data.fill(TRANSPARENT)


## The only source of randomness for generators: same seed, same sprite.
static func seeded_rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


## Ordered-dither choice between `low` (level 0) and `high` (level 16) at (x, y).
## The pattern repeats every 4 px in both axes.
static func dither(x: int, y: int, level: int, low: int, high: int) -> int:
	return high if BAYER_4[posmod(y, 4) * 4 + posmod(x, 4)] < level else low


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func set_px(x: int, y: int, c: int) -> void:
	if inside(x, y):
		data[y * width + x] = c


func get_px(x: int, y: int) -> int:
	if inside(x, y):
		return data[y * width + x]
	return TRANSPARENT


func is_opaque(x: int, y: int) -> bool:
	return get_px(x, y) != TRANSPARENT


func fill(c: int) -> void:
	data.fill(c)


func hline(x0: int, x1: int, y: int, c: int) -> void:
	for x: int in range(mini(x0, x1), maxi(x0, x1) + 1):
		set_px(x, y, c)


func vline(x: int, y0: int, y1: int, c: int) -> void:
	for y: int in range(mini(y0, y1), maxi(y0, y1) + 1):
		set_px(x, y, c)


func fill_rect(rect: Rect2i, c: int) -> void:
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			set_px(x, y, c)


## 1 px border just inside `rect`.
func frame_rect(rect: Rect2i, c: int) -> void:
	hline(rect.position.x, rect.end.x - 1, rect.position.y, c)
	hline(rect.position.x, rect.end.x - 1, rect.end.y - 1, c)
	vline(rect.position.x, rect.position.y, rect.end.y - 1, c)
	vline(rect.end.x - 1, rect.position.y, rect.end.y - 1, c)


## Ellipse sampled at pixel centres: (x+0.5, y+0.5) inside ((x-cx)/rx)^2+((y-cy)/ry)^2 <= 1.
func fill_ellipse(cx: float, cy: float, rx: float, ry: float, c: int) -> void:
	for y: int in range(floori(cy - ry) - 1, ceili(cy + ry) + 1):
		for x: int in range(floori(cx - rx) - 1, ceili(cx + rx) + 1):
			var nx: float = (x + 0.5 - cx) / rx
			var ny: float = (y + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				set_px(x, y, c)


## Horizontal colour bands from row `top` down; each band is Vector2i(colour, rows).
## The last `seam_rows` rows of a band dither toward the next band's colour with
## Bayer levels first_level, first_level + level_step, ...
## Pattern x = column + x_origin, so a tiling check can evaluate the pattern one
## period further right and expect identical pixels.
func fill_dithered_bands(top: int, bands: Array[Vector2i], seam_rows: int,
		first_level: int, level_step: int, x_origin: int = 0) -> void:
	var y: int = top
	for i: int in bands.size():
		var colour: int = bands[i].x
		var rows: int = bands[i].y
		var next: int = bands[i + 1].x if i + 1 < bands.size() else colour
		for row: int in rows:
			var into_seam: int = row - (rows - seam_rows)
			for column: int in width:
				var c: int = colour
				if into_seam >= 0 and next != colour:
					c = dither(column + x_origin, y, first_level + into_seam * level_step, colour, next)
				set_px(column, y, c)
			y += 1


## Adds a 1 px outline of colour `c` around every opaque pixel: 4-neighbour by
## default, 8-neighbour (diagonals included) when `diagonals` is true.
func outline(c: int, diagonals: bool = false) -> void:
	var neighbours: Array[Vector2i] = NEIGHBOURS_8 if diagonals else NEIGHBOURS_4
	var source: PackedInt32Array = data.duplicate()
	for y: int in height:
		for x: int in width:
			if source[y * width + x] != TRANSPARENT:
				continue
			for offset: Vector2i in neighbours:
				var nx: int = x + offset.x
				var ny: int = y + offset.y
				if inside(nx, ny) and source[ny * width + nx] != TRANSPARENT:
					data[y * width + x] = c
					break


## Copies opaque pixels of `other` onto this canvas at (ox, oy).
func blit(other: PixelCanvas, ox: int, oy: int) -> void:
	for y: int in other.height:
		for x: int in other.width:
			var v: int = other.get_px(x, y)
			if v != TRANSPARENT:
				set_px(ox + x, oy + y, v)


func mirrored() -> PixelCanvas:
	var out := PixelCanvas.new(width, height)
	for y: int in height:
		for x: int in width:
			out.set_px(width - 1 - x, y, get_px(x, y))
	return out


func scaled(factor: int) -> PixelCanvas:
	var out := PixelCanvas.new(width * factor, height * factor)
	for y: int in out.height:
		for x: int in out.width:
			@warning_ignore("integer_division")
			out.set_px(x, y, get_px(x / factor, y / factor))
	return out


## Nearest-neighbour resample to new_width x new_height (keeps palette indices exact).
func resampled(new_width: int, new_height: int) -> PixelCanvas:
	var out := PixelCanvas.new(new_width, new_height)
	for y: int in new_height:
		for x: int in new_width:
			@warning_ignore("integer_division")
			out.set_px(x, y, get_px(x * width / new_width, y * height / new_height))
	return out


func to_image() -> Image:
	var colors: PackedColorArray = Pal.colors()
	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			var v: int = data[y * width + x]
			img.set_pixel(x, y, Color(0, 0, 0, 0) if v == TRANSPARENT else colors[v])
	return img


func save_png(path: String) -> void:
	var dir: String = path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var err: Error = to_image().save_png(path)
	if err != OK:
		push_error("save_png failed for %s: %s" % [path, error_string(err)])


## Versão reduzida para `new_width`×`new_height`, como um tamanho pré-desenhado de
## cartucho: tira o contorno externo, reduz o corpo escolhendo em cada bloco a cor mais
## frequente e refaz o contorno de 1 px em `outline_colour`. Um bloco fica cheio se ao
## menos um quarto dele tem corpo; se ainda assim o resultado sair em mais pedaços que o
## original, refaz enchendo qualquer bloco com corpo (traços finos engrossam, não se
## partem). O pé continua no pé (os blocos são contados de baixo para cima).
func reduced(new_width: int, new_height: int, outline_colour: int) -> PixelCanvas:
	var out := _reduced(new_width, new_height, outline_colour, 4)
	if out.pieces() != pieces():
		# Em tamanhos minúsculos o traço engrossa em vez de sumir: qualquer corpo no
		# bloco já o preenche.
		out = _reduced(new_width, new_height, outline_colour, 1 << 30)
	return out


## `fill_ratio_inv`: o bloco fica cheio se corpo × fill_ratio_inv >= tamanho do bloco.
func _reduced(new_width: int, new_height: int, outline_colour: int, fill_ratio_inv: int) -> PixelCanvas:
	var body := duplicate_canvas()
	for y: int in height:
		for x: int in width:
			if get_px(x, y) != outline_colour:
				continue
			for offset: Vector2i in NEIGHBOURS_4:
				if not is_opaque(x + offset.x, y + offset.y):
					body.set_px(x, y, TRANSPARENT)
					break
	var out := PixelCanvas.new(new_width, new_height)
	var fx: float = float(width) / new_width
	var fy: float = float(height) / new_height
	for ty: int in new_height:
		var y1: int = height - floori((new_height - 1 - ty) * fy)
		var y0: int = mini(y1 - 1, height - floori((new_height - ty) * fy))
		for tx: int in new_width:
			var x0: int = floori(tx * fx)
			var x1: int = maxi(x0 + 1, floori((tx + 1) * fx))
			var counts: Dictionary[int, int] = {}
			var filled: int = 0
			var total: int = 0
			for y: int in range(y0, y1):
				for x: int in range(x0, x1):
					total += 1
					var v: int = body.get_px(x, y)
					if v != TRANSPARENT:
						filled += 1
						counts[v] = counts.get(v, 0) + 1
			if counts.is_empty() or filled * fill_ratio_inv < total:
				continue
			var best: int = -1
			var best_n: int = -1
			for v: int in counts:
				if counts[v] > best_n or (counts[v] == best_n and v < best):
					best = v
					best_n = counts[v]
			out.set_px(tx, ty, best)
	out.outline(outline_colour)
	return out


func duplicate_canvas() -> PixelCanvas:
	var out := PixelCanvas.new(width, height)
	out.data = data.duplicate()
	return out


## Quantas peças (grupos de pixels opacos ligados, inclusive na diagonal) o canvas tem.
func pieces() -> int:
	var seen := PackedByteArray()
	seen.resize(width * height)
	var count: int = 0
	for y: int in height:
		for x: int in width:
			if seen[y * width + x] == 1 or not is_opaque(x, y):
				continue
			count += 1
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * width + x] = 1
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				for offset: Vector2i in NEIGHBOURS_8:
					var q: Vector2i = p + offset
					if inside(q.x, q.y) and seen[q.y * width + q.x] == 0 and is_opaque(q.x, q.y):
						seen[q.y * width + q.x] = 1
						stack.append(q)
	return count
