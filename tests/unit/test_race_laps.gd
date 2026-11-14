extends GutTest
## Ticket 09: voltas, cronômetro, posições e fim de corrida no simulador (ADR-0004).
## O grid fica atrás da linha: cruzar a linha na largada não conta volta. A corrida acaba
## quando o jogador completa as voltas (ou, se ele não consegue, depois que o rival
## termina; análise §6).

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0

var tuning: TuningData
var track: TrackData
var events: Array = []


func before_each() -> void:
	tuning = load(TUNING_PATH)
	track = LasVegasTrack.build()
	events = []


func _record(sim: RaceSimulator) -> void:
	sim.lap_completed.connect(func(i: int, lap: int, t: float) -> void: events.append(["volta", i, lap, t]))
	sim.car_finished.connect(func(i: int, place: int, t: float) -> void: events.append(["chegou", i, place, t]))
	sim.race_finished.connect(func() -> void: events.append(["fim"]))


func _drive(sim: RaceSimulator, seconds: float, until_finish: bool = false) -> void:
	var pilot := Autopilot.new(track, tuning)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var t := 0.0
	while t < seconds:
		sim.step(DT, pilot.drive(player))
		t += DT
		if until_finish and sim.is_finished():
			return


func _of_player(kind: String) -> Array:
	return events.filter(func(e: Array) -> bool: return e[0] == kind and (kind == "fim" or e[1] == RaceSimulator.PLAYER_INDEX))


func test_tres_voltas_e_depois_o_fim_da_corrida() -> void:
	var sim := RaceSimulator.new(tuning, 0, track)
	_record(sim)
	_drive(sim, 150.0, true)
	var laps := _of_player("volta")
	assert_eq(laps.size(), track.laps, "lap_completed 3×")
	for k in laps.size():
		assert_eq(laps[k][2], k + 1, "volta %d" % (k + 1))
	var fim := events.find(["fim"])
	assert_gt(fim, events.find(laps[-1]), "race_finished depois da última volta")
	assert_true(sim.is_finished())
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(car.laps_done, 3)
	assert_true(car.finished)
	var soma := 0.0
	for l in laps:
		soma += l[3]
	assert_almost_eq(soma, car.finish_time_s, 0.05, "as voltas somam o tempo de corrida")
	assert_almost_eq(car.best_lap_s, laps.map(func(l: Array) -> float: return l[3]).min(), 0.001, "melhor volta")


func test_largar_atras_da_linha_nao_conta_volta() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 20)
	_record(sim)
	_drive(sim, 8.0)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_gt(player.track_z_m, 0.0, "já cruzou a linha")
	assert_eq(player.laps_done, 0, "a primeira passagem é a largada")
	assert_eq(_of_player("volta").size(), 0)


func test_posicoes_batem_com_a_distancia_percorrida() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 20)
	_drive(sim, 30.0)
	var order := sim.get_standings()
	for k in range(1, order.size()):
		var a := sim.get_car_state(order[k - 1])
		var b := sim.get_car_state(order[k])
		assert_gte(a.track_z_m, b.track_z_m, "%dº à frente do %dº" % [k, k + 1])
	for k in order.size():
		assert_eq(sim.place_of(order[k]), k + 1, "place_of")


func test_quem_chega_primeiro_fica_na_frente() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 20)
	_record(sim)
	_drive(sim, 150.0)
	var chegadas := events.filter(func(e: Array) -> bool: return e[0] == "chegou")
	assert_eq(chegadas.size(), 20, "todos chegaram")
	var order := sim.get_standings()
	for k in chegadas.size():
		assert_eq(chegadas[k][2], k + 1, "ordem de chegada")
		assert_eq(order[k], chegadas[k][1], "a classificação segue a chegada, não a distância")
	for k in range(1, chegadas.size()):
		assert_gte(chegadas[k][3], chegadas[k - 1][3], "tempos em ordem")


func test_cronometro_e_carros_parados_ate_o_go() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 20)
	sim.hold()
	var z := sim.get_car_state(5).track_z_m
	var input := CarInput.new()
	input.accelerate = true
	for k in 120:
		sim.step(DT, input)
	assert_false(sim.is_racing())
	assert_eq(sim.race_time_s(), 0.0, "o cronômetro só corre depois do GO")
	assert_eq(sim.get_car_state(5).track_z_m, z, "a IA espera")
	assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh, 0.0, "o jogador espera")
	sim.go()
	for k in 60:
		sim.step(DT, input)
	assert_true(sim.is_racing())
	assert_almost_eq(sim.race_time_s(), 1.0, 0.02)
	assert_gt(sim.get_car_state(5).track_z_m, z)


func test_sem_combustivel_a_corrida_acaba_depois_que_o_rival_chega() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	_record(sim)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	player.fuel = 50.0
	_drive(sim, 150.0, true)
	assert_eq(player.speed_kmh, 0.0, "pane seca")
	assert_false(player.finished)
	assert_true(sim.is_finished(), "o rival chegou: fim")
	assert_true(sim.get_car_state(RaceSimulator.RIVAL_INDEX).finished)


func test_voltas_restantes() -> void:
	var sim := RaceSimulator.new(tuning, 0, track)
	assert_eq(sim.laps_left(RaceSimulator.PLAYER_INDEX), 3)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	player.track_z_m = track.length_m() - 1.0
	player.speed_kmh = 150.0
	sim.step(DT * 6, CarInput.new())
	assert_eq(sim.laps_left(RaceSimulator.PLAYER_INDEX), 2)
