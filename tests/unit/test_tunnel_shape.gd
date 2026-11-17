extends GutTest
## pistas/08: o túnel desenhado. A forma (seção, faixas da parede, luminárias e a boca na
## encosta) é medida em metros e não depende da tela: o interior e a boca usam a mesma
## projeção, então o vão da boca casa com as paredes de dentro.

const HALF_W := 5.0


func _area(polys: Array[PackedVector2Array]) -> float:
	var total := 0.0
	for p in polys:
		var a := 0.0
		for i in p.size():
			var q := p[(i + 1) % p.size()]
			a += p[i].x * q.y - q.x * p[i].y
		total += absf(a) / 2.0
	return total


func test_secao_cabe_a_pista_com_calcada_e_teto_alto() -> void:
	var s := TunnelShape.cross_section(HALF_W)
	assert_eq(s[0], Vector2(-TunnelShape.wall_x(HALF_W), 0.0), "começa no pé da parede esquerda")
	assert_eq(s[s.size() - 1], Vector2(TunnelShape.wall_x(HALF_W), 0.0), "termina no pé da direita")
	assert_gt(TunnelShape.wall_x(HALF_W), HALF_W * 1.2, "asfalto, zebra e calçada cabem entre as paredes")
	var top := 0.0
	for p in s:
		top = maxf(top, p.y)
	assert_almost_eq(top, TunnelShape.HEIGHT_M, 0.001)
	assert_gt(TunnelShape.HEIGHT_M, 6.0, "o teto passa bem acima da câmera (2,8 m)")


func test_cantos_chanfrados_como_abobada() -> void:
	var s := TunnelShape.cross_section(HALF_W)
	assert_eq(s.size(), 6, "pé, quina chanfrada e teto dos dois lados")
	assert_lt(s[2].x - s[1].x, 0.01 + TunnelShape.CHAMFER_M)
	assert_gt(s[2].x, s[1].x, "o chanfro vai para dentro")


func test_faixas_da_parede_empilham_do_chao_ao_chanfro() -> void:
	var bands := TunnelShape.wall_bands()
	assert_eq(bands[0][0], 0.0, "a primeira faixa nasce no chão")
	for i in range(1, bands.size()):
		assert_eq(bands[i][0], bands[i - 1][1], "faixas coladas, sem fresta")
	assert_eq(bands[bands.size() - 1][1], TunnelShape.HEIGHT_M - TunnelShape.CHAMFER_M, "a última encosta no chanfro")


func test_tom_escurece_com_a_distancia() -> void:
	var last := -1
	for d in [1.0, 15.0, 30.0, 50.0, 80.0, 120.0, 300.0]:
		var t := TunnelShape.depth_tone(d)
		assert_gte(t, last, "mais longe nunca fica mais claro (%.0f m)" % d)
		last = t
	assert_eq(TunnelShape.depth_tone(2.0), 0, "perto da câmera: o tom mais claro")
	assert_eq(TunnelShape.depth_tone(300.0), TunnelShape.TONES - 1, "lá no fundo: o mais escuro")


func test_luminarias_no_meio_do_teto_a_cada_dois_segmentos() -> void:
	assert_true(TunnelShape.has_lamp(0) and not TunnelShape.has_lamp(1) and TunnelShape.has_lamp(2))
	var lamp := TunnelShape.lamp_rect_m()
	assert_almost_eq(lamp.get_center().x, 0.0, 0.001, "centrada no teto")
	assert_lt(lamp.size.x, TunnelShape.wall_x(HALF_W), "estreita perto da largura do túnel")


func test_boca_nao_tampa_o_vao() -> void:
	var hole := TunnelShape.cross_section(HALF_W)
	# o vão um pouco para dentro: a moldura pode encostar na borda, nunca entrar
	var inner := Geometry2D.offset_polygon(hole, -0.05)[0]
	for part: Array in TunnelShape.portal_face(HALF_W):
		var poly: PackedVector2Array = part[0]
		assert_almost_eq(_area(Geometry2D.intersect_polygons(poly, inner)), 0.0, 0.001, "peça %s fora do vão" % [part[1]])


func test_boca_cobre_a_encosta_alem_dos_objetos_mais_afastados() -> void:
	var lo := INF
	var hi := -INF
	var top := 0.0
	for part: Array in TunnelShape.portal_face(HALF_W):
		for p: Vector2 in part[0]:
			lo = minf(lo, p.x)
			hi = maxf(hi, p.x)
			top = maxf(top, p.y)
	# os objetos de beira vão até 10 meias larguras (bosques de coqueiros): ficam atrás do morro
	assert_lte(lo, -10.5 * HALF_W)
	assert_gte(hi, 10.5 * HALF_W)
	assert_gt(top, TunnelShape.HEIGHT_M + 4.0, "o morro sobe bem acima da boca")


func test_boca_tem_rocha_mata_e_concreto() -> void:
	var roles := {}
	for part: Array in TunnelShape.portal_face(HALF_W):
		roles[part[1]] = true
		assert_between(part[2] as int, 0, 4, "tom dentro da rampa")
	for r in [TunnelShape.Role.ROCK, TunnelShape.Role.GREEN, TunnelShape.Role.CONCRETE]:
		assert_true(roles.has(r), "a boca tem %s" % TunnelShape.Role.keys()[r])


func test_boca_e_deterministica() -> void:
	assert_eq(str(TunnelShape.portal_face(HALF_W)), str(TunnelShape.portal_face(HALF_W)))


func test_ponto_dentro_da_faixa_em_perspectiva() -> void:
	var s := RoadStrip.new()
	s.near = Vector3(128.0, 100.0, 40.0)
	s.far = Vector3(128.0, 60.0, 20.0)
	var p := TunnelShape.strip_point(s, 0.0)
	assert_eq(p, Vector3(128.0, 100.0, 40.0), "na borda de perto")
	var mid := TunnelShape.strip_point(s, 0.5)
	# meia largura 1/lerp(1/40, 1/20, .5) = 26,67: perto da borda de longe, não no meio da tela
	assert_almost_eq(mid.z, 26.667, 0.01)
	assert_lt(mid.y, 80.0)
