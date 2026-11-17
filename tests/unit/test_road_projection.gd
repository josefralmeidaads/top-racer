extends GutTest
## Projeção pseudo-3D da pista (ADR-0001, skill pseudo3d-road): funções puras, sem nós.

const W := 256
const META_TELA := Vector2i(256, 112)
const TELA_CHEIA := Vector2i(256, 224)


func _projecao(tamanho: Vector2i = META_TELA) -> RoadProjection:
	return RoadProjection.new(RoadViewSettings.new(), tamanho)


func _faixas(pista: TrackData, camera: RoadCamera, tamanho: Vector2i = META_TELA) -> Array[RoadStrip]:
	var faixas: Array[RoadStrip] = []
	var n := _projecao(tamanho).build_strips(pista, camera, faixas)
	return faixas.slice(0, n)


func test_ponto_central_a_frente_cai_no_meio_da_tela() -> void:
	for tamanho in [META_TELA, TELA_CHEIA]:
		var proj := _projecao(tamanho)
		for z in [5.0, 20.0, 80.0, 300.0]:
			var p := proj.project(0.0, -3.0, z)
			assert_almost_eq(p.x, W / 2.0, 0.0001, "z=%.0f m, tela %s" % [z, tamanho])


func test_escala_cai_com_a_distancia() -> void:
	var proj := _projecao()
	var anterior := INF
	for z in [2.0, 5.0, 20.0, 80.0, 300.0]:
		var escala := proj.project(0.0, -3.0, z).z
		assert_lt(escala, anterior, "mais longe, menor (z=%.0f m)" % z)
		anterior = escala


func test_o_chao_converge_para_o_horizonte_dentro_da_altura_pedida() -> void:
	for tamanho in [META_TELA, TELA_CHEIA]:
		var proj := _projecao(tamanho)
		var perto := proj.project(0.0, -3.0, 6.0).y
		var longe := proj.project(0.0, -3.0, 2000.0).y
		assert_between(longe, 0.0, perto, "longe fica acima do perto (tela %s)" % tamanho)
		assert_almost_eq(longe, proj.horizon_y(), 1.0, "no infinito o chão encosta no horizonte")
		assert_lt(proj.horizon_y(), float(tamanho.y), "horizonte dentro da tela")


func test_reta_mantem_a_pista_no_centro() -> void:
	var faixas := _faixas(TrackBuilder.new().add_straight(200).build(), RoadCamera.new())
	assert_gt(faixas.size(), 20, "desenha bastante pista à frente")
	for f in faixas:
		assert_almost_eq(f.near.x, W / 2.0, 0.001, "segmento %d" % f.index)
		assert_almost_eq(f.far.x, W / 2.0, 0.001, "segmento %d" % f.index)


func test_faixas_vao_de_perto_para_longe_e_cobrem_o_pe_da_tela() -> void:
	var faixas := _faixas(TrackBuilder.new().add_straight(200).build(), RoadCamera.new())
	assert_gte(faixas[0].near.y, float(META_TELA.y), "a primeira faixa começa no pé da tela (sem buraco)")
	for k in range(1, faixas.size()):
		assert_lt(faixas[k].far.y, faixas[k - 1].far.y, "cada faixa termina mais alto que a anterior")
		assert_lt(faixas[k].far.z, faixas[k - 1].far.z, "e mais estreita")


func test_curva_a_direita_desloca_os_segmentos_distantes_para_a_direita() -> void:
	var pista := TrackBuilder.new().add_straight(10).add_curve(8, 40, 8, 2.0).add_straight(100).build()
	var faixas := _faixas(pista, RoadCamera.new())
	var depois_da_entrada := faixas.filter(func(f: RoadStrip) -> bool: return f.index >= 20 and f.index < 50)
	assert_false(depois_da_entrada.is_empty())
	for f in depois_da_entrada:
		assert_gt(f.far.x, W / 2.0, "segmento %d à direita do centro" % f.index)


func test_curva_a_esquerda_vai_para_a_esquerda() -> void:
	var pista := TrackBuilder.new().add_straight(10).add_curve(8, 40, 8, -2.0).add_straight(100).build()
	for f in _faixas(pista, RoadCamera.new()):
		if f.index >= 20 and f.index < 50:
			assert_lt(f.far.x, W / 2.0, "segmento %d à esquerda do centro" % f.index)


func test_camera_a_direita_ve_a_pista_a_esquerda() -> void:
	var camera := RoadCamera.new()
	camera.x = 0.5
	var faixas := _faixas(TrackBuilder.new().add_straight(200).build(), camera)
	assert_lt(faixas[0].near.x, W / 2.0)
	assert_almost_eq(faixas[-1].far.x, W / 2.0, 1.0, "no horizonte, perspectiva converge para o centro")


func test_morro_esconde_o_que_vem_depois_do_topo() -> void:
	var pista := TrackBuilder.new().add_straight(4).add_hill(12, 12.0).add_hill(12, -12.0).add_straight(150).build()
	var faixas := _faixas(pista, RoadCamera.new())
	var indices := faixas.map(func(f: RoadStrip) -> int: return f.index)
	assert_true(indices.has(10), "a subida aparece")
	assert_false(indices.has(22), "a descida logo depois do topo fica escondida")


func test_faixa_guarda_o_clipe_do_que_esta_na_frente() -> void:
	var faixas := _faixas(TrackBuilder.new().add_straight(200).build(), RoadCamera.new())
	for k in range(1, faixas.size()):
		assert_almost_eq(faixas[k].clip_y, faixas[k - 1].far.y, 0.001, "clipe = topo da faixa da frente")


