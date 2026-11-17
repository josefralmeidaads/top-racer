extends GutTest
## Ticket carro-f40/01 (pedido do usuário, 2026-11-17): a F40 desenhada pelo Pixel Engine,
## levada pelo script tools/art/f40_art.gd a todos os estados que um carro do jogo tem.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Car := preload("res://tools/art/car_art.gd")

var sheet: CarSheet


func before_each() -> void:
	sheet = load("res://resources/cars/f40.tres")


func _img(t: Texture2D) -> Image:
	return t.get_image()


func _frame(yaw: int, pitch: int, variant: int, phase: int) -> Image:
	var c := sheet.coords(yaw, pitch, variant, phase)
	return _img(sheet.texture).get_region(Rect2i(c * sheet.frame_size, sheet.frame_size))


func _count(img: Image, index: int) -> int:
	var want := Pal.color(index)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.5 and p.r8 == want.r8 and p.g8 == want.g8 and p.b8 == want.b8:
				n += 1
	return n


func _only_palette(img: Image, what: String) -> void:
	var bad := 0
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0 and (p.a < 1.0 or Pal.index_of(p) < 0):
				bad += 1
	assert_eq(bad, 0, "%s: só cores da paleta, opacas (a troca de paleta dos climas)" % what)


func test_folha_traseira_no_formato_dos_carros_do_jogo() -> void:
	assert_not_null(sheet, "resources/cars/f40.tres")
	assert_eq(sheet.frame_size, Vector2i(88, 44))
	assert_eq(sheet.origin, Vector2(44.0, 41.0))
	assert_eq([sheet.yaw_count, sheet.pitch_count, sheet.variant_count, sheet.phase_count], [5, 3, 4, 3])
	assert_eq(sheet.texture.get_size(), Vector2(88 * 15, 44 * 12))
	assert_true(sheet.paired_exhausts, "4 escapes: chama em pares")


func test_so_cores_da_paleta_em_todas_as_folhas() -> void:
	_only_palette(_img(sheet.texture), "traseira")
	_only_palette(_img(sheet.far_texture), "de longe")
	_only_palette(_img(sheet.top_texture), "de cima")
	_only_palette(_img(sheet.top_shadow), "sombra")


## O que aparece do quadro (a cor dos pixels opacos; transparente = vazio): a importação
## preenche a cor dos transparentes com a dos vizinhos, que muda de quadro para quadro.
func _visible(img: Image) -> PackedColorArray:
	var out := PackedColorArray()
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			out.append(p if p.a > 0.5 else Color(0, 0, 0, 0))
	return out


func test_viradas_da_esquerda_espelham_as_da_direita() -> void:
	for p in 3:
		var right := _frame(4, p, 0, 0)
		right.flip_x()
		assert_true(_visible(_frame(0, p, 0, 0)) == _visible(right), "forte esq. = espelho da forte dir. (inclinação %d)" % p)
		var slight := _frame(3, p, 0, 0)
		slight.flip_x()
		assert_true(_visible(_frame(1, p, 0, 0)) == _visible(slight), "leve esq. = espelho da leve dir. (inclinação %d)" % p)


func test_freio_acende_as_lanternas() -> void:
	for p in 3:
		for y in 5:
			assert_eq(_count(_frame(y, p, 0, 0), Pal.BRAKE_LIGHT), 0, "sem freio: lanterna apagada")
			assert_gt(_count(_frame(y, p, 1, 0), Pal.BRAKE_LIGHT), 6, "freando: lanternas acesas (%d, %d)" % [y, p])


func test_pneu_anda_nas_tres_fases() -> void:
	var a := _frame(2, 1, 0, 0).get_data()
	var b := _frame(2, 1, 0, 1).get_data()
	var c := _frame(2, 1, 0, 2).get_data()
	assert_ne(a, b, "fase 0 ≠ fase 1")
	assert_ne(b, c, "fase 1 ≠ fase 2")
	assert_gt(_count(_frame(2, 1, 0, 0), Pal.TREAD_LINE), 2, "linhas do pneu")


func test_pneu_sujo_tem_terra_so_na_variante_suja() -> void:
	var dirt := func(img: Image) -> int:
		return _count(img, Pal.GREEN) + _count(img, Pal.GREEN_DARK) + _count(img, Pal.BROWN)
	assert_gt(dirt.call(_frame(2, 1, 2, 0)), dirt.call(_frame(2, 1, 0, 0)), "sujo: terra no pneu")
	assert_gt(_count(_frame(2, 1, 3, 0), Pal.BRAKE_LIGHT), 6, "sujo e freando")


