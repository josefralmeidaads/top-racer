extends GutTest
## Ticket 07: cena de pit vista de cima (só lê o CarState; quem dirige é o simulador).

const PIT_SCENE := preload("res://scenes/pit_scene.tscn")
const TUNING_PATH := "res://resources/tuning_padrao.tres"

var tuning: TuningData


func before_each() -> void:
	tuning = load(TUNING_PATH)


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
	pit.bind(carro, tuning, &"azul")
	await wait_process_frames(1)
	var sprite: Sprite2D = pit.get_node("World/Car")
	assert_eq(sprite.texture.resource_path, "res://assets/sprites/pit/car_top_azul.png", "a cor do carro")
	assert_almost_eq(sprite.global_position.x, pit.stop_x, 1.0, "parado na marca")
	carro.pit = CarState.Pit.LEAVING
	carro.speed_kmh = 150.0
	await wait_process_frames(1)
	assert_lte(sprite.global_position.x, pit.follow_x + 1.0, "a câmera acompanha o carro saindo")
	assert_gt(sprite.position.x, pit.stop_x + 100.0, "ele andou")


func test_medidor_de_combustivel_segue_o_tanque_e_avermelha_na_reserva() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.REFUELING, 0.0, tuning.fuel_tank_units * 0.2)
	pit.bind(carro, tuning, &"vermelho")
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
	pit.bind(carro, tuning, &"vermelho")
	await wait_process_frames(1)
	var calcada_y := pit.lane_y + 38.0
	for n in ["RearCrew", "FrontCrew", "Fueler", "NitroCrew"]:
		assert_gte(pit.get_node("World/Crew/" + n).position.y, calcada_y, "%s espera fora da faixa" % n)
	carro.pit = CarState.Pit.REFUELING
	carro.speed_kmh = 0.0
	pit.work_s = 1.3
	await wait_process_frames(1)
	var sprite: Sprite2D = pit.get_node("World/Car")
	assert_eq(sprite.frame & 1, 1, "o pneu de baixo de trás saiu do carro")
	assert_true(pit.get_node("World/Crew/TireOldRear").visible, "na mão do mecânico")
	assert_lt(pit.get_node("World/Crew/Fueler").position.y, calcada_y, "o frentista foi até o carro")
	pit.work_s = 3.5
	await wait_process_frames(1)
	assert_eq(sprite.frame, 0, "pneus novos montados")
	assert_true(pit.get_node("World/Crew/FuelPulse").visible, "combustível correndo na mangueira")


func test_na_saida_a_equipe_volta_e_o_bico_sai() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.LEAVING, 20.0, tuning.fuel_tank_units)
	pit.bind(carro, tuning, &"azul")
	pit.work_s = 6.0
	pit.leave_s = 2.0
	await wait_process_frames(1)
	assert_false(pit.get_node("World/Crew/FuelPulse").visible)
	for n in ["RearCrew", "FrontCrew", "Fueler", "NitroCrew"]:
		assert_gte(pit.get_node("World/Crew/" + n).position.y, pit.lane_y + 38.0, "%s voltou para a calçada" % n)


func test_equipe_e_sombra_acompanham_a_camera() -> void:
	var pit: PitScene = add_child_autofree(PIT_SCENE.instantiate())
	var carro := _carro(CarState.Pit.LEAVING, 150.0, 20000.0)
	pit.bind(carro, tuning, &"roxo")
	await wait_process_frames(1)
	var sombra: Sprite2D = pit.get_node("World/Shadow")
	var sprite: Sprite2D = pit.get_node("World/Car")
	assert_eq(sombra.position, sprite.position + pit.shadow_offset, "a sombra segue o carro")
	assert_eq(pit.get_node("World/Crew").get_parent(), pit.get_node("World"), "a equipe rola com o chão")
