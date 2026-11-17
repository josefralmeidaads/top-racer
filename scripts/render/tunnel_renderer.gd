class_name TunnelRenderer
extends Node2D
## Desenha os túneis da pista (pistas/08): paredes com rodapé, azulejo, friso e concreto, cantos
## chanfrados, teto com luminárias e a boca na encosta (TunnelShape), de longe para perto, entre
## a pista e os objetos de beira. Tudo em cores da paleta (passa pela troca de paleta do clima).
## As paredes e o teto cobrem o fundo: dentro do túnel o céu só aparece pela saída. Os vãos
## (`windows`) servem para a RoadView recortar o que fica depois de uma boca.

## Peça da encosta menor que isto (px²) não é desenhada: nada de pixel solto ao longe.
const FACE_MIN_AREA_PX := 3.0
## Lâmpada mais estreita que isto na tela é desenhada como traço de tamanho fixo.
const LAMP_POLY_PX := 4.0
## Luz no chão de cada luminária: meia largura em meias larguras de pista; halo pela largura da
## lente na tela.
const POOL_HW := 1.15
## ... e metade do comprimento dela ao longo da pista (m): metade do espaço entre luminárias, então
## as áreas encostam uma na outra e o chão perto do carro nunca apaga de vez (sem o pisca-pisca
## estroboscópico de 2026-11-17: medido de 12,5 para 2,7 de salto médio de brilho por quadro).
const POOL_HALF_DEPTH_M := 5.0
## Juntas das placas da parede quando um segmento ocupa ao menos tantos px na tela.
const SEAM_MIN_PX := 8.0
const LAMP_GLOW_PER_PX := 0.5
## Halo da lente: forte como o dos postes (RoadView.LAMP_GLOW_MAX_PX).
const LAMP_GLOW_MIN_PX := 2.5
## Lente em faixas (tunnel_lens): 4 faixas × 3 colunas; com menos altura na tela, as faixas que
## ficam (miolo e base primeiro; o difusor de cima só com 4 px).
const LENS_ROWS := 4
const LENS_COLS := 3
const LENS_ROW_PICK := [[1], [1, 3], [1, 2, 3], [0, 1, 2, 3]]
## Altura da lente na face da frente (m) e a moldura INK em volta dela (~1 px perto, como o desenho).
const LENS_FACE_M := 0.5
const LENS_RIM_M := 0.12
## Juntas do azulejo quando a faixa tem ao menos tantos px de altura.
const TILE_JOINT_MIN_PX := 5.0

var _track: TrackData
var _settings: RoadViewSettings
var _theme: RoadTheme
var _size := Vector2i(256, 112)
## Lista de desenho deste quadro (de longe para perto): polígonos de tela e cor.
var _polys: Array[PackedVector2Array] = []
var _colors := PackedColorArray()
## A peça cobre o que está atrás (parede, teto, encosta); o brilho da saída não conta.
var _solid: Array[bool] = []
## Linhas das juntas das placas: (x0, y0, x1, y1) e cor.
var _seams := PackedVector4Array()
var _seam_colors := PackedColorArray()
## [distância (m), Rect2i] dos vãos à vista, do mais perto ao mais longe.
var _windows: Array[Array] = []
var _face_drawn := false
## Luminárias deste quadro: [distância, luminária (x, y, halo, 0), círculo no chão (x, y, rx, ry),
## caixa na tela (x0, y0, x1, y1; zero = desenhada como traço)].
var _lamps: Array[Array] = []
## Peças da lente em faixas deste quadro: [retângulo na tela, cor] (testes e prévias).
var _lens_parts: Array[Array] = []
var _face: Array[Array] = []
var _projection: RoadProjection
var _camera: RoadCamera
## Primeiro segmento de cada túnel (a boca).
var _entries := PackedInt32Array()
## Câmera (m na volta) do quadro atual.
var _cam_z: float = 0.0