func test_pontos_de_referencia_de_cada_quadro() -> void:
	assert_eq(sheet.exhausts.size(), 30, "2 pares de escapes × 15 quadros")
	assert_eq(sheet.lamps.size(), 30)
	assert_eq(sheet.rear_tires.size(), 30)
	assert_eq(sheet.fronts.size(), 15)
	# a lanterna fica sobre a luz acesa do quadro freando
	for p in 3:
		for y in 5:
			var img := _frame(y, p, 1, 0)
			for lamp: Vector2 in sheet.lamps_of(y, p):
				var at := Vector2i((lamp + sheet.origin).round())
				var near := false
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var q := at + Vector2i(dx, dy)
						if Rect2i(Vector2i.ZERO, sheet.frame_size).has_point(q) and Pal.index_of(img.get_pixelv(q)) == Pal.BRAKE_LIGHT:
							near = true
				assert_true(near, "lanterna (%d, %d) em %s" % [y, p, at])
	# os 4 escapes da F40 ficam juntos no meio: uma chama larga só (e um reflexo), centrada; duas
	# chamas largas a ±2 px viravam uma mancha com o reflexo dobrado (code-review, 2026-11-17)
	for p in 3:
		for y in 5:
			var pipes := sheet.exhausts_of(y, p)
			assert_true(pipes[0].is_equal_approx(pipes[1]), "uma chama só (%d, %d)" % [y, p])
			assert_between(pipes[0].y, -14.0, 0.0, "na traseira baixa")
	assert_almost_eq(sheet.exhausts_of(2, 1)[0].x, 0.0, 1.0, "no meio do carro reto")


func test_lanternas_simetricas_no_quadro_reto_e_sem_lanterna_fantasma() -> void:
	# code-review: na descida sobrava um "+" de lanterna no vidro, aceso na freada
	for p in 3:
		var lamps := sheet.lamps_of(2, p)
		assert_almost_eq(lamps[0].y, lamps[1].y, 1.0, "mesma altura (inclinação %d)" % p)
		assert_almost_eq(lamps[0].x + lamps[1].x, 0.0, 1.5, "simétricas (inclinação %d)" % p)
		var img := _frame(2, p, 1, 0)
		var top_half := img.get_region(Rect2i(0, 0, 88, 22))
		assert_eq(_count(top_half, Pal.BRAKE_LIGHT), 0, "nada aceso no vidro (inclinação %d)" % p)


func test_folha_de_longe_nos_15_tamanhos() -> void:
	assert_eq(sheet.far_scales, PackedFloat32Array(Car.FAR_SCALES))
	assert_eq(sheet.far_variants, 2)
	assert_eq(sheet.far_rects.size(), Car.FAR_SCALES.size() * 5 * 2)
	assert_eq(sheet.far_rects[0].size.x, 88, "tamanho 1 = o carro grande")
	var sizes := sheet.far_sizes(2, true)
	assert_eq(sizes.textures.size(), Car.FAR_SCALES.size())
	var brake := _count(sizes.textures[0].get_image(), Pal.BRAKE_LIGHT)
	assert_gt(brake, 0, "de longe também acende o freio")


func test_vista_de_cima_com_os_16_estados_de_pneus() -> void:
	assert_eq(sheet.top_frame_size, Vector2i(60, 40))
	assert_eq(sheet.top_texture.get_size(), Vector2(60 * 16, 40))
	assert_eq(sheet.top_wheels.size(), 4)
	var top := _img(sheet.top_texture)
	var seen := {}
	var solid := func(img: Image) -> int:
		var n := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5:
					n += 1
		return n
	for mask in 16:
		var f := top.get_region(Rect2i(mask * 60, 0, 60, 40))
		seen[_visible(f)] = true
	assert_eq(seen.size(), 16, "cada combinação de pneus tirados é um quadro diferente")
	var full: int = solid.call(top.get_region(Rect2i(0, 0, 60, 40)))
	var bare: int = solid.call(top.get_region(Rect2i(15 * 60, 0, 60, 40)))
	assert_gt(full, bare, "sem os 4 pneus sobra menos carro")
	assert_gt(sheet.top_front.x, 15.0, "frente para a direita")
	for w: Vector2 in sheet.top_wheels:
		assert_true(absf(w.x) < 30.0 and absf(w.y) < 20.0, "roda dentro do quadro: %s" % w)


func test_ficha_f40_igual_a_do_vermelho_e_no_f5() -> void:
	var tuning: TuningData = load("res://resources/tuning_padrao.tres")
	var f40: CarSpec = null
	var red: CarSpec = null
	for c in tuning.cars:
		if c.id == &"f40":
			f40 = c
		if c.id == &"vermelho":
			red = c
	assert_not_null(f40, "ficha f40 no tuning")
	assert_eq(f40.top_speed_kmh, red.top_speed_kmh)
	assert_eq(f40.accel_scale, red.accel_scale)
	assert_eq(f40.fuel_per_s_fast, red.fuel_per_s_fast)
	var seen_f40 := false
	var id := tuning.cars[0].id
	for k in tuning.cars.size():
		id = RaceScene.next_car_id(tuning, id)
		seen_f40 = seen_f40 or id == &"f40"
	assert_true(seen_f40, "o F5 passa pela F40")


func test_corrida_inteira_roda_com_a_f40_jogador_e_pelotao() -> void:
	var race: RaceScene = load("res://scenes/race.tscn").instantiate()
	race.car_id = &"f40"
	add_child_autofree(race)
	await wait_process_frames(3)
	var sim := race.simulator()
	assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).spec.id, &"f40", "o jogador corre de F40")
	var player: PlayerCarView = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	assert_eq(player.sheet.resource_path, "res://resources/cars/f40.tres", "com o desenho da F40")
	var in_pack := 0
	for i in range(2, sim.car_count()):
		if sim.get_car_state(i).spec.id == &"f40":
			in_pack += 1
	assert_gt(in_pack, 0, "e há F40 no pelotão (folha de longe)")
