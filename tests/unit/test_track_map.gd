extends GutTest
## Ticket 09: o mapa da pista (tela de local; o mini-mapa do HUD usa o mesmo), calculado das
## curvas da TrackData: um laço fechado dentro do retângulo pedido.

func test_mapa_de_las_vegas_fecha_e_cabe_no_retangulo() -> void:
	var track := LasVegasTrack.build()
	var rect := Rect2(4, 4, 80, 60)
	var pts := TrackMap.points(track, rect)
	assert_eq(pts.size(), track.segments.size() + 1, "um ponto por segmento + o de chegada")
	assert_almost_eq(pts[0].distance_to(pts[-1]), 0.0, 0.5, "laço fechado")
	for p in pts:
		assert_true(rect.grow(0.01).has_point(p), "%s dentro" % p)
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	assert_true(box.size.x > rect.size.x * 0.9 or box.size.y > rect.size.y * 0.9, "ocupa o retângulo")


func test_laco_que_gira_para_a_direita() -> void:
	# Las Vegas gira para a direita (sentido horário na tela, y para baixo): área positiva
	var pts := TrackMap.points(LasVegasTrack.build(), Rect2(0, 0, 100, 100))
	var area := 0.0
	for i in pts.size() - 1:
		area += pts[i].x * pts[i + 1].y - pts[i + 1].x * pts[i].y
	assert_gt(area, 0.0)


func test_ponto_de_um_carro_no_mapa() -> void:
	var track := LasVegasTrack.build()
	var pts := TrackMap.points(track, Rect2(0, 0, 100, 100))
	assert_eq(TrackMap.point_at(pts, track, 0.0), pts[0], "na linha de chegada")
	assert_eq(TrackMap.point_at(pts, track, track.length_m() * 2.0), pts[0], "dá a volta")
	var mid := TrackMap.point_at(pts, track, 2.5)
	assert_almost_eq(mid.distance_to(pts[0].lerp(pts[1], 0.5)), 0.0, 0.01, "no meio do segmento")
