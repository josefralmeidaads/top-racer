extends GutTest
## Bug do usuário (2026-11-16): a zebra tremia nas curvas. Cada borda era arredondada sozinha;
## na curva o centro da pista anda frações de pixel a cada quadro e a largura da zebra (e do
## asfalto) pulava 1 px. Agora as bordas da linha saem de uma borda arredondada + larguras
## inteiras que só dependem da largura da pista naquela linha (estáveis com o centro andando).


func test_largura_da_zebra_nao_muda_com_o_centro_andando() -> void:
	for hw: float in [6.0, 17.3, 40.5, 96.0, 140.0]:
		var larguras := {}
		var asfalto := {}
		var cx := 100.0
		while cx < 102.0:
			var e := RoadRenderer.row_edges(cx, hw, 0.08)
			larguras[e[1] - e[0]] = true
			larguras[e[3] - e[2]] = true
			asfalto[e[2] - e[1]] = true
			cx += 0.07
		assert_eq(larguras.size(), 1, "zebra com largura fixa (meia pista %.1f px)" % hw)
		assert_eq(asfalto.size(), 1, "asfalto com largura fixa (meia pista %.1f px)" % hw)


func test_bordas_em_ordem_e_zebra_com_pelo_menos_1_px() -> void:
	var e := RoadRenderer.row_edges(128.4, 3.0, 0.08)
	assert_lt(e[0], e[1])
	assert_lte(e[1], e[2])
	assert_lt(e[2], e[3])
	assert_eq(e[1] - e[0], 1, "zebra fininha ao longe ainda aparece (1 px)")


func test_bordas_acompanham_o_centro() -> void:
	var a := RoadRenderer.row_edges(100.0, 50.0, 0.08)
	var b := RoadRenderer.row_edges(103.0, 50.0, 0.08)
	assert_eq(b[1] - a[1], 3, "a pista anda junto com o centro")


func test_faixa_central_com_largura_fixa() -> void:
	var larguras := {}
	var cx := 60.0
	while cx < 62.0:
		var f := RoadRenderer.lane_span(cx, 80.0, 1.0 / 3.0, 0.03)
		larguras[f.y - f.x] = true
		cx += 0.09
	assert_eq(larguras.size(), 1, "faixa central sem tremer")