## `projection` e `camera` (os da RoadView) projetam a boca escondida atrás de uma crista.
func setup(track: TrackData, settings: RoadViewSettings, theme: RoadTheme, size: Vector2i,
		projection: RoadProjection = null, camera: RoadCamera = null) -> void:
	_track = track
	_settings = settings
	_theme = theme
	_size = size
	_projection = projection
	_camera = camera
	_face = TunnelShape.portal_face(settings.road_half_width_m) if _has_art() else []
	_entries.clear()
	var n := track.segments.size()
	for i in n:
		if track.segments[i].tunnel and not track.segments[posmod(i - 1, n)].tunnel:
			_entries.append(i)


## Monta o quadro com as faixas visíveis (de perto para longe) e a câmera em `cam_z` (metros
## na volta).
func show_strips(strips: Array[RoadStrip], count: int, cam_z: float) -> void:
	_polys.clear()
	_colors.clear()
	_solid.clear()
	_seams.clear()
	_seam_colors.clear()
	_windows.clear()
	_lamps.clear()
	_lens_parts.clear()
	_face_drawn = false
	_cam_z = cam_z
	if _track == null or not _has_art():
		queue_redraw()
		return
	var n := _track.segments.size()
	var seg := TrackData.SEGMENT_LENGTH_M
	_hidden_portals(strips, count, cam_z)
	for k in range(count - 1, -1, -1):
		var s := strips[k]
		var i := s.index
		if not _track.segments[i].tunnel:
			continue
		var depth := s.near_z_m - cam_z
		_interior(s, depth)
		var start := _tunnel_start(i)
		if TunnelShape.has_lamp(posmod(i - start, n)):
			_lamp(s, depth)
		if not _track.segments[(i + 1) % n].tunnel:
			_windows.append([s.far_z_m - cam_z, _hole_rect(s.far)])
		var portal_z := float(i) * seg
		var at_portal := absf(fposmod(s.near_z_m, _track.length_m()) - portal_z) < 0.01
		if not _track.segments[posmod(i - 1, n)].tunnel and at_portal:
			_portal_at(s.near, s.clip_y)
			_windows.append([depth, _hole_rect(s.near)])
	_windows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	queue_redraw()


## Há um vão (boca ou saída) entre a câmera e um sprite a `depth_m`: ele precisa de recorte.
func clips(depth_m: float) -> bool:
	return not _windows.is_empty() and _windows[0][0] < depth_m


## O vão que recorta um sprite a `depth_m`: o encontro de todos os vãos mais perto que ele (de
## fora, a boca e a saída). Vazio = o sprite fica todo escondido.
func window_for(depth_m: float) -> Rect2i:
	var out := Rect2i(Vector2i.ZERO, _size)
	for w: Array in _windows:
		if w[0] < depth_m:
			out = out.intersection(w[1])
	return out


## [distância (m), Rect2i] dos vãos à vista, do mais perto ao mais longe (cópia).
func windows() -> Array[Array]:
	return _windows.duplicate()


## O vão mais perto da câmera (dentro do túnel, a saída); vazio se não há vão à vista.
func nearest_window() -> Rect2i:
	return _windows[0][1] if not _windows.is_empty() else Rect2i()


## Quantos px do canto de cima o vão `r` perde para o chanfro (a forma da seção).
static func window_chamfer(r: Rect2i) -> float:
	return r.size.y * TunnelShape.CHAMFER_M / TunnelShape.HEIGHT_M


## A encosta com a boca foi desenhada neste quadro (testes e prévias).
func face_drawn() -> bool:
	return _face_drawn


## O ponto da tela está coberto por parede, teto ou encosta.
func covers(point: Vector2) -> bool:
	for i in _polys.size():
		if _solid[i] and Geometry2D.is_point_in_polygon(point, _polys[i]):
			return true
	return false


## Luminárias deste quadro, da mais perto à mais longe: [luminária, círculo no chão, caixa na tela
## (x0, y0, x1, y1; zero = traço ao longe)]. O halo do shader contorna a caixa.
func lamp_lights() -> Array[Array]:
	var out: Array[Array] = []
	var sorted := _lamps.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for l: Array in sorted:
		out.append([l[1], l[2], l[3]])
	return out


## Peças da lente em faixas deste quadro: [Rect2 na tela, cor] (testes e prévias).
func lens_parts() -> Array[Array]:
	return _lens_parts


## Luminárias deste quadro (testes e prévias).
func lamps_drawn() -> int:
	return _lamps.size()


