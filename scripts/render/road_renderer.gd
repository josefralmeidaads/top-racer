class_name RoadRenderer
extends Node2D
## Desenha a pista LINHA A LINHA da tela, como os jogos de corrida de 16 bits: para cada
## linha, sabe a distância daquele pedaço de chão, então a areia e o asfalto ganham grão
## em perspectiva correta (sem distorção) e as listras alternam por segmento. Cada linha
## tem chão, zebra, asfalto, faixas centrais e, no pit, a faixa do pit lane.
## Retângulos de 1 px de altura repetidos: o caso em que `_draw()` é a primitiva nativa.

var _strips: Array[RoadStrip] = []
var _count: int = 0
var _track: TrackData
var _settings: RoadViewSettings
var _theme: RoadTheme
var _size: Vector2i
var _horizon_y: float = 0.0
## Por linha da tela: índice do segmento (-1 = sem pista), centro, meia largura em px,
## posição na pista e tons. Refeito a cada quadro sem alocar.
var _row_strip := PackedInt32Array()
var _row_cx := PackedFloat32Array()
var _row_hw := PackedFloat32Array()
var _row_z := PackedFloat32Array()
var _row_light: Array[bool] = []
var _row_pit: Array[bool] = []


func setup(track: TrackData, settings: RoadViewSettings, theme: RoadTheme, size: Vector2i, horizon_y: float) -> void:
	_track = track
	_settings = settings
	_theme = theme
	_size = size
	_horizon_y = horizon_y
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Recebe os segmentos visíveis deste quadro (de perto para longe) e redesenha.
func show_strips(strips: Array[RoadStrip], count: int) -> void:
	_strips = strips
	_count = count
	queue_redraw()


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
	_build_rows()
	# Passadas separadas (chão, cores lisas, asfalto, faixas) para o desenho sair em
	# poucos lotes; como as linhas não se sobrepõem, a ordem não muda a imagem.
	var rumble := 1.0 + _settings.rumble_width
	var pit_out := rumble + _settings.pit_lane_width
	var hw_m := _settings.road_half_width_m
	for y in _size.y:
		if _row_strip[y] >= 0:
			_span(0.0, _size.x, y, _theme.ground_texture, _ground_color(y), _row_cx[y], _row_hw[y] / hw_m, _row_z[y], _row_light[y])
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
			var cx := _row_cx[y]
			var hw := _row_hw[y]
			_span(cx - hw, cx + hw, y, _theme.road_texture, _road_color(y), cx, hw / hw_m, _row_z[y], _row_light[y])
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
		_row_z.resize(h)
		_row_light.resize(h)
		_row_pit.resize(h)
	_row_strip.fill(-1)
	for k in _count:
		var s := _strips[k]
		var y0 := maxi(ceili(s.far.y), 0)
		var y1 := mini(mini(floori(s.near.y), ceili(s.clip_y) - 1), h - 1)
		var light := (s.index / _settings.rumble_segments) % 2 == 0
		var pit := _track.segments[s.index].surface == SegmentData.Surface.PIT
		for y in range(y0, y1 + 1):
			if _row_strip[y] >= 0:
				continue
			var row := row_at(s, y)
			_row_strip[y] = s.index
			_row_cx[y] = row.x
			_row_hw[y] = row.y
			_row_z[y] = lerpf(s.near_z_m, s.far_z_m, row.z)
			_row_light[y] = light
			_row_pit[y] = pit


func _ground_color(y: int) -> Color:
	return _theme.ground_light if _row_light[y] else _theme.ground_dark


func _road_color(y: int) -> Color:
	return _theme.road_light if _row_light[y] else _theme.road_dark


## Trecho liso da linha `y` entre x0 e x1 (arredondados para pixel inteiro).
func _flat(x0: float, x1: float, y: int, color: Color) -> void:
	var a := clampi(roundi(x0), 0, _size.x)
	var b := clampi(roundi(x1), 0, _size.x)
	if b > a:
		draw_rect(Rect2(a, y, b - a, 1), color)


## Trecho com grão: a textura (tom claro em cima, escuro embaixo) é amostrada na posição
## do mundo (lateral × distância); longe, quando um texel ficaria menor que um pixel, usa
## a cor lisa (sem cintilação).
func _span(x0: float, x1: float, y: int, texture: Texture2D, color: Color, cx: float, px_per_m: float, z_m: float, light: bool) -> void:
	var a := clampi(roundi(x0), 0, _size.x)
	var b := clampi(roundi(x1), 0, _size.x)
	if b <= a:
		return
	var tpm := _theme.grain_texels_per_m
	if texture == null or px_per_m < tpm:
		draw_rect(Rect2(a, y, b - a, 1), color)
		return
	var half_h := texture.get_height() / 2
	var v := floorf(fposmod(z_m * tpm, half_h)) + (0 if light else half_h)
	var u0 := (a - cx) / px_per_m * tpm
	draw_texture_rect_region(texture, Rect2(a, y, b - a, 1), Rect2(u0, v, (b - a) / px_per_m * tpm, 1.0))
