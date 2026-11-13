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