func _draw() -> void:
	for i in _polys.size():
		draw_colored_polygon(_polys[i], _colors[i])
	for i in _seams.size():
		var l := _seams[i]
		draw_line(Vector2(l.x, l.y), Vector2(l.z, l.w), _seam_colors[i], 1.0)


func _has_art() -> bool:
	return _theme != null and _theme.has_tunnel()


## Rampa `ramp` no tom `t` escurecido `darker` degraus (sem passar do mais escuro).
static func _tone(ramp: PackedColorArray, t: int, darker: int = 0) -> Color:
	return ramp[mini(t + darker, TunnelShape.TONES - 1)]


## Primeiro segmento do túnel que contém `i`.
func _tunnel_start(i: int) -> int:
	var n := _track.segments.size()
	var j := i
	for _k in n:
		if not _track.segments[posmod(j - 1, n)].tunnel:
			return j
		j = posmod(j - 1, n)
	return i


func _ppm(edge: Vector3) -> float:
	return edge.z / _settings.road_half_width_m


## Ponto (x, y) em metros na seção do túnel na borda `edge` (x, linha do chão, meia largura).
func _at(edge: Vector3, x_m: float, y_m: float) -> Vector2:
	var ppm := _ppm(edge)
	return Vector2(edge.x + x_m * ppm, edge.y - y_m * ppm)


## Paredes (faixas), chanfros e teto de uma faixa da pista, no tom da distância.
func _interior(s: RoadStrip, depth: float) -> void:
	var t := TunnelShape.depth_tone(depth)
	var w := TunnelShape.wall_x(_settings.road_half_width_m)
	var h := TunnelShape.HEIGHT_M
	var c := TunnelShape.CHAMFER_M
	for side: float in [-1.0, 1.0]:
		var x := side * w
		for band: Array in TunnelShape.wall_bands():
			_quad(s, x, band[0], x, band[1], _band_ramp(band[2])[t], s.clip_y)
		# chanfro um tom mais escuro (de lado para a luz das luminárias)
		var ix := side * (w - c)
		_quad(s, x, h - c, ix, h, _tone(_theme.tunnel_concrete, t, 1), s.clip_y)
		# juntas horizontais do azulejo (fiadas), quando a faixa tem altura na tela
		var tile: Array = TunnelShape.BANDS[1]
		if (tile[1] - tile[0]) * _ppm(s.near) >= TILE_JOINT_MIN_PX:
			for yj: float in TunnelShape.TILE_JOINTS_M:
				var a0 := _at(s.near, x, yj)
				var b0 := _at(s.far, x, yj)
				_seams.append(Vector4(roundf(a0.x), roundf(a0.y), roundf(b0.x), roundf(b0.y)))
				_seam_colors.append(_tone(_theme.tunnel_tile, t, 1))
		# junta das placas na borda de perto, quando o segmento ocupa espaço na tela
		if _ppm(s.near) * TrackData.SEGMENT_LENGTH_M >= SEAM_MIN_PX:
			var a := _at(s.near, x, TunnelShape.BANDS[0][1])
			var b := _at(s.near, x, h - c)
			_seams.append(Vector4(roundf(a.x), roundf(a.y), roundf(b.x), roundf(b.y)))
			_seam_colors.append(_tone(_theme.tunnel_concrete, t, 2))
	_quad(s, -(w - c), h, w - c, h, _theme.tunnel_ceiling[t], s.clip_y)


## Quadrilátero entre a borda de perto e a de longe da faixa: de (x0, y0) a (x1, y1) em metros
## na seção (uma parede vertical tem x0 = x1; o teto, y0 = y1).
func _quad(s: RoadStrip, x0: float, y0: float, x1: float, y1: float, color: Color, clip_y: float) -> void:
	var poly := PackedVector2Array([_at(s.near, x0, y0), _at(s.near, x1, y1), _at(s.far, x1, y1), _at(s.far, x0, y0)])
	_add(poly, color, clip_y)


