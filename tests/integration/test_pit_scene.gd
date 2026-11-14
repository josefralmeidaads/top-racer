extends GutTest
## Ticket 07: cena de pit vista de cima (só lê o CarState; quem dirige é o simulador).

const PIT_SCENE := preload("res://scenes/pit_scene.tscn")
const TUNING_PATH := "res://resources/tuning_padrao.tres"

var tuning: TuningData


func before_each() -> void:
	tuning = load(TUNING_PATH)


func _folha(id: String) -> CarSheet:
	return load("res://resources/cars/%s.tres" % id)


func _clima(nome: String) -> WeatherPreset:
	return load("res://resources/weather/%s.tres" % nome)


func _carro(pit: CarState.Pit, velocidade_kmh: float, combustivel: float) -> CarState:
	var carro := CarState.new()
	carro.spec = tuning.cars[0]
	carro.pit = pit
	carro.speed_kmh = velocidade_kmh
	carro.fuel = combustivel
	return carro


func test_o_carro_chega_deslizando_para_na_marca_e_sai_para_a_direita() -> void:
	var entrando_rapido := PitScene.car_offset_m(_carro(CarState.Pit.ENTERING, 150.0, 0.0), tuning)
	var entrando_devagar := PitScene.car_offset_m(_carro(CarState.Pit.ENTERING, 40.0, 0.0), tuning)
	assert_lt(entrando_rapido, entrando_devagar, "mais rápido = mais longe da marca")
	assert_lt(entrando_devagar, 0.0, "antes da marca")
	assert_eq(PitScene.car_offset_m(_carro(CarState.Pit.REFUELING, 0.0, 0.0), tuning), 0.0, "na marca")
	assert_gt(PitScene.car_offset_m(_carro(CarState.Pit.LEAVING, 80.0, 0.0), tuning), 0.0, "depois da marca")


func test_carro_na_tela_e_a_camera_segue_na_saida() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, 20000.0)
	pit.bind(carro, tuning, _folha("azul"), _clima("arido"))
	await wait_process_frames(1)
	var sprite: Sprite2D = pit.get_node("CarLayer/Car")
	assert_eq(sprite.texture, _folha("azul").top_texture, "o carro visto de cima é o do jogador")
	assert_almost_eq(sprite.global_position.x, pit.stop_x, 1.0, "parado na marca")
	carro.pit = CarState.Pit.LEAVING
	carro.speed_kmh = 150.0
	await wait_process_frames(1)
	assert_lte(sprite.global_position.x, pit.follow_x + 1.0, "a câmera acompanha o carro saindo")
	assert_gt(sprite.position.x, pit.stop_x + 100.0, "ele andou")


func test_medidor_de_combustivel_segue_o_tanque_e_avermelha_na_reserva() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, tuning.fuel_tank_units * 0.2)
	pit.bind(carro, tuning, _folha("vermelho"), _clima("arido"))
	await wait_process_frames(1)
	var medidor: TextureProgressBar = pit.get_node("FuelGauge")
	assert_almost_eq(medidor.value, 20.0, 0.5)
	assert_eq(medidor.texture_progress, pit.reserve_fill, "vermelho abaixo de 25%")
	carro.fuel = tuning.fuel_tank_units
	await wait_process_frames(1)
	assert_almost_eq(medidor.value, 100.0, 0.01)
	assert_eq(medidor.texture_progress, pit.fuel_fill)


func test_equipe_espera_na_calcada_e_trabalha_com_o_carro_parado() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.ENTERING, 120.0, 20000.0)
	pit.bind(carro, tuning, _folha("vermelho"), _clima("arido"))
	await wait_process_frames(1)
	var meia := float(_folha("vermelho").top_frame_size.y) / 2.0
	for n in ["RearLeft", "RearRight", "FrontLeft", "FrontRight", "Fueler", "NitroCrew"]:
		assert_gt(absf(pit.get_node("CarLayer/Crew/" + n).position.y - pit.lane_y), meia, "%s espera fora da faixa do carro" % n)
	carro.pit = CarState.Pit.REFUELING
	carro.speed_kmh = 0.0
	pit.work_s = 0.9
	await wait_process_frames(1)
	var sprite: Sprite2D = pit.get_node("CarLayer/Car")
	assert_eq(sprite.frame & 1, 1, "o pneu de baixo de trás saiu do carro")
	assert_true(pit.get_node("CarLayer/Items/TireOldRR").visible, "o pneu velho saiu")
	assert_lt(pit.get_node("CarLayer/Crew/Fueler").position.y, pit.lane_y + 38.0, "o frentista foi até o carro")
	pit.work_s = 3.5
	await wait_process_frames(1)
	assert_eq(sprite.frame, 0, "pneus novos montados")
	assert_gt(pit.hose_swell(), 1.2, "combustível correndo na mangueira")


func test_na_saida_a_equipe_volta_e_o_bico_sai() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.LEAVING, 20.0, tuning.fuel_tank_units)
	pit.bind(carro, tuning, _folha("azul"), _clima("arido"))
	pit.work_s = 6.0
	pit.leave_s = 2.0
	await wait_process_frames(1)
	assert_lte(pit.hose_swell(), 1.0, "sem fluxo")
	var meia := float(_folha("azul").top_frame_size.y) / 2.0
	for n in ["RearLeft", "RearRight", "FrontLeft", "FrontRight", "Fueler", "NitroCrew"]:
		assert_gt(absf(pit.get_node("CarLayer/Crew/" + n).position.y - pit.lane_y), meia, "%s fora da faixa na saída" % n)


