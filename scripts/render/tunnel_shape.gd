class_name TunnelShape
extends RefCounted
## Forma do túnel em METROS (pistas/08): a seção (paredes, cantos chanfrados e teto), as faixas
## da parede, as luminárias do teto e a boca na encosta (morro de rocha com mata, muros de
## arrimo e a moldura de concreto). Nada aqui conhece a tela: o TunnelRenderer projeta tudo com
## a mesma conta da pista, então o vão da boca casa com as paredes de dentro.
## x = lateral a partir do centro da pista (direita +), y = altura acima do chão.
## Pura e determinística (a encosta usa um gerador com semente fixa).

## Paredes a esta quantidade de meias larguras do centro (asfalto 1, zebra, calçada).
const WALL_HW := 1.36
const HEIGHT_M := 7.4
const CHAMFER_M := 1.6
## Faixas da parede, do chão ao chanfro: rodapé escuro, azulejo, friso no tom da pista e o
## concreto de cima.
enum Band { KERB, TILE, STRIPE, CONCRETE }
const BANDS: Array[Array] = [[0.0, 0.4, Band.KERB], [0.4, 2.2, Band.TILE], [2.2, 2.5, Band.STRIPE]]
## Juntas horizontais das fiadas de azulejo (m).
const TILE_JOINTS_M: Array[float] = [1.0, 1.6]
## Tons do mais claro (0, perto) ao mais escuro: a luz cai com a distância da câmera.
const TONES := 5
const TONE_DEPTHS_M: Array[float] = [18.0, 36.0, 60.0, 95.0]
## Luminária no meio do teto num segmento sim, outro não: (x, início ao longo do segmento,
## largura, comprimento) em metros; a caixa escura passa da lâmpada por HOUSING_M.
const LAMP_EVERY := 2
const LAMP_RECT_M := Rect2(-0.55, 1.6, 1.1, 1.8)
const HOUSING_M := 0.25

## Peças da boca (cada uma pinta com a rampa dela no tema).
enum Role { ROCK, GREEN, CONCRETE }
## Encosta: meia largura e quanto o morro sobe acima do teto no meio.
const FACE_HALF_M := 64.0
const PEAK_OVER_M := 9.0
## Moldura de concreto em volta do vão, frontão em cima e muros de arrimo dos lados.
const FRAME_M := 0.9
const HEADER_M := Vector2(1.6, 1.8)
const WING_M := Vector2(9.0, 2.2)
const SEED := 252


## Distância (m) do centro da pista até cada parede.
static func wall_x(half_width_m: float) -> float:
	return WALL_HW * half_width_m


## Contorno do vão (de baixo à esquerda até baixo à direita, sem fechar no chão).
static func cross_section(half_width_m: float) -> PackedVector2Array:
	var w := wall_x(half_width_m)
	return PackedVector2Array([
		Vector2(-w, 0.0), Vector2(-w, HEIGHT_M - CHAMFER_M), Vector2(-w + CHAMFER_M, HEIGHT_M),
		Vector2(w - CHAMFER_M, HEIGHT_M), Vector2(w, HEIGHT_M - CHAMFER_M), Vector2(w, 0.0),
	])


## Faixas [y de baixo, y de cima, Band] do chão até o chanfro.
static func wall_bands() -> Array[Array]:
	var out: Array[Array] = BANDS.duplicate(true)
	out.append([BANDS[BANDS.size() - 1][1], HEIGHT_M - CHAMFER_M, Band.CONCRETE])
	return out


## Tom (0 = o mais claro) do túnel a `depth_m` metros da câmera: a luz cai com a distância.
static func depth_tone(depth_m: float) -> int:
	for i in TONE_DEPTHS_M.size():
		if depth_m < TONE_DEPTHS_M[i]:
			return i
	return TONES - 1


## O segmento `k` (contado da entrada) tem luminária.
static func has_lamp(k: int) -> bool:
	return posmod(k, LAMP_EVERY) == 0


## Lâmpada no teto (m): x lateral e posição ao longo do segmento.
static func lamp_rect_m() -> Rect2:
	return LAMP_RECT_M


## Ponto da faixa a `frac` (0 = borda de perto, 1 = de longe) da distância entre as bordas:
## (centro x, linha do chão, meia largura em px). A meia largura vem de 1/largura (perspectiva),
## e a posição na tela anda junto com ela (como RoadView._ground_point).
static func strip_point(s: RoadStrip, frac: float) -> Vector3:
	var hw := 1.0 / lerpf(1.0 / s.near.z, 1.0 / s.far.z, frac)
	var t := (hw - s.near.z) / (s.far.z - s.near.z) if s.far.z != s.near.z else frac
	return Vector3(lerpf(s.near.x, s.far.x, t), lerpf(s.near.y, s.far.y, t), hw)