## Luminária no meio do teto: caixa escura e a lâmpada; a luz vai para a RoadView. Ao longe
## (lâmpada com menos de LAMP_POLY_PX de largura na tela) vira um traço de tamanho fixo
## (3×1, 2×1, 1×1): polígono minúsculo arredondado viraria "+", "L" ou "F".
func _lamp(s: RoadStrip, depth: float) -> void:
	var r := TunnelShape.lamp_rect_m()
	var seg := TrackData.SEGMENT_LENGTH_M
	var hm := TunnelShape.HOUSING_M
	var h := TunnelShape.HEIGHT_M
	var mid := TunnelShape.strip_point(s, r.get_center().y / seg)
	# a lente acima da tela (luminária quase em cima do carro) continua acendendo o chão: o feixe
	# desce da borda de cima
	var head := _at(mid, 0.0, h)
	var ppm := _ppm(mid)
	var lamp_px := r.size.x * ppm
	var box := Vector4.ZERO
	if lamp_px >= LAMP_POLY_PX and _theme.tunnel_lens.size() == LENS_ROWS * LENS_COLS:
		# luminária de contrafluxo: face virada para o carro, pendurada no teto, com a lente
		# desenhada de frente (como o desenho da skill); deitada no teto ela teria 1–2 px
		box = _lens_face(TunnelShape.strip_point(s, (r.position.y - hm) / seg), r, h, s.clip_y)
	elif lamp_px >= LAMP_POLY_PX:
		var near := TunnelShape.strip_point(s, (r.position.y - hm) / seg)
		var far := TunnelShape.strip_point(s, (r.end.y + hm) / seg)
		var n0 := TunnelShape.strip_point(s, r.position.y / seg)
		var f0 := TunnelShape.strip_point(s, r.end.y / seg)
		_add(PackedVector2Array([_at(near, r.position.x - hm, h), _at(near, r.end.x + hm, h),
			_at(far, r.end.x + hm, h), _at(far, r.position.x - hm, h)]), _theme.tunnel_lamp_housing, s.clip_y, 0.5, false)
		_add(PackedVector2Array([_at(n0, r.position.x, h), _at(n0, r.end.x, h), _at(f0, r.end.x, h), _at(f0, r.position.x, h)]),
			_theme.tunnel_lamp, s.clip_y, 0.5, false)
	elif head.y < s.clip_y:
		var w := clampi(roundi(lamp_px), 1, 3)
		var x0 := roundi(head.x - w / 2.0)
		var y0 := roundi(head.y)
		_add(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w, y0), Vector2(x0 + w, y0 + 1), Vector2(x0, y0 + 1)]),
			_theme.tunnel_lamp, s.clip_y, 0.5, false)
	# luz no chão bem embaixo, do tamanho da pista, ±POOL_HALF_DEPTH_M ao longo dela: as linhas do
	# chão nessas distâncias, como a luz dos postes (RoadView._place_object). Perto do carro o
	# círculo desce e sai pela borda de baixo aos poucos; nunca vira um círculo gigante que cobre a
	# tela e some de uma vez (o pisca-pisca de 2026-11-17)
	var ahead := fposmod(float(s.index) * seg + r.get_center().y - _cam_z, _track.length_m())
	if ahead + POOL_HALF_DEPTH_M <= _settings.near_m or _projection == null:
		return
	var far_row := _projection.ground_y_ahead(_track, _camera, ahead + POOL_HALF_DEPTH_M)
	if far_row > _size.y:
		return
	var near_row := _projection.ground_y_ahead(_track, _camera, maxf(ahead - POOL_HALF_DEPTH_M, _settings.near_m))
	var rx := _projection.focal_px() / maxf(ahead, POOL_HALF_DEPTH_M) * _settings.road_half_width_m * POOL_HW
	var pool := Vector4(mid.x, (far_row + near_row) / 2.0, rx, maxf(1.0, (near_row - far_row) / 2.0))
	if ahead <= _settings.near_m:
		# luminária já atrás da câmera: só o resto da luz no chão, sem feixe
		_lamps.append([depth, Vector4(head.x, pool.y, 0.0, -1.0), pool, Vector4.ZERO])
		return
	if lamp_px >= LAMP_POLY_PX and head.y >= 0.0:
		# lente na tela: feixe inteiro dela até o chão e halo forte. Quando a lente sai pela borda
		# de cima o feixe ainda é pequeno (a luminária está a ~35 m): sai sem salto de brilho; com a
		# lente fora da tela, o feixe cresceria até cobrir a tela e sumiria de uma vez ao passar
		var glow := clampf(LAMP_GLOW_PER_PX * lamp_px, LAMP_GLOW_MIN_PX, RoadView.LAMP_GLOW_MAX_PX)
		_lamps.append([depth, Vector4(head.x, head.y + 1.0, glow, lamp_px / 2.0), pool, box])
	else:
		# ao longe a lente é um traço: só a luz no chão (w = -1: luminária, desenhada antes do farol)
		_lamps.append([depth, Vector4(head.x, pool.y, 0.0, -1.0), pool, Vector4.ZERO])


