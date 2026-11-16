extends GutTest
## Pistas 03: chuva com impacto das gotas (respingos em coroa no chão, sem blocos 2×2) e
## spray de água atrás dos pneus do pelotão; a tempestade é mais densa que a chuva.

const FX := preload("res://resources/cars/far_effects.tres")


func _opaque(tex: Texture2D) -> int:
	var img := tex.get_image()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				n += 1
	return n


func test_spray_em_todos_os_tamanhos_do_pelotao() -> void:
	for size in FX.scale_count():
		for phase in 4:
			var t := FX.spray(size, phase)
			assert_gt(t.get_width(), 0, "tamanho %d" % size)
	assert_gt(_opaque(FX.spray(0, 2)), _opaque(FX.spray(0, 0)), "o spray forte tem mais água que o fraco")
	assert_gt(FX.spray(0, 0).get_width(), FX.spray(6, 0).get_width(), "menor de longe")


func test_quando_o_pelotao_levanta_spray() -> void:
	assert_eq(RoadView.spray_frame(false, 200.0, 0), -1, "seco: nada")
	assert_eq(RoadView.spray_frame(true, 10.0, 0), -1, "devagar: nada")
	var light := RoadView.spray_frame(true, 80.0, 0)
	var heavy := RoadView.spray_frame(true, 200.0, 0)
	assert_true(light in [0, 1], "rápido: spray fraco")
	assert_true(heavy in [2, 3], "muito rápido: spray forte")
	assert_ne(RoadView.spray_frame(true, 200.0, 0), RoadView.spray_frame(true, 200.0, 1), "anima")


func test_tempestade_mais_densa_que_a_chuva() -> void:
	var rain: WeatherPreset = load("res://resources/weather/chuva.tres")
	var storm: WeatherPreset = load("res://resources/weather/tempestade.tres")
	assert_eq(rain.rain_density, 1.0)
	assert_gt(storm.rain_density, 1.4)


func test_respingos_em_coroa_sem_ampliar() -> void:
	var sheet: Texture2D = load("res://assets/sprites/particles/splash_near_sheet.png")
	assert_eq(sheet.get_width() % RoadView.SPLASH_FRAMES, 0, "%d quadros lado a lado" % RoadView.SPLASH_FRAMES)
	var fw := sheet.get_width() / RoadView.SPLASH_FRAMES
	assert_gte(fw, 9, "respingo de perto desenhado no tamanho dele (sem escala 2×)")
	var img := sheet.get_image()
	# quadro da coroa: gotas acima do chão (linha de baixo) dos dois lados
	var crown := Rect2i(2 * fw, 0, fw, sheet.get_height())
	var top_left := false
	var top_right := false
	for y in sheet.get_height() - 2:
		for x in fw:
			if img.get_pixel(crown.position.x + x, y).a > 0.0:
				top_left = top_left or x < fw / 2
				top_right = top_right or x > fw / 2
	assert_true(top_left and top_right, "a coroa sobe dos dois lados")


func test_cena_usa_respingos_sem_escala_e_densidade_do_clima() -> void:
	var view: RoadView = load("res://scenes/road_view.tscn").instantiate()
	add_child_autofree(view)
	view.setup(LasVegasTrack.build(), Vector2i(256, 112))
	var storm: WeatherPreset = load("res://resources/weather/tempestade.tres")
	var rain: WeatherPreset = load("res://resources/weather/chuva.tres")
	view.set_weather(rain)
	var splash: CPUParticles2D = view.get_node("Splash")
	var base := splash.amount
	assert_eq(splash.scale_amount_min, 1.0, "sem blocos 2×2")
	view.set_weather(storm)
	assert_gt(splash.amount, base, "tempestade: mais respingos")
	assert_gt(view.get_node("Rain").amount, 0)