func test_perto_do_fim_da_volta_ve_o_segmento_0_adiante() -> void:
	var pista := TrackBuilder.new().add_straight(120).build()
	var camera := RoadCamera.new()
	camera.z_m = pista.length_m() - 12.0
	var indices := _faixas(pista, camera).map(func(f: RoadStrip) -> int: return f.index)
	assert_between(indices[0], 117, 119, "começa antes da linha de chegada")
	assert_true(indices.has(0) and indices.has(10), "e continua na volta seguinte")
	camera.z_m += pista.length_m() * 2.0
	var depois := _faixas(pista, camera).map(func(f: RoadStrip) -> int: return f.index)
	assert_eq(depois, indices, "a mesma vista duas voltas depois")


func test_reaproveita_as_faixas_entre_quadros() -> void:
	var proj := _projecao()
	var pista := TrackBuilder.new().add_straight(200).build()
	var faixas: Array[RoadStrip] = []
	proj.build_strips(pista, RoadCamera.new(), faixas)
	var primeira := faixas[0]
	var tamanho := faixas.size()
	proj.build_strips(pista, RoadCamera.new(), faixas)
	assert_same(faixas[0], primeira, "o mesmo objeto, sem alocar de novo")
	assert_eq(faixas.size(), tamanho, "a lista não cresce")


func test_linha_da_tela_interpola_a_faixa_em_perspectiva() -> void:
	var faixas := _faixas(TrackBuilder.new().add_straight(200).build(), RoadCamera.new())
	var f := faixas[3]
	var perto := RoadRenderer.row_at(f, f.near.y)
	var longe := RoadRenderer.row_at(f, f.far.y)
	assert_almost_eq(perto.y, f.near.z, 0.001, "meia largura no pé da faixa")
	assert_almost_eq(longe.y, f.far.z, 0.001, "meia largura no topo da faixa")
	var meio := RoadRenderer.row_at(f, (f.near.y + f.far.y) / 2.0)
	assert_between(meio.z, 0.0, 1.0, "fração da distância dentro do segmento")
	# Perspectiva: a parte de perto do segmento ocupa mais linhas da tela, então na
	# metade das linhas ainda não se chegou à metade da distância (z = média harmônica).
	assert_lt(meio.z, 0.5, "na metade da tela, menos da metade do segmento")
	assert_gt(meio.z, 0.0)


func test_altura_do_chao_interpola_dentro_do_segmento() -> void:
	var pista := TrackBuilder.new().add_straight(10).add_hill(10, 10.0).add_straight(10).build()
	assert_eq(RoadProjection.ground_height_at(pista, 25.0), 0.0, "na reta, chão no zero")
	var topo := RoadProjection.ground_height_at(pista, 20 * TrackData.SEGMENT_LENGTH_M + 1.0)
	assert_almost_eq(topo, 10.0, 0.001, "depois do morro, no alto")
	var meio := RoadProjection.ground_height_at(pista, 15 * TrackData.SEGMENT_LENGTH_M)
	assert_between(meio, 2.0, 8.0, "no meio da subida, no meio do caminho")


func test_camera_medida_do_chao_sob_o_carro_mantem_o_carro_no_asfalto_nos_morros() -> void:
	# como nos jogos de 16 bits, a altura da câmera é medida do chão sob o carro: o pé do
	# carro fica sempre na mesma linha da tela, sobre a pista, na subida e na crista
	var pista := TrackBuilder.new().add_straight(10).add_hill(20, 15.0).add_hill(20, -15.0).add_straight(10).build()
	var p := _projecao()
	var camera := RoadCamera.new()
	camera.height_ref_ahead_m = 3.8
	var linhas: Array[float] = []
	for z in [2.0, 60.0, 100.0, 150.0, 200.0, 230.0]:
		camera.z_m = z
		linhas.append(p.ground_y_ahead(pista, camera, 3.8))
	for y in linhas:
		assert_almost_eq(y, linhas[0], 0.01, "pé do carro na mesma linha")
	var sem_ref := RoadCamera.new()
	sem_ref.z_m = 200.0
	assert_ne(snappedf(p.ground_y_ahead(pista, sem_ref, 3.8), 0.1), snappedf(linhas[0], 0.1), "medindo do chão sob a câmera, a descida o tiraria do lugar")


func test_ponto_a_frente_casa_com_as_bordas_das_faixas_na_curva_e_no_morro() -> void:
	# pistas/08: a boca do túnel atrás da crista é projetada por point_ahead; nas faixas
	# visíveis ela tem de cair exatamente onde a pista é desenhada
	var pista := RioTrack.build()
	var camera := RoadCamera.new()
	camera.z_m = 225 * TrackData.SEGMENT_LENGTH_M + 2.0
	camera.x = 0.3
	var projecao := _projecao()
	var faixas: Array[RoadStrip] = []
	var n := projecao.build_strips(pista, camera, faixas)
	var cam_z := fposmod(camera.z_m, pista.length_m())
	for k in range(1, mini(n, 12)):
		var s := faixas[k]
		var p := projecao.point_ahead(pista, camera, s.near_z_m - cam_z)
		assert_almost_eq(p.x, s.near.x, 0.01, "x da faixa %d" % k)
		assert_almost_eq(p.y, s.near.y, 0.01, "linha da faixa %d" % k)
		assert_almost_eq(p.z, s.near.z, 0.01, "meia largura da faixa %d" % k)
