extends GutTest
## Dados de pista (ADR-0001, skill pseudo3d-road): TrackData montada por trechos.


func test_comprimento_e_numero_de_segmentos_vezes_tamanho_do_segmento() -> void:
	var pista := TrackBuilder.new().add_straight(10).add_curve(4, 6, 4, 2.0).add_hill(8, 12.0).build()
	assert_eq(pista.segments.size(), 32)
	assert_almost_eq(pista.length_m(), 32 * 5.0, 0.0001, "32 segmentos de 5 m")


func test_a_volta_retorna_ao_segmento_0() -> void:
	var pista := TrackBuilder.new().add_straight(20).build()
	assert_eq(pista.segment_index_at(0.0), 0)
	assert_eq(pista.segment_index_at(pista.length_m() - 0.01), 19, "último segmento antes da linha")
	assert_eq(pista.segment_index_at(pista.length_m()), 0, "passou da linha: segmento 0 de novo")
	assert_eq(pista.segment_index_at(pista.length_m() * 2.0 + 7.0), 1, "segunda volta, 7 m depois da linha")


## Curvas curtas também não podem ter "quina": com ease-in-out, o maior salto entre
## dois segmentos é ~1,57 × força / n (n = segmentos da rampa).
func test_curva_curta_entra_e_sai_sem_quina(p = use_parameters([[10, 5, 10], [4, 8, 4]])) -> void:
	var enter: int = p[0]
	var leave: int = p[2]
	var pista := TrackBuilder.new().add_straight(2).add_curve(enter, p[1], leave, 4.0).add_straight(2).build()
	var curvas: Array[float] = []
	for s in pista.segments:
		curvas.append(s.curve)
	assert_eq(curvas.max(), 4.0, "chega à força pedida")
	assert_eq(curvas[2 + enter + p[1] + leave - 1], 0.0, "o último segmento da saída já é reta")
	var salto_maximo := 1.6 * 4.0 / mini(enter, leave)
	for i in range(1, curvas.size()):
		assert_lte(absf(curvas[i] - curvas[i - 1]), salto_maximo, "sem quina entre %d e %d" % [i - 1, i])


func test_comeco_de_curva_inclui_contracurva_colada() -> void:
	var pista := TrackBuilder.new().add_straight(4).add_curve(4, 4, 4, 2.0).add_curve(4, 4, 4, -2.0).add_straight(4).build()
	var comecos: Array[int] = []
	for i in pista.segments.size():
		if pista.is_curve_start(i):
			comecos.append(i)
	assert_eq(comecos, [4, 16] as Array[int], "começa a curva à direita e, colada nela, a contracurva")


func test_morro_sobe_suave_e_termina_na_altura_pedida() -> void:
	var pista := TrackBuilder.new().add_straight(3).add_hill(10, 20.0).add_hill(10, -20.0).build()
	assert_almost_eq(pista.segments[12].elevation_m, 20.0, 0.0001, "topo do morro")
	assert_almost_eq(pista.segments[-1].elevation_m, 0.0, 0.0001, "desce de volta ao nível")
	for i in range(1, pista.segments.size()):
		var degrau := absf(pista.segments[i].elevation_m - pista.segments[i - 1].elevation_m)
		assert_lt(degrau, 20.0 * 0.2, "sem degrau de altura em %d" % i)


func test_pit_lane_fica_marcado_entre_a_entrada_e_a_saida() -> void:
	var pista := TrackBuilder.new().add_straight(30).mark_pit(5, 20).build()
	assert_eq(pista.pit_entry_segment, 5)
	assert_eq(pista.pit_exit_segment, 20)
	for i in pista.segments.size():
		var no_pit := i >= 5 and i <= 20
		var esperado := SegmentData.Surface.PIT if no_pit else SegmentData.Surface.ROAD
		assert_eq(pista.segments[i].surface, esperado, "superfície do segmento %d" % i)


func test_tunel_e_um_trecho_marcado_na_pista() -> void:
	var pista := TrackBuilder.new().add_straight(30).mark_tunnel(10, 19).build()
	assert_false(pista.is_tunnel_at(9 * 5.0 + 1.0), "antes da boca")
	assert_true(pista.is_tunnel_at(10 * 5.0), "na boca")
	assert_true(pista.is_tunnel_at(19 * 5.0 + 4.9), "no fim")
	assert_false(pista.is_tunnel_at(20 * 5.0), "saiu")
	assert_true(pista.is_tunnel_at(pista.length_m() + 12 * 5.0), "na volta seguinte também")
