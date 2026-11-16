extends GutTest
## Pistas/07g: o refletor do Cristo à noite na cor da campanha do mês (decisões do usuário no
## ticket 07): calendário completo; mês automático (data do computador) ou escolhido
## (--month=N); aceso só onde os postes acendem (noite, escuro, tempestade).

const ESPERADO := {1: "branco", 2: "roxo", 3: "azul_marinho", 4: "azul", 5: "amarelo", 6: "vermelho",
	7: "amarelo", 8: "dourado", 9: "amarelo", 10: "rosa", 11: "azul", 12: "vermelho"}


func test_cor_de_cada_mes() -> void:
	for m: int in ESPERADO:
		assert_eq(MonthLights.color_name(m), ESPERADO[m], "mês %d" % m)


func test_mes_escolhido_vale_mais_que_o_do_computador() -> void:
	assert_eq(MonthLights.resolve(10, 3), 10, "--month=10")
	assert_eq(MonthLights.resolve(0, 9), 9, "sem escolha: o mês real")
	assert_eq(MonthLights.resolve(13, 11), 11, "mês inválido: o real")


func test_tema_do_rio_tem_o_cristo_aceso_em_todas_as_cores() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	for m in range(1, 13):
		var tex: Texture2D = theme.landmark_lights.get(StringName(MonthLights.color_name(m)))
		assert_not_null(tex, "Cristo aceso em %s" % MonthLights.color_name(m))
	var far: BackdropLayer = null
	for b in theme.backdrops:
		if b.landmarks.has(&"cristo"):
			far = b
	assert_true(far.landmark_rows.has(&"cristo"), "linha do pé do Cristo na camada")
	assert_true(TrackCatalog.def(&"las_vegas").theme.landmark_lights.is_empty(), "Las Vegas sem Cristo")


func test_cristo_aceso_tem_a_cor_do_mes_e_o_contorno_da_estatua() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	var rosa: Image = (theme.landmark_lights[&"rosa"] as Texture2D).get_image()
	var azul: Image = (theme.landmark_lights[&"azul"] as Texture2D).get_image()
	var magenta := TopRacerPalette.color(TopRacerPalette.MAGENTA)
	var achou := false
	for y in rosa.get_height():
		for x in rosa.get_width():
			if rosa.get_pixel(x, y).is_equal_approx(Color(magenta.r, magenta.g, magenta.b, 1.0)):
				achou = true
	assert_true(achou, "Outubro Rosa: a estátua em magenta")
	assert_eq(rosa.get_size(), azul.get_size(), "mesmo desenho, outra cor")


## RoadView: Cristo aceso só com luz de poste (noite/escuro/tempestade) e só no Rio.
func _view(track_id: StringName, weather: String) -> RoadView:
	var view: RoadView = add_child_autofree(preload("res://scenes/road_view.tscn").instantiate())
	var def := TrackCatalog.def(track_id)
	view.road_theme = def.theme
	view.setup(def.build(), Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/%s.tres" % weather))
	view.set_month(10)
	return view


func test_aceso_a_noite_apagado_de_dia_tarde_e_chuva() -> void:
	for w in ["noite", "escuro", "tempestade"]:
		assert_true(_view(&"rio", w).landmark_light_visible(), "aceso: %s" % w)
	for w in ["arido", "tarde", "chuva"]:
		assert_false(_view(&"rio", w).landmark_light_visible(), "apagado: %s" % w)
	assert_false(_view(&"las_vegas", "noite").landmark_light_visible(), "Las Vegas não tem Cristo")


## F4 (prévia, pedido do usuário): troca o mês do refletor, 1→2→…→12→1. A escolha entre
## automático e manual vai para o menu da pista (ticket novo).
func test_f4_passa_para_o_proximo_mes() -> void:
	assert_eq(MonthLights.next_month(1), 2)
	assert_eq(MonthLights.next_month(12), 1)
	assert_eq(MonthLights.next_month(0), MonthLights.next_month(MonthLights.today_month()), "do automático vai para o mês seguinte ao real")


func test_nome_do_mes_para_o_aviso() -> void:
	assert_eq(MonthLights.label(10), "OUTUBRO ROSA")
	assert_eq(MonthLights.label(9), "SETEMBRO AMARELO")
	assert_eq(MonthLights.label(3), "MARCO AZUL-MARINHO")