## A boca na encosta: [polígono em metros, Role, tom 0–4], na ordem de desenho (de trás para a
## frente). Nenhuma peça entra no vão (cross_section).
static func portal_face(half_width_m: float) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var w := wall_x(half_width_m)
	var hole := _hole_cut(half_width_m)
	var out: Array[Array] = []
	var ridge := _ridge(rng)
	var mass := PackedVector2Array([Vector2(-FACE_HALF_M, 0.0)])
	mass.append_array(ridge)
	mass.append(Vector2(FACE_HALF_M, 0.0))
	_add(out, mass, hole, Role.ROCK, 2)
	_slabs(out, mass, hole, rng)
	_canopy(out, ridge, hole, w, rng)
	_wings(out, w, hole)
	_frame(out, half_width_m, w, hole)
	return out


## O vão estendido abaixo do chão: tirado de uma peça que encosta no chão, ela vira um arco
## (polígono simples), nunca um polígono com furo.
static func _hole_cut(half_width_m: float) -> PackedVector2Array:
	var s := cross_section(half_width_m)
	s[0].y = -2.0
	s[s.size() - 1].y = -2.0
	return s


## Silhueta do morro: sobe dos lados até o meio, com degraus de rocha (pontos a cada ~4 m).
static func _ridge(rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var peak := HEIGHT_M + PEAK_OVER_M
	var x := -FACE_HALF_M + 3.0
	while x < FACE_HALF_M - 2.0:
		var k := absf(x) / FACE_HALF_M
		var h := peak * (1.0 - pow(k, 1.6)) + rng.randf_range(-1.2, 1.2)
		out.append(Vector2(x, maxf(0.6, h)))
		x += rng.randf_range(3.0, 5.0)
	return out


## Lajes de granito: facetas na encosta, claras viradas para o alto à esquerda (a luz), escuras
## do outro lado; algumas manchas de sombra na base.
static func _slabs(out: Array[Array], mass: PackedVector2Array, hole: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var y := 0.6
	while y < HEIGHT_M + PEAK_OVER_M:
		var x := -FACE_HALF_M + rng.randf_range(0.0, 4.0)
		while x < FACE_HALF_M:
			var sw := rng.randf_range(3.0, 7.0)
			var sh := rng.randf_range(1.6, 3.4)
			if rng.randf() < 0.55:
				var lean := rng.randf_range(-1.2, 1.2)
				var slab := PackedVector2Array([Vector2(x, y), Vector2(x + sw, y + rng.randf_range(-0.4, 0.4)),
					Vector2(x + sw + lean, y + sh), Vector2(x + lean * 0.5 + 0.6, y + sh + rng.randf_range(-0.5, 0.3))])
				# a face de cima de cada laje pega luz; o lado direito fica na sombra
				var lit := lean < 0.0 or x < 0.0 and rng.randf() < 0.5
				var tone := 1 if lit else 3
				if y < 2.0 and rng.randf() < 0.5:
					tone = 4
				for part in Geometry2D.intersect_polygons(slab, mass):
					_add(out, part, hole, Role.ROCK, tone)
				# fio de luz na borda de cima da laje clara
				if lit and sw > 4.0:
					var lip := PackedVector2Array([Vector2(x + 0.4, y + sh - 0.35), Vector2(x + sw + lean - 0.4, y + sh - 0.35),
						Vector2(x + sw + lean - 0.6, y + sh), Vector2(x + 0.6 + lean * 0.5, y + sh)])
					for part in Geometry2D.intersect_polygons(lip, mass):
						_add(out, part, hole, Role.ROCK, 0)
			x += sw + rng.randf_range(0.5, 2.0)
		y += rng.randf_range(2.0, 3.2)


## Mata em bolotas: copas redondas na crista e descendo pelas encostas, cada uma com base
## escura, corpo, luz do alto à esquerda e um brilho pequeno.
static func _canopy(out: Array[Array], ridge: PackedVector2Array, hole: PackedVector2Array, w: float,
		rng: RandomNumberGenerator) -> void:
	var blobs: Array[Vector3] = []
	for p in ridge:
		blobs.append(Vector3(p.x + rng.randf_range(-1.0, 1.0), p.y - rng.randf_range(0.3, 1.2), rng.randf_range(2.2, 3.6)))
	# encostas dos lados (longe da boca), mais baixas
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(w + 9.0, FACE_HALF_M - 6.0)
		var top := _height_at(ridge, x)
		blobs.append(Vector3(x, rng.randf_range(1.0, maxf(1.2, top - 2.0)), rng.randf_range(1.6, 3.0)))
	for b in blobs:
		var c := Vector2(b.x, b.y)
		var r := b.z
		var layers: Array[Array] = [[Vector2.ZERO, 1.0, 3], [Vector2(-0.18, 0.16), 0.8, 2], [Vector2(-0.36, 0.34), 0.48, 1],
			[Vector2(-0.5, 0.5), 0.18, 0]]
		for layer: Array in layers:
			var center: Vector2 = c + (layer[0] as Vector2) * r
			var blob := _octagon(center, r * float(layer[1]))
			for part in Geometry2D.intersect_polygons(blob, _above_ground()):
				_add(out, part, hole, Role.GREEN, layer[2])


## Muros de arrimo de concreto dos dois lados da boca, descendo para fora, com capa clara em
## cima e rodapé escuro.
static func _wings(out: Array[Array], w: float, hole: PackedVector2Array) -> void:
	for side: float in [-1.0, 1.0]:
		var inner := side * (w + FRAME_M)
		var outer := side * (w + FRAME_M + WING_M.x)
		var top_in := HEIGHT_M + FRAME_M * 0.5
		var wall := PackedVector2Array([Vector2(inner, 0.0), Vector2(inner, top_in), Vector2(outer, WING_M.y), Vector2(outer, 0.0)])
		var lit := side < 0.0
		_add(out, wall, hole, Role.CONCRETE, 1 if lit else 2)
		# juntas dos blocos: fiadas a cada 0,9 m e juntas verticais desencontradas
		var joint := 2 if lit else 3
		var y := 0.9
		var row := 0
		while y < top_in - 0.4:
			var line := _rect(minf(inner, outer), y, maxf(inner, outer), y + 0.12)
			for part in Geometry2D.intersect_polygons(line, wall):
				_add(out, part, hole, Role.CONCRETE, joint)
			var bx := inner + side * (1.2 if row % 2 == 0 else 2.4)
			while absf(bx - inner) < WING_M.x - 0.6:
				var v := _rect(bx - 0.06, y - 0.9, bx + 0.06, y)
				for part in Geometry2D.intersect_polygons(v, wall):
					_add(out, part, hole, Role.CONCRETE, joint)
				bx += side * 2.4
			y += 0.9
			row += 1
		var cap := PackedVector2Array([Vector2(inner, top_in - 0.35), Vector2(inner, top_in), Vector2(outer, WING_M.y),
			Vector2(outer, WING_M.y - 0.35)])
		_add(out, cap, hole, Role.CONCRETE, 0)
		var foot := PackedVector2Array([Vector2(inner, 0.0), Vector2(inner, 0.45), Vector2(outer, 0.45), Vector2(outer, 0.0)])
		_add(out, foot, hole, Role.CONCRETE, 3)


## Moldura em volta do vão, frontão com cornija e placa, e o fio de sombra na borda de dentro.
static func _frame(out: Array[Array], half_width_m: float, w: float, hole: PackedVector2Array) -> void:
	var s := cross_section(half_width_m)
	for ring: Array in [[FRAME_M, 1], [0.28, 3]]:
		for grown in Geometry2D.offset_polygon(s, ring[0], Geometry2D.JOIN_MITER):
			for part in Geometry2D.intersect_polygons(grown, _above_ground()):
				_add(out, part, hole, Role.CONCRETE, ring[1])
	var hx := w + HEADER_M.x
	var y0 := HEIGHT_M + FRAME_M - 0.2
	var y1 := y0 + HEADER_M.y
	_add(out, _rect(-hx, y0, hx, y1), hole, Role.CONCRETE, 1)
	_add(out, _rect(-hx - 0.3, y1 - 0.35, hx + 0.3, y1), hole, Role.CONCRETE, 0)
	_add(out, _rect(-hx, y0, hx, y0 + 0.25), hole, Role.CONCRETE, 3)
	_add(out, _rect(-2.4, y0 + 0.5, 2.4, y1 - 0.55), hole, Role.CONCRETE, 4)


static func _height_at(ridge: PackedVector2Array, x: float) -> float:
	for i in range(1, ridge.size()):
		if ridge[i].x >= x:
			var t := (x - ridge[i - 1].x) / (ridge[i].x - ridge[i - 1].x)
			return lerpf(ridge[i - 1].y, ridge[i].y, clampf(t, 0.0, 1.0))
	return ridge[ridge.size() - 1].y if not ridge.is_empty() else 0.0


static func _octagon(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _above_ground() -> PackedVector2Array:
	return _rect(-FACE_HALF_M * 2.0, 0.0, FACE_HALF_M * 2.0, 200.0)


## Acrescenta `poly` sem o vão (pode virar mais de uma peça). O vão desce abaixo do chão
## (_hole_cut) e toda peça fica acima dele, então o recorte nunca deixa furo.
static func _add(out: Array[Array], poly: PackedVector2Array, hole: PackedVector2Array, role: Role, tone: int) -> void:
	for part in Geometry2D.clip_polygons(poly, hole):
		if part.size() >= 3:
			out.append([part, role, tone])
