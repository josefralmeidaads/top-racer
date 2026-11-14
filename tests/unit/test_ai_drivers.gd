extends GutTest
## Ticket 08: pilotos IA e rival no simulador (ADR-0004), sem cena.
## Grid de 20 com o jogador em 20º e o rival em 19º, ao lado dele (como no original: só a
## composição); 19 pilotos com nomes inventados.

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0
const FIELD := 20

var tuning: TuningData
var track: TrackData


func before_each() -> void:
	tuning = load(TUNING_PATH)
	track = LasVegasTrack.build()


func _field() -> RaceSimulator:
	return RaceSimulator.new(tuning, 0, track, FIELD)


func _acelerando() -> CarInput:
	var input := CarInput.new()
	input.accelerate = true
	return input


func test_grid_de_20_com_o_jogador_em_ultimo_e_o_rival_ao_lado() -> void:
	var sim := _field()
	assert_eq(sim.car_count(), FIELD)
	var order := sim.get_standings()
	assert_eq(order.size(), FIELD)
	assert_eq(order[FIELD - 1], RaceSimulator.PLAYER_INDEX, "jogador larga em 20º")
	assert_eq(order[FIELD - 2], RaceSimulator.RIVAL_INDEX, "rival larga em 19º")
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	assert_lt(player.track_z_m, 0.0, "o grid fica atrás da linha de largada")
	assert_lt(player.x, 0.0, "jogador na coluna da esquerda")
	assert_gt(rival.x, 0.0, "rival na coluna da direita, ao lado")
	assert_lt(rival.track_z_m - player.track_z_m, tuning.grid_row_gap_m, "na mesma fila")
	for i in FIELD:
		var car := sim.get_car_state(i)
		assert_true(absf(car.x) < 1.0, "carro %d no asfalto" % i)
		assert_eq(car.fuel, tuning.fuel_tank_units, "tanque cheio")


func test_carros_no_grid_nao_se_sobrepoem() -> void:
	var sim := _field()
	for i in FIELD:
		for j in range(i + 1, FIELD):
			var a := sim.get_car_state(i)
			var b := sim.get_car_state(j)
			var junto := absf(a.track_z_m - b.track_z_m) < tuning.car_length_m and absf(a.x - b.x) < 2.0 * tuning.car_half_width
			assert_false(junto, "carros %d e %d no mesmo lugar" % [i, j])


func test_pilotos_com_nomes_inventados_e_rival_com_outro_carro() -> void:
	var sim := _field()
	var nomes := {}
	for i in FIELD:
		var nome := sim.get_car_state(i).driver_name
		assert_false(nome.is_empty(), "piloto %d tem nome" % i)
		nomes[nome] = true
	assert_eq(nomes.size(), FIELD, "nomes diferentes")
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	assert_ne(rival.spec.id, player.spec.id, "o rival escolhe um carro diferente do seu")
	assert_true(sim.is_ai(RaceSimulator.RIVAL_INDEX))
	assert_false(sim.is_ai(RaceSimulator.PLAYER_INDEX))


func test_a_ia_larga_e_anda_sem_o_jogador() -> void:
	var sim := _field()
	var z0 := sim.get_car_state(5).track_z_m
	for k in 120:
		sim.step(DT, CarInput.new())
	assert_gt(sim.get_car_state(5).track_z_m, z0 + 5.0, "a IA acelera sozinha")
	assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh, 0.0, "o jogador parado fica parado")


func test_em_3_voltas_os_20_terminam_e_a_ordem_muda() -> void:
	var sim := _field()
	var pilot := Autopilot.new(track, tuning)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var finish_m := track.laps * track.length_m()
	var changes := 0
	var last := sim.get_standings()
	var t := 0.0
	var done := false
	while t < 150.0 and not done:
		sim.step(DT, pilot.drive(player))
		t += DT
		var order := sim.get_standings()
		if order != last:
			changes += 1
			last = order
		done = true
		for i in FIELD:
			done = done and sim.get_car_state(i).track_z_m >= finish_m
	for i in FIELD:
		assert_gte(sim.get_car_state(i).track_z_m, finish_m, "carro %d terminou as 3 voltas" % i)
	assert_gte(changes, 5, "a ordem mudou pelo menos 5 vezes")
	gut.p("3 voltas em %.1f s, %d mudanças de ordem" % [t, changes])


