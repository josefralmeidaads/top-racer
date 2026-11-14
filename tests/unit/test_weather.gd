extends GutTest
## Climas da pista (prévia visual): troca de paleta como nos cartuchos de 16 bits.

const P := preload("res://scripts/art/top_racer_palette.gd")
const NOMES: Array[StringName] = [&"arido", &"noite", &"escuro", &"chuva", &"tempestade", &"gelo"]


func _clima(nome: StringName) -> WeatherPreset:
	return load("res://resources/weather/%s.tres" % nome)


func _lum(i: int) -> float:
	return P.color(i).get_luminance()


func test_os_seis_climas_existem_com_mapa_completo() -> void:
	for nome in NOMES:
		var w := _clima(nome)
		assert_not_null(w, "clima %s" % nome)
		for mapa in [w.palette_map, w.lit_map, w.flash_map, w.lamp_map]:
			assert_eq(mapa.size(), P.count(), "%s: uma cor de destino por cor da paleta" % nome)
			for destino in mapa:
				assert_between(destino, 0, P.count() - 1, "%s: destino dentro da paleta" % nome)


func test_arido_nao_muda_nada() -> void:
	var w := _clima(&"arido")
	for i in P.count():
		if i in [P.LAMP, P.TAIL_LIGHT]:
			continue
		assert_eq(w.palette_map[i], i, "%s igual" % P.NAMES[i])
	assert_eq(w.palette_map[P.LAMP], P.GREY_LIGHT, "de dia a lâmpada do poste fica apagada")
	assert_eq(w.palette_map[P.TAIL_LIGHT], P.CAR_RED_LIGHT, "e a lanterna do carro também")
	assert_true(w.roller == WeatherPreset.Roller.TUMBLEWEED and w.dust and w.heat_haze)
	assert_false(w.rain or w.snow or w.lightning or w.headlights)


func test_noite_escurece_tudo_menos_luzes_e_placas_refletivas() -> void:
	for nome in [&"noite", &"escuro"]:
		var w := _clima(nome)
		for i in P.count():
			if i in [P.LAMP, P.YELLOW, P.YELLOW_DARK, P.WHITE, P.WINDOW_WARM, P.WINDOW_ORANGE]:
				continue
			assert_lte(_lum(w.palette_map[i]), _lum(i) + 0.01, "%s: %s não clareia" % [nome, P.NAMES[i]])
		assert_lt(_lum(w.palette_map[P.SKY_HAZE]), _lum(P.SKY_HAZE) * 0.3, "%s: céu noturno (menos de 30%% do dia)" % nome)
		assert_eq(w.palette_map[P.LAMP], P.LAMP, "%s: lâmpada acesa" % nome)
		assert_eq(w.palette_map[P.TAIL_LIGHT], P.TAIL_LIGHT, "%s: lanterna do carro acesa" % nome)
	var noite := _clima(&"noite")
	assert_gt(_lum(noite.lit_map[P.ASPHALT_LIGHT]), _lum(noite.palette_map[P.ASPHALT_LIGHT]), "o farol clareia o asfalto")


func test_chuva_molha_asfalto_e_areia() -> void:
	for nome in [&"chuva", &"tempestade"]:
		var w := _clima(nome)
		assert_true(w.palette_map[P.ASPHALT] in [P.WET_ROAD, P.WET_ROAD_SHEEN], "%s: asfalto molhado" % nome)
		assert_true(w.palette_map[P.SAND] in [P.WET_SAND, P.WET_SAND_DARK], "%s: areia molhada" % nome)
		assert_true(w.rain, "%s: chove" % nome)
		assert_false(w.roller != WeatherPreset.Roller.NONE or w.dust or w.heat_haze)
		assert_eq(w.condition, TuningData.Condition.WET, "%s: asfalto molhado no simulador (aderência)" % nome)
	assert_eq(_clima(&"gelo").condition, TuningData.Condition.ICE, "gelo escorrega")
	for nome in [&"arido", &"noite", &"escuro"]:
		assert_eq(_clima(nome).condition, TuningData.Condition.DRY, "%s: seco" % nome)
	assert_true(_clima(&"tempestade").lightning, "tempestade com raios")
	assert_false(_clima(&"chuva").lightning)
	var t := _clima(&"tempestade")
	for ceu in [P.SKY_ZENITH, P.SKY_MID, P.SKY_HAZE]:
		assert_gt(_lum(t.flash_map[ceu]), _lum(t.palette_map[ceu]), "o clarão ilumina o céu")


func test_gelo_cobre_de_neve() -> void:
	var w := _clima(&"gelo")
	assert_true(w.palette_map[P.SAND] in [P.SNOW, P.SNOW_SHADE], "areia vira neve")
	assert_true(w.palette_map[P.ASPHALT] in [P.ICE_ROAD, P.ICE_ROAD_LIGHT], "asfalto congelado")
	assert_true(w.snow)
	assert_false(w.rain or w.heat_haze)


