class_name TrackMapView
extends Control
## Desenha o mapa da pista (TrackMap) em pixels inteiros: traço de 2 px em relevo (miolo
## branco, borda de baixo/direita cinza-claro), contorno escuro, sombra projetada para
## baixo à direita e a linha de chegada quadriculada. Desenhado uma vez, quando a pista muda.

@export var line_color: Color = TopRacerPalette.color(TopRacerPalette.WHITE)
@export var outline_color: Color = TopRacerPalette.color(TopRacerPalette.INK)
@export var start_color: Color = TopRacerPalette.color(TopRacerPalette.RED)
@export var edge_color: Color = TopRacerPalette.color(TopRacerPalette.GREY_LIGHT)

var _points := PackedVector2Array()


func set_track(track: TrackData) -> void:
	_points = TrackMap.points(track, Rect2(Vector2(3, 3), size - Vector2(6, 6)))
	queue_redraw()


func points() -> PackedVector2Array:
	return _points


func _draw() -> void:
	if _points.size() < 2:
		return
	# sombra (contorno deslocado 1 px), contorno, borda clara e miolo branco
	var passes: Array = [[outline_color, 1, Vector2(1, 1), 2], [outline_color, 1, Vector2.ZERO, 2], [edge_color, 0, Vector2.ZERO, 2], [line_color, 0, Vector2.ZERO, 1]]
	for pass_spec: Array in passes:
		var color: Color = pass_spec[0]
		var grow: int = pass_spec[1]
		var offset: Vector2 = pass_spec[2]
		var core: int = pass_spec[3]
		for i in _points.size() - 1:
			var a := _points[i]
			var b := _points[i + 1]
			var steps := maxi(1, ceili(a.distance_to(b) * 2.0))
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps).floor() + offset
				draw_rect(Rect2(p - Vector2(grow, grow), Vector2(core + 2 * grow, core + 2 * grow)), color)
	# linha de chegada quadriculada (2 fileiras), com contorno
	var s := _points[0].floor()
	draw_rect(Rect2(s - Vector2(4, 1), Vector2(10, 4)), outline_color)
	for x in 8:
		for y in 2:
			draw_rect(Rect2(s + Vector2(x - 3, y), Vector2.ONE), line_color if (x + y) % 2 == 0 else start_color)
