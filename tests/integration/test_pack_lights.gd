extends GutTest
## Ticket 08, luzes do pelotão (pedido do usuário, 2026-11-14): os carros do pelotão
## imitam o carro do jogador na iluminação — halo das lanternas (aceso nos climas com luz,
## forte na freada, sempre), chama do nitro, reflexo do nitro no asfalto (com luz) e o facho
## do farol no chão (nos climas com farol). O nitro não acende as lanternas.

const ROAD_VIEW := preload("res://scenes/road_view.tscn")


func _view() -> RoadView:
	var track := TrackBuilder.new().add_straight(80).build()
	var view: RoadView = add_child_autofree(ROAD_VIEW.instantiate())
	view.setup(track, Vector2i(256, 112))
	return view


func _car(z_m: float, sheet_id: String = "vermelho") -> CarState:
	var car := CarState.new()
	for spec in (load("res://resources/tuning_padrao.tres") as TuningData).cars:
		if spec.id == StringName(sheet_id):
			car.spec = spec
	car.track_z_m = z_m
	return car


func _bind(view: RoadView, cars: Array[CarState]) -> void:
	var sheets: Array[CarSheet] = []
	for c in cars:
		sheets.append(load("res://resources/cars/%s.tres" % c.spec.id))
	view.set_cars(cars, sheets, -1)


func _sprites(view: RoadView) -> int:
	return (view.get_node("CarLayer/Opponents") as RoadsideRenderer).item_count()


func test_de_dia_parado_so_o_carro() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/arido.tres"))
	_bind(view, [_car(20.0)])
	await wait_process_frames(2)
	assert_eq(_sprites(view), 1, "sem halo de dia")


func test_de_dia_freando_acende_o_halo_das_duas_lanternas() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/arido.tres"))
	var car := _car(20.0)
	car.braking = true
	_bind(view, [car])
	await wait_process_frames(2)
	assert_eq(_sprites(view), 3, "carro + 2 halos de freada")
	assert_eq(view.pack_lights(), Vector3i(2, 0, 0), "halos fortes")


func test_a_noite_halo_aceso_e_nitro_com_chama_e_reflexo() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/noite.tres"))
	var car := _car(20.0)  # vermelho: 2 pares de escapes, 2 chamas
	car.nitro_active = true
	_bind(view, [car])
	await wait_process_frames(2)
	# reflexo ×2, carro, halo ×2, chama ×2
	assert_eq(_sprites(view), 7)
	assert_eq(view.pack_lights(), Vector3i(0, 2, 2), "halos fracos (nitro não acende), 2 chamas")


func test_carro_de_um_escape_tem_uma_chama() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/arido.tres"))
	var car := _car(20.0, "azul")
	car.nitro_active = true
	_bind(view, [car])
	await wait_process_frames(2)
	assert_eq(_sprites(view), 2, "carro + 1 chama (de dia sem reflexo)")


func test_farol_do_pelotao_no_chao_nos_climas_com_farol() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/noite.tres"))
	_bind(view, [_car(20.0), _car(35.0), _car(50.0)])
	await wait_process_frames(2)
	var mat := view.get_node("Weather").material as ShaderMaterial
	assert_eq(mat.get_shader_parameter("car_beam_count"), 3, "um facho por carro à frente")
	var ends: PackedVector4Array = mat.get_shader_parameter("car_beam_ends")
	var e := ends[0]
	assert_lt(e.w, e.y, "o facho vai da frente do carro para longe (sobe na tela)")
	view.set_weather(load("res://resources/weather/arido.tres"))
	await wait_process_frames(2)
	assert_eq(mat.get_shader_parameter("car_beam_count"), 0, "de dia, sem farol")


func test_tamanhos_de_longe_dos_efeitos_no_maior_iguais_aos_do_carro_grande() -> void:
	var fx: FarCarEffects = load("res://resources/cars/far_effects.tres")
	var lamp: Image = load("res://assets/sprites/particles/lamp_glow.png").get_image()
	lamp.convert(Image.FORMAT_RGBA8)
	for frame in 2:
		var far := fx.lamp(0, frame == 1).get_image()
		far.convert(Image.FORMAT_RGBA8)
		assert_true(_same_visible(far, lamp.get_region(Rect2i(frame * 21, 0, 21, 11))), "halo %d" % frame)
	var flame: Image = load("res://assets/sprites/particles/nitro_flame.png").get_image()
	flame.convert(Image.FORMAT_RGBA8)
	var f0 := fx.flame(0, false, 0).get_image()
	f0.convert(Image.FORMAT_RGBA8)
	assert_true(_same_visible(f0, flame.get_region(Rect2i(0, 0, 12, 12))), "chama")
	assert_eq(fx.scale_count(), (load("res://resources/cars/vermelho.tres") as CarSheet).far_scales.size(), "um tamanho por tamanho do carro")


## Mesmos pixels visíveis (o importador pode mudar o RGB dos transparentes).
func _same_visible(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if (ca.a > 0.5) != (cb.a > 0.5) or (ca.a > 0.5 and not ca.is_equal_approx(cb)):
				return false
	return true