func test_ia_com_pouco_combustivel_entra_no_pit() -> void:
	var sim := _field()
	watch_signals(sim)
	var ai := 7
	var car := sim.get_car_state(ai)
	# reta de chegada, antes do pit lane da volta seguinte
	car.track_z_m = 215 * TrackData.SEGMENT_LENGTH_M
	car.x = 0.3
	car.speed_kmh = 180.0
	car.fuel = tuning.fuel_tank_units * tuning.ai_pit_fuel_ratio * 0.5
	var entrou := false
	var nitro := false
	for k in 60 * 12:
		sim.step(DT, CarInput.new())
		nitro = nitro or car.nitro_active
		if car.pit != CarState.Pit.NONE:
			entrou = true
			break
	assert_true(entrou, "a IA entrou no pit")
	assert_false(nitro, "indo para o pit não queima nitro")
	assert_signal_emitted_with_parameters(sim, "pit_entered", [ai])


func test_ia_com_combustivel_nao_entra_no_pit() -> void:
	var sim := _field()
	var car := sim.get_car_state(7)
	car.track_z_m = 215 * TrackData.SEGMENT_LENGTH_M
	car.x = 0.3
	car.speed_kmh = 180.0
	for k in 60 * 12:
		sim.step(DT, CarInput.new())
		assert_eq(car.pit, CarState.Pit.NONE)


func test_ia_reabastece_e_volta_para_a_pista() -> void:
	var sim := _field()
	var car := sim.get_car_state(7)
	car.track_z_m = 215 * TrackData.SEGMENT_LENGTH_M
	car.x = 0.3
	car.speed_kmh = 180.0
	car.fuel = 1000.0
	var saiu := false
	var foi := false
	for k in 60 * 30:
		sim.step(DT, CarInput.new())
		foi = foi or car.pit != CarState.Pit.NONE
		if foi and car.pit == CarState.Pit.NONE:
			saiu = true
			break
	assert_true(saiu, "entrou e saiu do pit")
	assert_eq(car.fuel, tuning.fuel_tank_units, "tanque cheio")
	for k in 120:
		sim.step(DT, CarInput.new())
	assert_false(car.offroad, "volta a correr no asfalto")


func test_batida_entre_carros_tira_velocidade_e_empurra_para_os_lados() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	watch_signals(sim)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	sim.set_ai(RaceSimulator.RIVAL_INDEX, false)
	player.track_z_m = 300.0
	player.x = -0.05
	player.speed_kmh = 157.0
	rival.track_z_m = 302.0
	rival.x = 0.05
	rival.speed_kmh = 60.0
	sim.step(DT, CarInput.new())
	assert_signal_emitted_with_parameters(sim, "collision", [RaceSimulator.PLAYER_INDEX, &"car"], 0)
	assert_signal_emitted_with_parameters(sim, "collision", [RaceSimulator.RIVAL_INDEX, &"car"], 1)
	# análise §6: 157 → 66 km/h
	assert_almost_eq(player.speed_kmh, 157.0 * tuning.car_hit_speed_factor, 3.0, "quem bate perde velocidade")
	assert_almost_eq(tuning.car_hit_speed_factor, 66.0 / 157.0, 0.02)
	assert_lt(player.push, 0.0, "o de trás vai para a esquerda")
	assert_gt(rival.push, 0.0, "o da frente vai para a direita")
	assert_lt(player.track_z_m, rival.track_z_m, "não atravessa o outro")
	for k in 60:
		sim.step(DT, CarInput.new())
	assert_eq(player.push, 0.0, "o empurrão se desfaz em ~0,7 s")


func test_carros_lado_a_lado_nao_batem() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	watch_signals(sim)
	sim.set_ai(RaceSimulator.RIVAL_INDEX, false)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	player.track_z_m = 300.0
	player.x = -0.4
	player.speed_kmh = 150.0
	rival.track_z_m = 300.5
	rival.x = 0.4
	rival.speed_kmh = 140.0
	sim.step(DT, CarInput.new())
	assert_signal_not_emitted(sim, "collision")


func test_ia_desvia_de_quem_esta_a_frente_na_mesma_linha() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	# o jogador, lento, na linha do rival, 25 m à frente numa reta
	player.track_z_m = 70 * TrackData.SEGMENT_LENGTH_M + 25.0
	player.x = rival.x
	player.speed_kmh = 60.0
	rival.track_z_m = 70 * TrackData.SEGMENT_LENGTH_M
	rival.speed_kmh = 170.0
	watch_signals(sim)
	var hold := CarInput.new()
	hold.accelerate = true
	var passou := false
	for k in 60 * 4:
		player.speed_kmh = 60.0
		sim.step(DT, hold)
		if rival.track_z_m > player.track_z_m + tuning.car_length_m:
			passou = true
			break
	assert_true(passou, "o rival passou o carro lento")
	assert_signal_not_emitted(sim, "collision", "passou sem bater")


