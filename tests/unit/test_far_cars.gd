extends GutTest
## Ticket 08: os carros do pelotão vistos de longe, em tamanhos prontos (o mesmo modelo
## desenhado em cada escala, sem reamostrar; ADR-0006), e o quadro de virada pelo volante.

const CARROS := ["vermelho", "branco", "roxo", "azul"]


func test_cada_carro_tem_tamanhos_de_longe_do_maior_ao_menor(p = use_parameters(CARROS)) -> void:
	var sheet: CarSheet = load("res://resources/cars/%s.tres" % p)
	assert_not_null(sheet.far_texture, "folha de longe")
	assert_eq(sheet.far_rects.size(), sheet.far_scales.size() * sheet.yaw_count * sheet.far_variants)
	assert_almost_eq(sheet.far_scales[0], 1.0, 0.001, "o maior é o tamanho do carro grande")
	for yaw in sheet.yaw_count:
		for braking in [false, true]:
			var sizes := sheet.far_sizes(yaw, braking)
			assert_eq(sizes.textures.size(), sheet.far_scales.size())
			var last_h := 1 << 30
			for t in sizes.textures:
				assert_gt(t.get_height(), 0)
				assert_lte(t.get_height(), last_h, "%s: do maior ao menor" % p)
				last_h = t.get_height()
			assert_lte(last_h, 4, "o menor cabe perto do horizonte")
	assert_same(sheet.far_sizes(2, false), sheet.far_sizes(2, false), "feitos uma vez")


func test_o_quadro_grande_de_longe_tem_a_altura_do_carro_grande() -> void:
	var sheet: CarSheet = load("res://resources/cars/vermelho.tres")
	var big := sheet.far_sizes(sheet.straight_yaw(), false).textures[0]
	# vai do alto do carro até o pé (sem as linhas vazias abaixo do pé do quadro grande)
	assert_almost_eq(float(big.get_height()), sheet.origin.y + 1.0, 2.0)
	assert_eq(big.get_width(), sheet.frame_size.x, "pé no meio")


func test_freando_acende_a_lanterna_de_longe() -> void:
	var sheet: CarSheet = load("res://resources/cars/vermelho.tres")
	var normal := sheet.far_sizes(sheet.straight_yaw(), false).textures[0].get_image()
	var freando := sheet.far_sizes(sheet.straight_yaw(), true).textures[0].get_image()
	assert_ne(normal.get_data(), freando.get_data(), "quadro de freada diferente")


func test_virada_de_longe_pelo_volante() -> void:
	assert_eq(RoadView.far_yaw(0.0, 5), 2, "reto")
	assert_eq(RoadView.far_yaw(0.1, 5), 2, "quase reto")
	assert_eq(RoadView.far_yaw(0.3, 5), 3, "leve à direita")
	assert_eq(RoadView.far_yaw(1.0, 5), 4, "forte à direita")
	assert_eq(RoadView.far_yaw(-0.3, 5), 1, "leve à esquerda")
	assert_eq(RoadView.far_yaw(-1.0, 5), 0, "forte à esquerda")
