class_name RoadRenderer
extends Node2D
## Desenha a pista LINHA A LINHA da tela, como os jogos de corrida de 16 bits: para cada
## linha, sabe a distância daquele pedaço de chão no mundo, então as listras de dois tons
## (chão, asfalto e zebra) alternam a cada `stripe_length_m` metros em perspectiva
## correta, independente do tamanho do segmento. Cada linha tem chão, zebra, asfalto,
## faixas centrais e, no pit, a faixa do pit lane. Cores lisas da paleta.
## Retângulos de 1 px de altura repetidos: o caso em que `_draw()` é a primitiva nativa.

var _strips: Array[RoadStrip] = []
var _count: int = 0
var _track: TrackData
var _settings: RoadViewSettings
var _theme: RoadTheme
var _size: Vector2i
var _horizon_y: float = 0.0
## Por linha da tela: índice do segmento (-1 = sem pista), centro, meia largura em px e
## tons. Refeito a cada quadro sem alocar.
var _row_strip := PackedInt32Array()
var _row_cx := PackedFloat32Array()
var _row_hw := PackedFloat32Array()
var _row_light: Array[bool] = []
var _row_pit: Array[bool] = []
## Orla (pistas/06): a linha tem calçadão e areia à esquerda; metros ao longo da pista
## nesta linha e quanto ela avança até a de cima.
var _row_sea: Array[bool] = []
var _row_z := PackedFloat32Array()
var _row_dz := PackedFloat32Array()


func setup(track: TrackData, settings: RoadViewSettings, theme: RoadTheme, size: Vector2i, horizon_y: float) -> void:
	_track = track
	_settings = settings
	_theme = theme
	_size = size
	_horizon_y = horizon_y


## Recebe os segmentos visíveis deste quadro (de perto para longe) e redesenha.
func show_strips(strips: Array[RoadStrip], count: int) -> void:
	_strips = strips
	_count = count
	_build_rows()
	queue_redraw()


## Bordas de fora da pista na linha `y` (zebra e, no pit, a faixa do pit incluídas), para
## a sombra dos objetos não pisar no asfalto; (INF, -INF) se a linha não tem pista.
func edge_span(y: int) -> Vector2:
	if y < 0 or y >= _row_strip.size() or _row_strip[y] < 0:
		return Vector2(INF, -INF)
	var rumble := 1.0 + _settings.rumble_width
	var right := rumble + _settings.pit_lane_width + _settings.rumble_width if _row_pit[y] else rumble
	return Vector2(_row_cx[y] - rumble * _row_hw[y], _row_cx[y] + right * _row_hw[y])


## Centro da pista na linha `y` (NAN se a linha não tem pista).
func center_at(y: int) -> float:
	if y < 0 or y >= _row_strip.size() or _row_strip[y] < 0:
		return NAN
	return _row_cx[y]


## Meia largura da pista (px) na linha `y` (NAN se a linha não tem pista).
func half_width_at(y: int) -> float:
	if y < 0 or y >= _row_strip.size() or _row_strip[y] < 0:
		return NAN
	return _row_hw[y]


func horizon_y() -> float:
	return _horizon_y


func strip_count() -> int:
	return _count


