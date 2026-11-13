extends GutTest
## Sprites de beira em retângulos de pixels inteiros (sem distorção) e sombra no chão.


func test_retangulo_inteiro_ancorado_no_centro_do_pe() -> void:
	var r := RoadsideRenderer.screen_rect(Vector2i(24, 48), 0.85, 100.4, 80.6)
	assert_eq(r.size, Vector2i(20, 41), "tamanho arredondado para pixels inteiros")
	assert_eq(r.end.y, 81, "o pé encosta na linha do chão")
	assert_eq(r.position.x, 90, "centro do pé no x do chão")


func test_mesma_escala_mesmo_tamanho_em_qualquer_posicao() -> void:
	var a := RoadsideRenderer.screen_rect(Vector2i(24, 48), 0.85, 10.2, 50.0)
	var b := RoadsideRenderer.screen_rect(Vector2i(24, 48), 0.85, 200.7, 90.0)
	assert_eq(a.size, b.size, "o sprite não muda de forma ao andar pela tela")


func test_morro_corta_as_linhas_de_baixo() -> void:
	var full := Rect2i(10, 40, 20, 40)
	var drawn := RoadsideRenderer.drawn_rect(full, 60.0)
	assert_eq(drawn.size.y, 20, "só as linhas acima do clipe")
	var src := RoadsideRenderer.source_rect(Vector2i(24, 48), full, drawn)
	assert_eq(src.size.y, 24.0, "metade de cima da textura")
	assert_eq(RoadsideRenderer.drawn_rect(full, 30.0).size.y, 0, "todo atrás do morro")


func test_sombra_no_pe_do_lado_oposto_a_luz() -> void:
	var full := Rect2i(100, 40, 24, 48)
	var foot := Vector2i(9, 14)
	var s := RoadsideRenderer.shadow_rect(full, Vector2i(24, 48), foot)
	assert_eq(s.end.y, full.end.y + 1, "a sombra cola na base do objeto")
	assert_gt(s.size.x, 6, "mais larga que o pé")
	assert_lte(s.size.y, maxi(2, s.size.x / 3), "achatada")
	var pe_centro := full.position.x + (foot.x + foot.y + 1) / 2.0
	assert_gt(s.get_center().x, pe_centro, "a luz vem do alto à esquerda: a sombra cai para a direita")


func _tamanhos(alturas: Array[int]) -> SpriteSizes:
	var s := SpriteSizes.new()
	for h in alturas:
		s.textures.append(PlaceholderTexture2D.new())
		(s.textures[-1] as PlaceholderTexture2D).size = Vector2(h, h)
	return s


func test_escolhe_o_tamanho_pronto_sem_reamostrar() -> void:
	var s := _tamanhos([48, 42, 36, 30, 24, 12, 6])
	assert_eq(s.pick(40.0), Vector2i(2, 1), "o maior que cabe (36 px), em 1:1")
	assert_eq(s.pick(24.0), Vector2i(4, 1))
	assert_eq(s.pick(48.0), Vector2i(0, 1), "o original")
	assert_eq(s.pick(100.0), Vector2i(0, 2), "perto: o original × 2 (só múltiplos inteiros)")
	assert_eq(s.pick(4.0).x, -1, "menor que o menor tamanho: não desenha")


func test_rolador_nasce_para_cruzar_a_pista_a_frente_da_camera() -> void:
	# câmera a 50 m/s; o rolador nasce a 120 m e anda 1,2 meia-largura/s para a direita
	for alvo in [-0.6, 0.0, 0.7]:
		var x0 := RoadView.crossing_start(120.0, 35.0, alvo, 1.2, 50.0)
		var t := (120.0 - 35.0) / 50.0
		assert_almost_eq(x0 + 1.2 * t, alvo, 0.001, "chega ao meio da pista quando está a 35 m")
		assert_lt(x0, alvo, "vem da esquerda")


func test_luz_sai_da_luminaria_do_poste() -> void:
	# poste de 24×64 desenhado em 1:1 com o pé em (100, 80): luminária em x 3..8, y 6..7
	var dest := Rect2i(88, 16, 24, 64)
	var luz := RoadView.lamp_light(dest, Vector2i(24, 64), Vector2(9.0, 3.0), 4.0)
	var cabeca: Vector4 = luz[0]
	var circulo: Vector4 = luz[1]
	assert_between(cabeca.x, 88.0 + 3.0, 88.0 + 9.0, "a luz nasce na luminária (lado esquerdo do sprite)")
	assert_between(cabeca.y, 16.0 + 5.0, 16.0 + 9.0, "na altura da lâmpada")
	assert_eq(circulo.x, cabeca.x, "o círculo de luz fica bem embaixo da luminária")
	assert_eq(circulo.y, 80.0, "no chão, na linha do pé do poste")
	assert_eq(circulo.z, 36.0, "9 m × 4 px/m")


func test_poste_fora_da_tela_nao_ilumina() -> void:
	assert_true(RoadView.lamp_light(Rect2i(300, 16, 24, 64), Vector2i(24, 64), Vector2(9.0, 3.0), 4.0, 256).is_empty(),
		"luminária fora da tela: sem luz")
	assert_true(RoadView.lamp_light(Rect2i(88, 16, 24, 0), Vector2i(24, 64), Vector2(9.0, 3.0), 4.0, 256).is_empty(),
		"poste escondido atrás do morro: sem luz")
