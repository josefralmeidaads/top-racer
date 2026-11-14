class_name TrackMapView
extends Control
## Desenha o mapa da pista (TrackMap) em pixels inteiros: traço de 2 px com contorno
## escuro e a linha de chegada marcada. Desenhado uma vez, quando a pista muda.

@export var line_color: Color = TopRacerPalette.color(TopRacerPalette.WHITE)
@export var outline_color: Color = TopRacerPalette.color(TopRacerPalette.INK)
@export var start_color: Color = TopRacerPalette.color(TopRacerPalette.RED)

var _points := PackedVector2Array()


func set_track(track: TrackData) -> void:
	_points = TrackMap.points(track, Rect2(Vector2(3, 3), size - Vector2(6, 6)))
	queue_redraw()


func points() -> PackedVector2Array:
	return _points


func _draw() -> void:
	if _points.size() < 2:
		return
	for pass_i in 2:
		var color := outline_color if pass_i == 0 else line_color
		var grow := 1 if pass_i == 0 else 0
		for i in _points.size() - 1:
			var a := _points[i]
			var b := _points[i + 1]
			var steps := maxi(1, ceili(a.distance_to(b) * 2.0))
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps).floor()
				draw_rect(Rect2(p - Vector2(grow, grow), Vector2(2 + 2 * grow, 2 + 2 * grow)), color)
	var s := _points[0].floor()
	draw_rect(Rect2(s - Vector2(3, 0), Vector2(8, 2)), start_color)