## Face da luminária desenhada pela skill pixel-art-studio (tunnel_lens): vertical e de frente para
## a câmera, ela é um retângulo reto na tela; desenhada em pixels inteiros, centrada e simétrica
## (lente com moldura INK de ≥ 1 px). Faixas de cima para baixo e colunas da esquerda à direita,
## quantas couberem com 1 px cada (4 × 3 perto; menos ao longe, mantendo o miolo e a base; com 2
## colunas, as das pontas). Devolve a caixa na tela (x0, y0, x1, y1): o halo a contorna.
func _lens_face(face: Vector3, r: Rect2, h: float, clip_y: float) -> Vector4:
	var ppm := _ppm(face)
	var cx := roundi(face.x + r.get_center().x * ppm)
	var half := maxi(1, roundi(r.size.x * ppm / 2.0))
	var rim := maxi(1, roundi(LENS_RIM_M * ppm))
	var tall := maxi(1, roundi(LENS_FACE_M * ppm))
	var top := roundi(_at(face, 0.0, h).y)
	var box := Vector4(cx - half - rim, top, cx + half + rim, top + tall + 2 * rim)
	_rect(Rect2(box.x, box.y, box.z - box.x, box.w - box.y), _theme.tunnel_lamp_housing, clip_y)
	var rows: Array = LENS_ROW_PICK[mini(tall, LENS_ROWS) - 1]
	var wide := 2 * half
	var cols: Array = range(LENS_COLS) if wide >= 5 else ([0, LENS_COLS - 1] if wide >= 2 else [1])
	var widths := _col_widths(wide, cols.size())
	var y := top + rim
	for a in rows.size():
		var row_h := floori(tall * (a + 1) / float(rows.size())) - floori(tall * a / float(rows.size()))
		var col_x := cx - half
		for b in cols.size():
			var color := _theme.tunnel_lens[int(rows[a]) * LENS_COLS + int(cols[b])]
			var part := Rect2(col_x, y, widths[b], row_h)
			if part.has_area():
				_rect(part, color, clip_y)
				_lens_parts.append([part, color])
			col_x += widths[b]
		y += row_h
	return box


## Larguras das colunas da lente, simétricas: as das pontas iguais, a sobra no meio.
static func _col_widths(wide: int, count: int) -> PackedInt32Array:
	if count == 3:
		var side := roundi(wide / 3.0)
		return PackedInt32Array([side, wide - 2 * side, side])
	if count == 2:
		var left := floori(wide / 2.0)
		return PackedInt32Array([left, wide - left])
	return PackedInt32Array([wide])


## Retângulo em pixels inteiros (lente e caixa da luminária), cortado em clip_y.
func _rect(r: Rect2, color: Color, clip_y: float) -> void:
	_add(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		color, clip_y, 0.5, false)


## A encosta com a boca na borda `edge` (x, linha do chão, meia largura), cortada acima de
## `clip_y`. Peças menores que FACE_MIN_AREA_PX na tela ficam de fora (ao longe virariam pixel
## solto).
func _portal_at(edge: Vector3, clip_y: float) -> void:
	for part: Array in _face:
		var poly := PackedVector2Array()
		for p: Vector2 in part[0]:
			poly.append(_at(edge, p.x, p.y))
		_add(poly, _face_ramp(part[1])[part[2]], clip_y, FACE_MIN_AREA_PX)
	_face_drawn = true


