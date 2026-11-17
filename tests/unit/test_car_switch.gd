extends GutTest
## Pedido do usuário (2026-11-17): uma tecla para trocar o carro da corrida. F5 (`car_next`,
## criada pelo jogo como o F4) recomeça a corrida com o próximo carro, na mesma pista, no
## mesmo clima e no mesmo mês do refletor.

const RACE_SCENE := preload("res://scenes/race.tscn")


func after_each() -> void:
	RaceScene.clear_pending()


func test_acao_do_f5_existe_depois_de_iniciar() -> void:
	RaceScene.ensure_car_action()
	assert_true(InputMap.has_action(RaceScene.CAR_NEXT_ACTION))
	var tem_f5 := false
	for e in InputMap.action_get_events(RaceScene.CAR_NEXT_ACTION):
		tem_f5 = tem_f5 or (e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_F5)
	assert_true(tem_f5, "F5")


func test_f5_passa_para_o_proximo_carro_e_volta_ao_primeiro() -> void:
	var tuning: TuningData = load("res://resources/tuning_padrao.tres")
	var ids: Array[StringName] = []
	for c in tuning.cars:
		ids.append(c.id)
	for i in ids.size():
		assert_eq(RaceScene.next_car_id(tuning, ids[i]), ids[(i + 1) % ids.size()])
	assert_eq(RaceScene.next_car_id(tuning, &"nao_existe"), ids[(tuning.reference_car_index + 1) % ids.size()])


func test_a_corrida_nova_usa_o_carro_o_clima_e_a_pista_escolhidos() -> void:
	RaceScene.queue_restart(&"rio", &"azul", 2, 10)
	var race: RaceScene = RACE_SCENE.instantiate()
	add_child_autofree(race)
	await wait_process_frames(1)
	var car := race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(car.spec.id, &"azul", "o carro escolhido")
	assert_eq(race.track_id, &"rio", "a mesma pista")
	assert_eq(race._weather_index, 2, "o mesmo clima")
	assert_eq(race._month, 10, "o mesmo mês")
	var player: PlayerCarView = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	assert_eq(player.sheet.resource_path.get_file().get_basename(), "azul", "desenha o carro escolhido")


func test_o_pedido_vale_so_para_a_proxima_corrida() -> void:
	RaceScene.queue_restart(&"rio", &"azul", 2, 10)
	var a: RaceScene = RACE_SCENE.instantiate()
	add_child_autofree(a)
	await wait_process_frames(1)
	var b: RaceScene = RACE_SCENE.instantiate()
	add_child_autofree(b)
	await wait_process_frames(1)
	assert_eq(b.simulator().get_car_state(RaceSimulator.PLAYER_INDEX).spec.id, b.tuning.cars[b.tuning.reference_car_index].id, "depois volta ao padrão")


func test_f5_mostra_o_nome_do_carro() -> void:
	RaceScene.queue_restart(&"las_vegas", &"roxo", 0, 0, true)
	var race: RaceScene = RACE_SCENE.instantiate()
	add_child_autofree(race)
	await wait_process_frames(1)
	var label: Label = race.get_node("%WeatherLabel")
	assert_true(label.visible)
	assert_string_contains(label.text, "ROXO")