## Linha `y` da tela dentro da faixa `s`: (centro x, meia largura em px, fração 0–1 da
## distância entre a borda de perto e a de longe). A meia largura é linear na tela;
## a distância vem de 1/largura (perspectiva).
static func row_at(s: RoadStrip, y: float) -> Vector3:
	var span := s.near.y - s.far.y
	var t := clampf((s.near.y - y) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var half_w := lerpf(s.near.z, s.far.z, t)
	var inv_near := 1.0 / s.near.z
	var inv_far := 1.0 / s.far.z
	var frac := (1.0 / half_w - inv_near) / (inv_far - inv_near) if inv_far != inv_near else 0.0
	return Vector3(lerpf(s.near.x, s.far.x, t), half_w, frac)


func _draw() -> void:
	if _track == null:
		return
	draw_rect(Rect2(0.0, _horizon_y, _size.x, _size.y - _horizon_y), _theme.ground_dark)
	if _row_strip.size() != _size.y:
		_build_rows()
	# Passadas separadas (chão, zebra/pit, asfalto, faixas) para o desenho sair em
	# poucos lotes; como as linhas não se sobrepõem, a ordem não muda a imagem.
	var rumble := 1.0 + _settings.rumble_width
	var pit_out := rumble + _settings.pit_lane_width
	for y in _size.y:
		if _row_strip[y] >= 0:
			_flat(0.0, _size.x, y, _theme.ground_light if _row_light[y] else _theme.ground_dark)
			if _row_sea[y]:
				_seafront_row(y)
	for y in _size.y:
		if _row_strip[y] < 0:
			continue
		var cx := _row_cx[y]
		var hw := _row_hw[y]
		var rumble_color := _theme.rumble_light if _row_light[y] else _theme.rumble_dark
		if _row_pit[y]:
			_flat(cx + rumble * hw, cx + pit_out * hw, y, _road_color(y))
			_flat(cx + pit_out * hw, cx + (pit_out + _settings.rumble_width) * hw, y, rumble_color)
		_flat(cx - rumble * hw, cx + rumble * hw, y, rumble_color)
	for y in _size.y:
		if _row_strip[y] >= 0:
			_flat(_row_cx[y] - _row_hw[y], _row_cx[y] + _row_hw[y], y, _road_color(y))
	var lanes := _settings.lane_count
	var line := _settings.lane_line_width
	for y in _size.y:
		if _row_strip[y] < 0 or not _row_light[y]:
			continue
		for lane in range(1, lanes):
			var at := -1.0 + 2.0 * lane / lanes
			_flat(_row_cx[y] + (at - line) * _row_hw[y], _row_cx[y] + (at + line) * _row_hw[y], y, _theme.lane_line)


## Uma entrada por linha da tela: qual segmento aparece nela e onde. Cada segmento só
## ocupa as linhas acima do clip_y (o que está abaixo é coberto pela pista da frente),
## então nenhuma linha tem dois segmentos.
func _build_rows() -> void:
	var h := _size.y
	if _row_strip.size() != h:
		_row_strip.resize(h)
		_row_cx.resize(h)
		_row_hw.resize(h)
		_row_light.resize(h)
		_row_pit.resize(h)
		_row_sea.resize(h)
		_row_z.resize(h)
		_row_dz.resize(h)
	_row_strip.fill(-1)
	for k in _count:
		var s := _strips[k]
		var y0 := maxi(ceili(s.far.y), 0)
		var y1 := mini(mini(floori(s.near.y), ceili(s.clip_y) - 1), h - 1)
		var pit := _track.segments[s.index].surface == SegmentData.Surface.PIT
		for y in range(y0, y1 + 1):
			if _row_strip[y] >= 0:
				continue
			var row := row_at(s, y)
			_row_strip[y] = s.index
			_row_cx[y] = row.x
			_row_hw[y] = row.y
			var z_m := lerpf(s.near_z_m, s.far_z_m, row.z)
			_row_light[y] = posmod(floori(z_m / _settings.stripe_length_m), 2) == 0
			_row_pit[y] = pit
			_row_sea[y] = _track.segments[s.index].seafront
			_row_z[y] = z_m
	# quanto cada linha avança ao longo da pista até a de cima (para o calçadão ao longe)
	for y in h:
		if _row_strip[y] < 0:
			continue
		var up := y - 1 if y > 0 and _row_strip[y - 1] >= 0 else y + 1
		_row_dz[y] = absf(_row_z[up] - _row_z[y]) if up < h and _row_strip[up] >= 0 else 0.0


## Orla na linha `y`: areia (listras como o chão) da borda esquerda até o calçadão, meio-fio
## claro e o calçadão de ondas até a zebra, em trechos do mesmo tom (Promenade).
func _seafront_row(y: int) -> void:
	var hw := _row_hw[y]
	var px_per_m := hw / _settings.road_half_width_m
	var inner := _row_cx[y] - (1.0 + _settings.rumble_width) * hw
	var outer := inner - Promenade.WIDTH_M * px_per_m
	_flat(0.0, outer, y, _theme.beach_light if _row_light[y] else _theme.beach_dark)
	var a := clampi(roundi(outer), 0, _size.x)
	var b := clampi(roundi(inner), 0, _size.x)
	if b <= a:
		return
	var run_start := a
	var run_tone := -1
	for x in range(a, b + 1):
		var t := -2
		if x < b:
			t = Promenade.tone((inner - (x + 0.5)) / px_per_m, _row_z[y], px_per_m, _row_dz[y])
		if t != run_tone:
			if run_tone != -1:
				draw_rect(Rect2(run_start, y, x - run_start, 1), _promenade_color(run_tone))
			run_start = x
			run_tone = t
	# meio-fio entre a areia e o calçadão, quando cabe
	if px_per_m >= 6.0 and a > 0:
		draw_rect(Rect2(a - 1, y, 1, 1), _theme.promenade_kerb)


func _promenade_color(t: int) -> Color:
	match t:
		Promenade.Tone.DARK:
			return _theme.promenade_dark
		Promenade.Tone.LIGHT:
			return _theme.promenade_light
	return _theme.promenade_mid


func _road_color(y: int) -> Color:
	return _theme.road_light if _row_light[y] else _theme.road_dark


## Trecho liso da linha `y` entre x0 e x1 (arredondados para pixel inteiro).
func _flat(x0: float, x1: float, y: int, color: Color) -> void:
	var a := clampi(roundi(x0), 0, _size.x)
	var b := clampi(roundi(x1), 0, _size.x)
	if b > a:
		draw_rect(Rect2(a, y, b - a, 1), color)
