extends GutTest
## Ticket 08, ordem de desenho (pedido do usuário, 2026-11-14): no original, carros e
## objetos de beira se cobrem pela distância (emulador: um carro mais perto cobre a placa
## atrás dele; uma placa mais perto cobre a lateral de um carro mais longe). Aqui o pelotão
## fica na camada do carro (cores do carro no clima) e cada carro é recortado pelos objetos
## de beira que estão mais perto da câmera e na frente dele.

const ROAD_VIEW := preload("res://scenes/road_view.tscn")
const W := 256
const H := 112


func _straight_with_board_at(segment: int) -> TrackData:
	var track := TrackBuilder.new().add_straight(80).add_object(segment, &"billboard_cola", 0.0).build()
	return track


func _view(track: TrackData) -> RoadView:
	var view: RoadView = add_child_autofree(ROAD_VIEW.instantiate())
	view.setup(track, Vector2i(W, H))
	return view


func _car_at(z_m: float, x: float = 0.0) -> CarState:
	var car := CarState.new()
	car.spec = load("res://resources/tuning_padrao.tres").cars[0]
	car.track_z_m = z_m
	car.x = x
	return car


func _opponents(view: RoadView) -> RoadsideRenderer:
	return view.get_node("CarLayer/Opponents")


func test_carro_atras_do_outdoor_e_recortado_por_ele() -> void:
	var track := _straight_with_board_at(4)
	var view := _view(track)
	var cars: Array[CarState] = [_car_at(8 * TrackData.SEGMENT_LENGTH_M)]
	var sheets: Array[CarSheet] = [load("res://resources/cars/vermelho.tres")]
	view.set_cars(cars, sheets, -1)
	await wait_process_frames(2)
	assert_eq(view.cars_drawn(), 1)
	assert_eq(_opponents(view).masked_count(), 1, "o outdoor mais perto cobre o carro")


func test_carro_na_frente_do_outdoor_nao_e_recortado() -> void:
	var track := _straight_with_board_at(10)
	var view := _view(track)
	var cars: Array[CarState] = [_car_at(5 * TrackData.SEGMENT_LENGTH_M)]
	var sheets: Array[CarSheet] = [load("res://resources/cars/vermelho.tres")]
	view.set_cars(cars, sheets, -1)
	await wait_process_frames(2)
	assert_eq(view.cars_drawn(), 1)
	assert_eq(_opponents(view).masked_count(), 0, "o carro mais perto fica por cima (camada do carro)")


func test_carro_ao_lado_do_objeto_sem_sobrepor_nao_e_recortado() -> void:
	var track := TrackBuilder.new().add_straight(80).add_object(4, &"cactus", 3.0).build()
	var view := _view(track)
	var cars: Array[CarState] = [_car_at(8 * TrackData.SEGMENT_LENGTH_M, -0.5)]
	var sheets: Array[CarSheet] = [load("res://resources/cars/vermelho.tres")]
	view.set_cars(cars, sheets, -1)
	await wait_process_frames(2)
	assert_eq(_opponents(view).masked_count(), 0)


func test_recorte_apaga_so_os_pixels_cobertos_pelo_objeto() -> void:
	# carro 6×4 opaco na tela em (10, 10); objeto 4×4 em (13, 8) com a coluna da esquerda
	# transparente: só as colunas 14 e 15 da tela (x 4 e 5 do carro) somem, nas linhas 10–11
	var car := Image.create_empty(6, 4, false, Image.FORMAT_RGBA8)
	car.fill(Color.RED)
	var obj := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	obj.fill(Color.GREEN)
	for y in 4:
		obj.set_pixel(0, y, Color(0, 0, 0, 0))
	var n := RoadsideRenderer.mask_image(car, Rect2i(10, 10, 6, 4), obj, Rect2i(13, 8, 4, 4), Rect2(0, 0, 4, 4))
	assert_eq(n, 4, "4 pixels do carro cobertos")
	for y in 4:
		for x in 6:
			var covered := x >= 4 and y <= 1
			assert_eq(car.get_pixel(x, y).a > 0.5, not covered, "pixel %d,%d" % [x, y])


func test_recorte_respeita_a_escala_do_objeto() -> void:
	# objeto 2×2 desenhado a 2× (4×4 na tela); o texel (1, 0) é transparente
	var car := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	car.fill(Color.RED)
	var obj := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	obj.fill(Color.GREEN)
	obj.set_pixel(1, 0, Color(0, 0, 0, 0))
	RoadsideRenderer.mask_image(car, Rect2i(0, 0, 4, 4), obj, Rect2i(0, 0, 4, 4), Rect2(0, 0, 2, 2))
	assert_true(car.get_pixel(3, 0).a > 0.5, "texel transparente não recorta")
	assert_true(car.get_pixel(2, 1).a > 0.5)
	assert_false(car.get_pixel(0, 0).a > 0.5, "texel opaco recorta")
	assert_false(car.get_pixel(3, 3).a > 0.5)


func test_objeto_que_so_encosta_na_margem_transparente_nao_conta() -> void:
	var car := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	car.set_pixel(0, 0, Color.RED)
	var obj := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	obj.fill(Color.GREEN)
	assert_eq(RoadsideRenderer.mask_image(car, Rect2i(0, 0, 4, 4), obj, Rect2i(2, 2, 2, 2), Rect2(0, 0, 2, 2)), 0)