func test_cores_da_paleta_sao_todas_diferentes() -> void:
	# a troca de paleta acha cada cor pelo RGB: duas cores iguais seriam confundidas
	var vistas := {}
	for i in P.count():
		var c := P.color(i)
		var chave := [c.r8, c.g8, c.b8]
		assert_false(vistas.has(chave), "%s repete %s" % [P.NAMES[i], vistas.get(chave, "")])
		vistas[chave] = P.NAMES[i]


func test_noite_acende_janelas_e_postes() -> void:
	for nome in [&"noite", &"escuro"]:
		var w := _clima(nome)
		assert_gt(_lum(w.palette_map[P.WINDOW_WARM]), 0.5, "%s: janelas acesas" % nome)
		assert_gt(_lum(w.palette_map[P.WINDOW_ORANGE]), 0.3, "%s: janelas acesas (laranja)" % nome)
		assert_true(w.lamp_pools, "%s: luz dos postes no chão" % nome)
		assert_gt(_lum(w.lamp_map[P.SAND]), _lum(w.palette_map[P.SAND]), "%s: a luz do poste clareia a areia" % nome)
		assert_lt(_lum(w.lamp_map[P.SAND]), _lum(P.SAND), "%s: mas é luz de poste, não de dia" % nome)
	var dia := _clima(&"arido")
	assert_false(dia.lamp_pools)
	assert_almost_eq(_lum(dia.palette_map[P.WINDOW_WARM]), _lum(P.HAZE_LIGHT), 0.02, "de dia a janela parece a fachada")


func test_rolador_por_clima() -> void:
	assert_eq(_clima(&"arido").roller, WeatherPreset.Roller.TUMBLEWEED, "palha no deserto")
	assert_eq(_clima(&"gelo").roller, WeatherPreset.Roller.SNOW, "tufo de neve no gelo")
	for nome in [&"noite", &"escuro", &"chuva", &"tempestade"]:
		assert_eq(_clima(nome).roller, WeatherPreset.Roller.NONE, nome)


func test_chuva_brilha_e_tem_rajadas() -> void:
	for nome in [&"chuva", &"tempestade"]:
		var w := _clima(nome)
		assert_true(w.wet_glints, "%s: reflexos no asfalto molhado" % nome)
		assert_true(w.wind_gusts, "%s: rajadas de vento" % nome)
	assert_true(_clima(&"gelo").snow_drift, "neve soprada rente ao chão")


func test_tabela_de_consulta_acha_cada_cor_da_paleta() -> void:
	var img := RoadView.palette_lookup().get_image()
	for i in P.count():
		var c := P.RGB5[i]
		var v := roundi(img.get_pixel(c.x + 32 * c.z, c.y).r * 255.0)
		assert_eq(v - 1, i, "%s" % P.NAMES[i])


func test_o_carro_mantem_a_cor_em_todo_clima() -> void:
	var vermelhos := [P.CAR_RED_SHADOW, P.RED_DARK, P.RED, P.CAR_RED_LIGHT, P.CAR_RED_HI]
	var azuis := [P.CAR_BLUE_SHADOW, P.CAR_BLUE_DARK, P.CAR_BLUE, P.CAR_BLUE_LIGHT, P.CAR_BLUE_HI]
	for nome in NOMES:
		var w := _clima(nome)
		assert_eq(w.car_map.size(), P.count(), "%s: mapa do carro completo" % nome)
		assert_true(w.car_map[P.RED] in vermelhos, "%s: o vermelho continua vermelho" % nome)
		assert_true(w.car_map[P.CAR_BLUE] in azuis, "%s: o azul continua azul" % nome)
	assert_eq(_clima(&"noite").car_map[P.RED], P.RED_DARK, "à noite desce um tom")
	assert_eq(_clima(&"arido").car_map[P.RED], P.RED, "de dia, a cor do carro")
	assert_eq(_clima(&"noite").car_map[P.TAIL_LIGHT], P.TAIL_LIGHT, "lanterna acesa à noite")
	assert_eq(_clima(&"chuva").car_map[P.TAIL_LIGHT], P.TAIL_LIGHT, "e na chuva")
	assert_eq(_clima(&"arido").car_map[P.TAIL_LIGHT], P.CAR_RED_LIGHT, "apagada de dia")
	for nome in [&"noite", &"escuro", &"chuva", &"tempestade"]:
		assert_true(_clima(nome).car_lights, "%s: luzes do carro acesas" % nome)
	for nome in [&"arido", &"gelo"]:
		assert_false(_clima(nome).car_lights, "%s: luzes apagadas" % nome)


## O que sai dos pneus (areia, grama, neve) é pintado com o mapa do carro: segue a cor do
## clima (à noite a areia levantada é a areia da noite), mas a placa fica legível.
func test_o_que_sai_dos_pneus_segue_o_clima() -> void:
	for nome in [&"noite", &"escuro", &"chuva", &"tempestade", &"gelo"]:
		var w := _clima(nome)
		for i in [P.SAND_LIGHT, P.SAND_DARK, P.GREEN, P.GREEN_DARK]:
			assert_eq(w.car_map[i], w.palette_map[i], "%s: %s com a cor do clima" % [nome, P.NAMES[i]])
		assert_eq(w.car_map[P.BONE], P.BONE, "%s: placa do carro" % nome)
	var tunel: WeatherPreset = load("res://resources/weather/tunel.tres")
	assert_eq(tunel.car_map[P.SAND_LIGHT], tunel.palette_map[P.SAND_LIGHT], "túnel: areia escura")


