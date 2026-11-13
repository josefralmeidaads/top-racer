extends GutTest
## Tema do deserto (ADR-0006): cores só da paleta e arte para todo objeto da pista.

const THEME := preload("res://resources/themes/desert.tres")


func test_cores_do_chao_sao_da_paleta() -> void:
	for nome in ["ground_light", "ground_dark", "road_light", "road_dark", "rumble_light", "rumble_dark", "lane_line", "shadow_color"]:
		var cor: Color = THEME.get(nome)
		assert_gte(TopRacerPalette.index_of(cor), 0, "%s está na paleta" % nome)


func test_paleta_cabe_no_hardware_de_16_bits() -> void:
	for i in TopRacerPalette.count():
		var c := TopRacerPalette.RGB5[i]
		for canal in [c.x, c.y, c.z]:
			assert_between(canal, 0, 31, "%s em 5 bits por canal" % TopRacerPalette.NAMES[i])
	assert_eq(TopRacerPalette.NAMES.size(), TopRacerPalette.count(), "um nome por cor")


func test_todo_objeto_de_las_vegas_tem_sprite_e_altura() -> void:
	for segmento in LasVegasTrack.build().segments:
		for obj in segmento.objects:
			assert_true(THEME.object_sizes.has(obj.kind), "sprite de %s" % obj.kind)
			assert_gte(THEME.object_sizes[obj.kind].textures.size(), 5, "tamanhos prontos de %s" % obj.kind)
			assert_gt(THEME.object_heights_m.get(obj.kind, 0.0), 0.0, "altura de %s" % obj.kind)


func test_fundo_em_camadas_com_ceu_atras() -> void:
	assert_gte(THEME.backdrops.size(), 4, "céu, nuvens, distância e serras")
	assert_lte(THEME.backdrops[0].scroll_factor, THEME.backdrops[-1].scroll_factor, "o céu desliza menos que a serra")
	for camada in THEME.backdrops:
		assert_not_null(camada.texture)
