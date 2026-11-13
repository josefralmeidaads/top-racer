class_name RoadRenderer
extends Node2D
## Desenha o chão, as zebras, o asfalto, o pit lane e as faixas centrais dos segmentos
## já projetados (RoadProjection). Polígonos simples repetidos: o caso em que `_draw()`
## é a primitiva nativa (skill godot).

var _strips: Array[RoadStrip] = []
var _count: int = 0
var _track: TrackData
var _settings: RoadViewSettings
var _theme: RoadTheme
var _size: Vector2i
var _horizon_y: float = 0.0
var _quad_colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])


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
	queue_redraw()


func strip_count() -> int:
	return _count


func _draw() -> void:
	if _track == null:
		return
	draw_rect(Rect2(0.0, _horizon_y, _size.x, _size.y - _horizon_y), _theme.ground_dark)
	# Primeiro todo o chão, depois todo o asfalto (senão a faixa de chão de um segmento
	# risca o asfalto do vizinho). Sempre de longe para perto: nos morros, o asfalto da
	# frente cobre o de trás.
	for k in range(_count - 1, -1, -1):
		_draw_ground(_strips[k])
	for k in range(_count - 1, -1, -1):
		_draw_road(_strips[k])


func _is_light(s: RoadStrip) -> bool:
	return (s.index / _settings.rumble_segments) % 2 == 0


func _draw_ground(s: RoadStrip) -> void:
	var top := floorf(s.far.y)
	draw_rect(Rect2(0.0, top, _size.x, ceilf(s.near.y) - top), _theme.ground_light if _is_light(s) else _theme.ground_dark)


func _draw_road(s: RoadStrip) -> void:
	var light := _is_light(s)
	var rumble := 1.0 + _settings.rumble_width
	if _track.segments[s.index].surface == SegmentData.Surface.PIT:
		var pit_out := rumble + _settings.pit_lane_width
		_quad(s, rumble, pit_out, _theme.road_light if light else _theme.road_dark)
		_quad(s, pit_out, pit_out + _settings.rumble_width, _theme.rumble_light if light else _theme.rumble_dark)
	_quad(s, -rumble, rumble, _theme.rumble_light if light else _theme.rumble_dark)
	_quad(s, -1.0, 1.0, _theme.road_light if light else _theme.road_dark)
	if light:
		var lanes := _settings.lane_count
		var line := _settings.lane_line_width
		for lane in range(1, lanes):
			var at := -1.0 + 2.0 * lane / lanes
			_quad(s, at - line, at + line, _theme.lane_line)


## Trapézio entre as posições laterais `from` e `to` (em meias larguras de pista).
## `draw_primitive` desenha o quadrilátero direto, sem triangular: um trapézio que
## vira linha perto do horizonte não gera erro. A borda de perto desce 1 px para
## não sobrar fresta entre segmentos (o segmento da frente, desenhado depois, cobre).
func _quad(s: RoadStrip, from: float, to: float, color: Color) -> void:
	_quad_colors.fill(color)
	var near_y := s.near.y + 1.0
	draw_primitive(PackedVector2Array([
		Vector2(s.near.x + from * s.near.z, near_y),
		Vector2(s.near.x + to * s.near.z, near_y),
		Vector2(s.far.x + to * s.far.z, s.far.y),
		Vector2(s.far.x + from * s.far.z, s.far.y),
	]), _quad_colors, PackedVector2Array())