func test_equipe_e_sombra_acompanham_a_camera() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.LEAVING, 150.0, 20000.0)
	pit.bind(carro, tuning, _folha("roxo"), _clima("arido"))
	await wait_process_frames(1)
	var sombra: Sprite2D = pit.get_node("World/Shadow")
	assert_eq(sombra.texture, _folha("roxo").top_shadow, "a sombra é a silhueta do carro")
	var sprite: Sprite2D = pit.get_node("CarLayer/Car")
	assert_eq(sombra.position, sprite.position + pit.shadow_offset, "a sombra segue o carro")
	assert_eq(pit.get_node("CarLayer").position, pit.get_node("World").position, "a equipe rola com o chão")


func test_mesa_mostra_as_garrafas_cheias_e_as_vazias() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.ENTERING, 120.0, 20000.0)
	carro.nitro_refills_left = 1
	carro.nitros_left = 0
	pit.bind(carro, tuning, _folha("vermelho"), _clima("arido"))
	await wait_process_frames(1)
	assert_eq(pit.get_node("CarLayer/TableBottles").get_child_count(), tuning.nitro_refills, "um lugar por garrafa da corrida")
	assert_eq(pit.slot_state(0), -1, "a última cheia vai com o mecânico")
	assert_eq(pit.slot_state(1), 0, "a já usada fica vazia na mesa")
	var cheio := _carro(CarState.Pit.ENTERING, 120.0, 20000.0)
	cheio.nitro_refills_left = 2
	cheio.nitros_left = tuning.nitro_count
	var pit2: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	pit2.bind(cheio, tuning, _folha("vermelho"), _clima("arido"))
	await wait_process_frames(1)
	assert_eq([pit2.slot_state(0), pit2.slot_state(1)], [1, 1], "nitro cheio: ninguém troca, as duas cheias ficam")


func test_clima_noite_acende_os_postes_e_o_farol() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, 20000.0)
	pit.bind(carro, tuning, _folha("branco"), _clima("noite"))
	await wait_process_frames(1)
	var mat := (pit.get_node("WeatherRect") as ColorRect).material as ShaderMaterial
	assert_true(mat.get_shader_parameter("lamp_pools"), "postes do box acesos")
	assert_true(mat.get_shader_parameter("headlights"), "farol aceso")
	assert_true(((pit.get_node("CarLayer") as Node2D).material as ShaderMaterial).get_shader_parameter("active"))
	pit.set_weather(_clima("arido"))
	assert_false(mat.get_shader_parameter("lamp_pools"), "de dia apagados")


func test_chuva_tem_gotas_e_neve_tem_flocos_marcas_e_cravos() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, 20000.0)
	pit.bind(carro, tuning, _folha("roxo"), _clima("chuva"))
	await wait_process_frames(1)
	var chuva: PitPrecipitation = pit.get_node("Precipitation")
	assert_eq(chuva.kind, PitPrecipitation.Kind.RAIN)
	pit.set_weather(_clima("tempestade"))
	assert_eq(chuva.kind, PitPrecipitation.Kind.STORM)
	pit.set_weather(_clima("gelo"))
	await wait_process_frames(1)
	assert_eq(chuva.kind, PitPrecipitation.Kind.SNOW)
	assert_true(pit.get_node("World/Tracks").visible, "marcas de pneu na neve")
	assert_eq((pit.get_node("CarLayer/Items/TireNewRL") as Sprite2D).texture, pit.tire_studs, "pneu com cravos")
	assert_gt((pit.get_node("World/Tracks") as PitTracks).end_x, 0.0)


func test_tanque_do_box_esvazia_conforme_o_carro_enche() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.ENTERING, 120.0, 5000.0)
	pit.bind(carro, tuning, _folha("vermelho"), _clima("arido"))
	await wait_process_frames(1)
	assert_almost_eq(pit.rig_level(), 1.0, 0.001, "tanque do box cheio na chegada")
	carro.pit = CarState.Pit.REFUELING
	carro.fuel = 5000.0 + tuning.fuel_tank_units * 0.5
	await wait_process_frames(1)
	assert_almost_eq(pit.rig_level(), 0.5, 0.01, "metade de um tanque passou para o carro")
	var nivel: Sprite2D = pit.get_node("CarLayer/FuelRig/Level")
	var cheio_h: float = pit.rig_level_px
	assert_almost_eq(nivel.region_rect.size.y, roundf(cheio_h * 0.5), 1.0, "o visor mostra o nível")


func test_mangueira_engrossa_com_o_combustivel_passando() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, 10000.0)
	pit.bind(carro, tuning, _folha("azul"), _clima("arido"))
	pit.work_s = 0.2
	await wait_process_frames(1)
	assert_lte(pit.hose_swell(), 1.0, "bico ainda não encaixado: mangueira mole e fina")
	pit.work_s = 3.0
	await wait_process_frames(1)
	assert_gt(pit.hose_swell(), 1.2, "combustível passando: a mangueira estufa em pulsos")
	carro.fuel = tuning.fuel_tank_units
	carro.pit = CarState.Pit.LEAVING
	await wait_process_frames(1)
	assert_lte(pit.hose_swell(), 1.0, "sem fluxo, volta ao normal")