func test_rival_tem_ritmo_melhor_que_a_ia() -> void:
	var sim := _field()
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	for i in range(2, FIELD):
		assert_gt(rival.pace, sim.get_car_state(i).pace, "rival mais rápido que o piloto %d" % i)


func test_rubber_band_leve_do_rival() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	var base := tuning.rival_pace
	player.track_z_m = 900.0
	rival.track_z_m = 300.0
	sim.step(DT, CarInput.new())
	assert_gt(rival.pace, base, "atrás do jogador: acelera um pouco")
	assert_lte(rival.pace, base + tuning.rival_band_max + 1e-4, "leve")
	player.track_z_m = 300.0
	rival.track_z_m = 900.0
	sim.step(DT, CarInput.new())
	assert_lt(rival.pace, base, "muito à frente: alivia")
	assert_gte(rival.pace, base - tuning.rival_band_max - 1e-4, "leve")


func test_ia_usa_nitro_em_reta() -> void:
	var sim := _field()
	var car := sim.get_car_state(9)
	# reta oposta + morro: ~60 segmentos sem curva
	car.track_z_m = 70 * TrackData.SEGMENT_LENGTH_M
	car.x = 0.0
	car.speed_kmh = 200.0
	var usou := false
	for k in 60 * 4:
		sim.step(DT, CarInput.new())
		usou = usou or car.nitro_active
	assert_true(usou, "queimou nitro na reta")
	assert_lt(car.nitros_left, tuning.nitro_count)


func test_simulador_e_deterministico() -> void:
	var a := _field()
	var b := _field()
	for k in 600:
		a.step(DT, CarInput.new())
		b.step(DT, CarInput.new())
	for i in FIELD:
		assert_eq(a.get_car_state(i).track_z_m, b.get_car_state(i).track_z_m, "carro %d" % i)
		assert_eq(a.get_car_state(i).x, b.get_car_state(i).x)


func test_sozinho_continua_como_antes() -> void:
	var sim := RaceSimulator.new(tuning, 0, track)
	assert_eq(sim.car_count(), 1)
	assert_eq(sim.get_car_state(0).track_z_m, 0.0, "sem grid: larga na linha")
	assert_eq(sim.get_car_state(0).x, 0.0)


# --- dificuldade: câmbio do rival (pedido do usuário, 2026-11-14) ------------------------
# No original o rival usa câmbio MANUAL; aqui depende da dificuldade (TuningData).

func _com_dificuldade(d: TuningData.Difficulty) -> RaceSimulator:
	var t: TuningData = tuning.duplicate()
	t.difficulty = d
	tuning = t
	return RaceSimulator.new(t, 0, track, FIELD)


func test_cambio_do_rival_depende_da_dificuldade() -> void:
	var base := tuning
	for d in [TuningData.Difficulty.FACIL, TuningData.Difficulty.NORMAL, TuningData.Difficulty.DIFICIL]:
		tuning = base
		var sim := _com_dificuldade(d)
		assert_eq(sim.get_car_state(RaceSimulator.RIVAL_INDEX).gearbox, tuning.rival_gearbox[d], "dificuldade %d" % d)
		assert_eq(sim.get_car_state(5).gearbox, CarState.Gearbox.AUTO, "os outros pilotos usam AUTO")
		assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).gearbox, CarState.Gearbox.AUTO, "o jogador escolhe o dele")
	assert_eq(base.rival_gearbox[TuningData.Difficulty.FACIL], CarState.Gearbox.AUTO)
	assert_eq(base.rival_gearbox[TuningData.Difficulty.NORMAL], CarState.Gearbox.MANUAL, "como o original")


func test_rival_no_manual_sobe_as_5_marchas_e_reduz_depois_de_frear() -> void:
	var sim := _com_dificuldade(TuningData.Difficulty.NORMAL)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	assert_eq(rival.gearbox, CarState.Gearbox.MANUAL)
	# sozinho numa reta longa, longe do pelotão
	rival.track_z_m = 70 * TrackData.SEGMENT_LENGTH_M
	rival.x = 0.0
	for i in range(2, FIELD):
		sim.get_car_state(i).track_z_m += 600.0
	var max_gear := 1
	for k in 60 * 9:
		sim.step(DT, CarInput.new())
		max_gear = maxi(max_gear, rival.gear)
	assert_eq(max_gear, 5, "subiu até a 5ª")
	assert_gt(rival.speed_kmh, 180.0, "embalou")
	# batida: velocidade lá embaixo numa marcha alta -> reduz
	rival.speed_kmh = 50.0
	for k in 30:
		sim.step(DT, CarInput.new())
	assert_lte(rival.gear, 2, "reduziu para sair de baixo")