## Bocas à frente cuja faixa sumiu atrás de uma crista (a subida do Rio termina num platô): a
## encosta passa da crista e tem de aparecer. O vão é o fundo escuro do túnel (as paredes de
## dentro também estão escondidas). Desenhadas primeiro: são o que está mais longe.
func _hidden_portals(strips: Array[RoadStrip], count: int, cam_z: float) -> void:
	if _projection == null or _camera == null or _entries.is_empty():
		return
	var seg := TrackData.SEGMENT_LENGTH_M
	var visible := {}
	for k in count:
		visible[strips[k].index] = true
	var reach := _settings.draw_segments * seg
	for e in _entries:
		var ahead := fposmod(e * seg - cam_z, _track.length_m())
		if visible.has(e) or ahead <= _settings.near_m or ahead > reach:
			continue
		# a crista na frente: a borda de longe da última faixa visível antes da boca
		var crest := float(_size.y)
		for k in count:
			if strips[k].far_z_m - cam_z <= ahead:
				crest = minf(crest, strips[k].far.y)
		var edge := _projection.point_ahead(_track, _camera, ahead)
		if edge.z <= 0.0:
			continue
		var hole := PackedVector2Array()
		for p in TunnelShape.cross_section(_settings.road_half_width_m):
			hole.append(_at(edge, p.x, p.y))
		_add(hole, _theme.tunnel_ceiling[TunnelShape.TONES - 1], crest)
		_portal_at(edge, crest)
		# só a parte do vão acima da crista (vazio = todo escondido: o que está atrás some)
		_windows.append([ahead, _hole_rect(edge).intersection(Rect2i(-100000, -100000, 200000, 100000 + floori(crest)))])


func _band_ramp(band: int) -> PackedColorArray:
	match band:
		TunnelShape.Band.KERB:
			return _theme.tunnel_kerb
		TunnelShape.Band.TILE:
			return _theme.tunnel_tile
		TunnelShape.Band.STRIPE:
			return _theme.tunnel_stripe
	return _theme.tunnel_concrete


func _face_ramp(role: int) -> PackedColorArray:
	match role:
		TunnelShape.Role.ROCK:
			return _theme.portal_rock
		TunnelShape.Role.GREEN:
			return _theme.portal_green
	return _theme.portal_concrete


## Retângulo do vão numa borda, por dentro (o que passa por ele não pisa na moldura).
func _hole_rect(edge: Vector3) -> Rect2i:
	var w := TunnelShape.wall_x(_settings.road_half_width_m)
	var tl := _at(edge, -w, TunnelShape.HEIGHT_M)
	var br := _at(edge, w, 0.0)
	var pos := Vector2i(ceili(tl.x), ceili(tl.y))
	var end := Vector2i(floori(br.x), floori(br.y))
	return Rect2i(pos, end - pos) if end.x > pos.x and end.y > pos.y else Rect2i()


## Acrescenta um polígono com os vértices em pixels inteiros (bordas que não tremem), cortado
## acima de `clip_y` (o que está abaixo é coberto pela pista da frente).
func _add(poly: PackedVector2Array, color: Color, clip_y: float, min_area: float = 0.5, solid: bool = true) -> void:
	var lowest := -INF
	for i in poly.size():
		poly[i] = poly[i].round()
		lowest = maxf(lowest, poly[i].y)
	var parts: Array[PackedVector2Array] = [poly]
	if lowest > clip_y:
		var keep := PackedVector2Array([Vector2(-1e5, -1e5), Vector2(1e5, -1e5), Vector2(1e5, clip_y), Vector2(-1e5, clip_y)])
		parts = Geometry2D.intersect_polygons(poly, keep)
	for p in parts:
		if p.size() < 3 or absf(_signed_area(p)) < min_area:
			continue
		# o arredondamento pode cruzar as bordas (o desenho não triangula): quadriláteros de parede
		# e teto são convexos, viram o envoltório; o resto sai
		if Geometry2D.triangulate_polygon(p).is_empty():
			if p.size() > 4:
				continue
			p = Geometry2D.convex_hull(p)
			p.remove_at(p.size() - 1)
			if p.size() < 3 or Geometry2D.triangulate_polygon(p).is_empty():
				continue
		_polys.append(p)
		_colors.append(color)
		_solid.append(solid)


static func _signed_area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var q := p[(i + 1) % p.size()]
		a += p[i].x * q.y - q.x * p[i].y
	return a / 2.0
