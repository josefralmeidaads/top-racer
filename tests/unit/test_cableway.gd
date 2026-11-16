extends GutTest
## Pistas/07i (pedido do usuário): os bondinhos do Pão de Açúcar se movem, subindo e descendo
## pelos cabos (Praia Vermelha → Urca → Pão), dois por trecho, cruzando no meio e parando nas
## estações. O desenho fica dentro da camada distante (troca de cor com o clima).

const RioBackground := preload("res://tools/art/rio_background.gd")


func test_ida_e_volta_com_parada_nas_estacoes() -> void:
	var trip := 10.0
	var dwell := 2.0
	assert_eq(CablewayView.car_t(0.0, trip, dwell, 0.0), 0.0, "parado embaixo")
	assert_eq(CablewayView.car_t(1.9, trip, dwell, 0.0), 0.0, "ainda na estação de baixo")
	var subindo := CablewayView.car_t(7.0, trip, dwell, 0.0)
	assert_between(subindo, 0.3, 0.7, "no meio da subida")
	assert_eq(CablewayView.car_t(12.5, trip, dwell, 0.0), 1.0, "parado em cima")
	var descendo := CablewayView.car_t(19.0, trip, dwell, 0.0)
	assert_between(descendo, 0.3, 0.7, "descendo")
	assert_almost_eq(CablewayView.car_t(24.0, trip, dwell, 0.0), 0.0, 0.001, "volta ao começo (ciclo de 24 s)")


func test_dois_bondinhos_em_sentidos_opostos() -> void:
	for s: float in [0.0, 3.0, 7.0, 13.0, 19.0]:
		var a := CablewayView.car_t(s, 10.0, 2.0, 0.0)
		var b := CablewayView.car_t(s, 10.0, 2.0, 0.5)
		assert_almost_eq(a + b, 1.0, 0.001, "um sobe enquanto o outro desce (%.0f s)" % s)


func test_movimento_suave_sem_saltos() -> void:
	var antes := CablewayView.car_t(0.0, 10.0, 2.0, 0.0)
	for i: int in range(1, 24 * 60):
		var t := CablewayView.car_t(i / 60.0, 10.0, 2.0, 0.0)
		assert_lt(absf(t - antes), 0.02, "passo pequeno por quadro")
		antes = t


func test_cabos_ligam_praia_vermelha_urca_e_pao() -> void:
	var pao: int = RioBackground.anchors()[&"pao_de_acucar"]
	var rotas: Array[PackedVector2Array] = RioBackground.cableways(pao)
	assert_eq(rotas.size(), 2, "dois trechos")
	for r: PackedVector2Array in rotas:
		assert_gt(r.size(), 8, "cabo com vários pontos")
		assert_lt(r[r.size() - 1].y, r[0].y, "sobe da estação de baixo para a de cima")
	assert_lt(rotas[1][rotas[1].size() - 1].x, pao, "chega no ombro do Pão (à esquerda do topo)")
	assert_almost_eq(rotas[0][rotas[0].size() - 1].x, rotas[1][0].x, 3.0, "o 1º trecho termina onde o 2º começa (Urca)")


func test_tema_do_rio_tem_os_cabos_na_camada_distante() -> void:
	var theme: RoadTheme = load("res://resources/themes/rio.tres")
	var com_cabo := 0
	for b: BackdropLayer in theme.backdrops:
		if not b.cableways.is_empty():
			com_cabo += 1
	assert_eq(com_cabo, 1, "só a camada do Pão de Açúcar")
	var lv: RoadTheme = TrackCatalog.def(&"las_vegas").theme
	for b: BackdropLayer in lv.backdrops:
		assert_true(b.cableways.is_empty(), "Las Vegas sem bondinho")


func test_bondinho_desenhado_com_janela_que_acende() -> void:
	var px: Array[Vector3i] = CablewayView.car_pixels()
	var cores := {}
	for p: Vector3i in px:
		cores[p.z] = true
	assert_true(cores.has(TopRacerPalette.LAMP), "janela LAMP (vidro de dia, acesa à noite)")
	assert_true(cores.has(TopRacerPalette.RED), "lataria vermelha")
	assert_gte(px.size(), 7, "bondinho de 3×2 com a haste")


func test_bondinhos_sao_sprites_que_andam() -> void:
	var view := CablewayView.new()
	var pao: int = RioBackground.anchors()[&"pao_de_acucar"]
	view.routes = RioBackground.cableways(pao)
	add_child_autofree(view)
	assert_eq(view.get_child_count(), 4, "2 bondinhos por trecho")
	var antes := (view.get_child(0) as Sprite2D).position
	view._process(6.0)
	assert_ne((view.get_child(0) as Sprite2D).position, antes, "andou no cabo")