## Ticket mundo-vivo/08: farol aceso em pista escura, noite e tempestade (e no túnel);
## de dia, na chuva e no gelo, apagado.
func test_farol_aceso_no_escuro_na_noite_e_na_tempestade() -> void:
	for nome in [&"noite", &"escuro", &"tempestade"]:
		var w := _clima(nome)
		assert_true(w.headlights, "%s: farol aceso" % nome)
		for i in [P.ASPHALT_LIGHT, P.ASPHALT]:
			assert_gt(_lum(w.lit_map[i]), _lum(w.palette_map[i]), "%s: o farol clareia %s" % [nome, P.NAMES[i]])
	for nome in [&"arido", &"chuva", &"gelo"]:
		assert_false(_clima(nome).headlights, "%s: farol apagado" % nome)


func test_lanternas_acesas_no_escuro_na_noite_na_chuva_e_na_tempestade() -> void:
	for nome in [&"noite", &"escuro", &"chuva", &"tempestade"]:
		var w := _clima(nome)
		assert_true(w.car_lights, "%s: lanternas acesas" % nome)
		assert_eq(w.car_map[P.TAIL_LIGHT], P.TAIL_LIGHT, "%s: lente acesa no carro" % nome)
	for nome in [&"arido", &"gelo"]:
		assert_false(_clima(nome).car_lights, "%s: lanternas apagadas" % nome)


func test_tunel_e_escuro_com_farol_e_lanternas_e_sem_chuva() -> void:
	var w: WeatherPreset = load("res://resources/weather/tunel.tres")
	assert_not_null(w, "iluminação do túnel")
	for mapa in [w.palette_map, w.lit_map, w.flash_map, w.lamp_map, w.car_map]:
		assert_eq(mapa.size(), P.count(), "uma cor de destino por cor da paleta")
	assert_true(w.headlights and w.car_lights, "farol e lanternas acesos")
	assert_lt(_lum(w.palette_map[P.ASPHALT_LIGHT]), _lum(P.ASPHALT_LIGHT), "o túnel é escuro")
	assert_gt(_lum(w.lit_map[P.ASPHALT_LIGHT]), _lum(w.palette_map[P.ASPHALT_LIGHT]), "o farol clareia o asfalto")
	assert_false(w.rain or w.snow or w.lightning or w.dust or w.heat_haze, "coberto: sem clima lá dentro")


## Pedido de 2026-11-14: poste sempre aceso onde o farol e as lanternas acendem (noite,
## pista escura, tempestade e túnel): lâmpada acesa e círculo de luz no chão.
func test_postes_acesos_onde_o_farol_acende() -> void:
	var climas: Array[WeatherPreset] = [_clima(&"noite"), _clima(&"escuro"), _clima(&"tempestade"), load("res://resources/weather/tunel.tres")]
	for w in climas:
		assert_true(w.headlights, "%s: farol aceso" % w.display_name)
		assert_true(w.lamp_pools, "%s: luz dos postes no chão" % w.display_name)
		assert_eq(w.palette_map[P.LAMP], P.LAMP, "%s: lâmpada do poste acesa" % w.display_name)
		assert_eq(w.lit_map[P.LAMP], P.LAMP, "%s: acesa também dentro do facho do farol" % w.display_name)
		for i in [P.ASPHALT_LIGHT, P.SAND]:
			assert_gt(_lum(w.lamp_map[i]), _lum(w.palette_map[i]), "%s: a luz do poste clareia %s" % [w.display_name, P.NAMES[i]])


func test_lanternas_no_gelo_de_dia_apagadas_e_a_noite_acesas() -> void:
	# pedido do usuário (2026-11-14): gelo de dia apagadas; gelo à noite e tempestade acesas
	assert_false(_clima(&"gelo").car_lights, "gelo de dia: lanternas apagadas")
	assert_false(_clima(&"gelo").headlights, "gelo de dia: farol apagado")
	var noite: WeatherPreset = load("res://resources/weather/gelo_noite.tres")
	assert_not_null(noite, "existe o gelo à noite")
	assert_true(noite.car_lights, "gelo à noite: lanternas acesas")
	assert_true(noite.headlights, "gelo à noite: farol aceso")
	assert_true(noite.snow and noite.lamp_pools)
	assert_eq(noite.condition, TuningData.Condition.ICE, "continua escorregando")
	assert_true(_clima(&"tempestade").car_lights, "tempestade: lanternas acesas")
	assert_ne(noite.palette_map, _clima(&"gelo").palette_map, "mais escuro que o gelo de dia")
	assert_ne(noite.lit_map, noite.palette_map, "o farol aparece")
