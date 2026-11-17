extends GutTest
## Batidas entre carros (pedido do usuário, 2026-11-17): a batida só acontece quando os
## carros se encostam de verdade na tela — de lado (lado a lado) ou de frente/traseira (bem
## em cima) —, e quem bate perde velocidade na medida da batida: um toque leve tira pouco,
## uma batida forte por trás deixa o carro na velocidade do da frente (análise §6: 157 → 66).
## Vale para o jogador, o rival e os pilotos IA (todos passam pelo mesmo simulador).

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0
const Z := 300.0

var tuning: TuningData
var track: TrackData


func before_each() -> void:
	tuning = load(TUNING_PATH)
	track = LasVegasTrack.build()


## Dois carros parados no lugar: `rear` atrás (jogador) e `front` à frente (rival, sem IA).
func _pair(dz: float, dx: float, rear_kmh: float, front_kmh: float) -> RaceSimulator:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	sim.set_ai(RaceSimulator.RIVAL_INDEX, false)
	var rear := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var front := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	rear.track_z_m = Z
	rear.x = -dx / 2.0
	rear.speed_kmh = rear_kmh
	front.track_z_m = Z + dz
	front.x = dx / 2.0
	front.speed_kmh = front_kmh
	watch_signals(sim)
	return sim


func _rear(sim: RaceSimulator) -> CarState:
	return sim.get_car_state(RaceSimulator.PLAYER_INDEX)


func _front(sim: RaceSimulator) -> CarState:
	return sim.get_car_state(RaceSimulator.RIVAL_INDEX)


## Quanto o de trás anda num passo (para pôr o carro a um passo de encostar).
func _step_m(kmh: float) -> float:
	return kmh * RaceSimulator.KMH_TO_MS * DT


func test_comprimento_da_batida_e_o_da_tela() -> void:
	# medido na tela (256×112): o pé do carro da frente chega ao teto do nosso a ~2 m
	# (eixo a eixo); a 4 m ainda sobra um vão de asfalto de ~12 px entre os dois
	assert_between(tuning.car_length_m, 1.8, 2.4)


func test_carro_a_3_m_a_frente_ainda_nao_bate() -> void:
	var sim := _pair(3.0, 0.0, 200.0, 120.0)
	sim.step(DT, CarInput.new())
	assert_signal_not_emitted(sim, "collision", "ainda há asfalto entre os dois")
	assert_almost_eq(_rear(sim).speed_kmh, 200.0, 1.0)


func test_toque_leve_por_tras_tira_pouca_velocidade() -> void:
	# o caso do vídeo: 45 km/h encostando num carro a 43 km/h caía para 19
	var sim := _pair(tuning.car_length_m + _step_m(2.0) * 0.5, 0.0, 45.0, 43.0)
	sim.step(DT, CarInput.new())
	assert_signal_emitted(sim, "collision", "encostou")
	assert_gt(_rear(sim).speed_kmh, 41.0, "toque leve: perde só a diferença")


func test_batida_forte_por_tras_fica_perto_da_velocidade_do_da_frente() -> void:
	# análise §6: 157 → 66 batendo num carro bem mais lento
	var sim := _pair(tuning.car_length_m - 0.1, 0.0, 157.0, 60.0)
	sim.step(DT, CarInput.new())
	assert_signal_emitted_with_parameters(sim, "collision", [RaceSimulator.PLAYER_INDEX, &"car"], 0)
	assert_signal_emitted_with_parameters(sim, "collision", [RaceSimulator.RIVAL_INDEX, &"car"], 1)
	assert_almost_eq(_rear(sim).speed_kmh, 66.0, 4.0)
	assert_gte(_front(sim).speed_kmh, 59.0, "o da frente não perde")


func test_batida_por_tras_nao_atravessa_o_carro_da_frente() -> void:
	var sim := _pair(tuning.car_length_m - 0.3, 0.0, 200.0, 80.0)
	sim.step(DT, CarInput.new())
	assert_lte(_front(sim).track_z_m - _rear(sim).track_z_m, tuning.car_length_m + 0.01)
	assert_gte(_front(sim).track_z_m - _rear(sim).track_z_m, tuning.car_length_m - 0.01, "fica encostado, não por dentro")


func test_passar_de_fininho_pelo_lado_nao_bate() -> void:
	# ultrapassando rente: as laterais quase se tocam, mas não se tocam
	var gap := 2.0 * tuning.car_half_width + 0.02
	for dz in [0.0, 0.8, 1.5]:
		var sim := _pair(dz, gap, 200.0, 150.0)
		sim.step(DT, CarInput.new())
		assert_signal_not_emitted(sim, "collision", "fininho a %.1f m" % dz)
		assert_almost_eq(_rear(sim).speed_kmh, 200.0, 1.0)


func test_lado_a_lado_encostando_empurra_para_os_lados_e_perde_pouco() -> void:
	var sim := _pair(0.3, 2.0 * tuning.car_half_width - 0.02, 150.0, 148.0)
	sim.step(DT, CarInput.new())
	assert_signal_emitted(sim, "collision", "as laterais se tocaram")
	assert_lt(_rear(sim).push, 0.0, "o da esquerda vai para a esquerda")
	assert_gt(_front(sim).push, 0.0, "o da direita vai para a direita")
	assert_gt(_rear(sim).speed_kmh, 150.0 * 0.9, "de lado não freia como uma batida por trás")
	assert_gt(_front(sim).speed_kmh, 148.0 * 0.9)


func test_lado_a_lado_mesmo_sem_ser_mais_rapido_bate() -> void:
	# de lado, quem vem de trás não precisa estar mais rápido
	var sim := _pair(0.5, 2.0 * tuning.car_half_width - 0.03, 140.0, 160.0)
	sim.step(DT, CarInput.new())
	assert_signal_emitted(sim, "collision")


func test_empurrao_de_toque_leve_e_menor_que_o_de_batida_forte() -> void:
	var leve := _pair(tuning.car_length_m - 0.05, 0.1, 150.0, 145.0)
	leve.step(DT, CarInput.new())
	var forte := _pair(tuning.car_length_m - 0.05, 0.1, 220.0, 100.0)
	forte.step(DT, CarInput.new())
	assert_lt(absf(_rear(leve).push), absf(_rear(forte).push))


func test_quem_bate_atras_de_mim_perde_e_eu_nao() -> void:
	# o rival (atrás, mais rápido) bate na traseira do jogador
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	sim.set_ai(RaceSimulator.RIVAL_INDEX, false)
	var me := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	me.track_z_m = Z + tuning.car_length_m - 0.1
	me.x = 0.0
	me.speed_kmh = 100.0
	rival.track_z_m = Z
	rival.x = 0.0
	rival.speed_kmh = 180.0
	watch_signals(sim)
	sim.step(DT, CarInput.new())
	assert_signal_emitted(sim, "collision")
	assert_gte(me.speed_kmh, 99.0, "quem leva a batida por trás não perde")
	assert_lt(rival.speed_kmh, 120.0, "quem bate perde")


func test_pilotos_ia_batem_entre_si_pela_mesma_regra() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 4)
	for i in 4:
		sim.set_ai(i, false)
		var c := sim.get_car_state(i)
		c.track_z_m = Z + 50.0 * i
		c.x = -0.9 + 0.6 * (i % 4)
		c.speed_kmh = 0.0
	var a := sim.get_car_state(2)
	var b := sim.get_car_state(3)
	a.track_z_m = Z + 500.0
	a.x = 0.0
	a.speed_kmh = 150.0
	b.track_z_m = a.track_z_m + tuning.car_length_m - 0.1
	b.x = 0.0
	b.speed_kmh = 146.0
	watch_signals(sim)
	sim.step(DT, CarInput.new())
	assert_signal_emitted_with_parameters(sim, "collision", [2, &"car"], 0)
	assert_gt(a.speed_kmh, 140.0, "toque leve entre pilotos IA também tira pouco")



func _driver_numa_reta(line_x: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var driver := AiDriver.new(track, tuning, rng)
	driver.line_x = line_x
	driver.noise_amp = 0.0
	var car := CarState.new()
	car.spec = tuning.cars[0]
	car.fuel = tuning.fuel_tank_units
	car.track_z_m = 70 * TrackData.SEGMENT_LENGTH_M
	car.x = -0.2
	car.speed_kmh = 150.0
	return [driver, car]


func test_ia_nao_fecha_quem_esta_ao_lado() -> void:
	# o piloto IA quer ir para a direita (linha dele), mas há um carro lado a lado ali:
	# segura a linha (não esterça para cima dele) até o outro passar
	var livre: Array = _driver_numa_reta(0.8)
	var sem_ninguem: float = (livre[0] as AiDriver).drive(livre[1], null, INF, 30.0).steer
	assert_gt(sem_ninguem, 0.2, "sem ninguém ao lado, vai para a linha dele")
	var ocupado: Array = _driver_numa_reta(0.8)
	var vizinho := (ocupado[1] as CarState).x + 2.0 * tuning.car_half_width + 0.06
	(ocupado[0] as AiDriver).alongside = Vector2(NAN, vizinho)
	var steer: float = (ocupado[0] as AiDriver).drive(ocupado[1], null, INF, 30.0).steer
	assert_lt(steer, 0.1, "com um carro ao lado, não fecha a porta")


func test_simulador_avisa_a_ia_de_quem_esta_ao_lado() -> void:
	var sim := RaceSimulator.new(tuning, 0, track, 2)
	var me := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var ia := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	ia.track_z_m = Z
	ia.x = -0.2
	me.track_z_m = Z - 0.8
	me.x = 0.25
	var lados: Vector2 = sim.alongside_of(RaceSimulator.RIVAL_INDEX)
	assert_true(is_nan(lados.x), "ninguém à esquerda")
	assert_almost_eq(lados.y, 0.25, 0.001, "o jogador à direita, lado a lado")
	me.track_z_m = Z - 6.0
	assert_true(is_nan(sim.alongside_of(RaceSimulator.RIVAL_INDEX).y), "6 m atrás não está ao lado")


func test_logo_depois_de_uma_batida_nao_atravessa_o_outro() -> void:
	# o jogador bate, fica uns instantes sem bater de novo (empurrão), mas não pode passar
	# por dentro do carro da frente nesse tempo
	var sim := _pair(tuning.car_length_m - 0.05, 0.0, 200.0, 100.0)
	var hold := CarInput.new()
	hold.accelerate = true
	for k in 30:
		sim.step(DT, hold)
		_front(sim).speed_kmh = 100.0
		var dz := _front(sim).track_z_m - _rear(sim).track_z_m
		var dx := absf(_front(sim).x - _rear(sim).x)
		assert_false(dz < tuning.car_length_m - 0.05 and dx < 2.0 * tuning.car_half_width - 0.02, "por dentro do outro no passo %d (dz=%.2f dx=%.2f)" % [k, dz, dx])


func test_lado_a_lado_nao_ficam_um_dentro_do_outro() -> void:
	var sim := _pair(0.3, 2.0 * tuning.car_half_width - 0.03, 150.0, 150.0)
	sim.step(DT, CarInput.new())
	assert_gte(absf(_front(sim).x - _rear(sim).x), 2.0 * tuning.car_half_width - 0.001, "separados pela lateral")


func test_encostado_atras_nao_treme_a_cada_passo() -> void:
	# empurrando o da frente (acelerando colado), a batida conta uma vez, não a cada passo
	var sim := _pair(tuning.car_length_m - 0.05, 0.0, 160.0, 100.0)
	var hold := CarInput.new()
	hold.accelerate = true
	for k in 20:
		sim.step(DT, hold)
		_front(sim).speed_kmh = 100.0
	assert_signal_emit_count(sim, "collision", 2, "uma batida (dois carros)")


func test_batida_forte_na_quina_traseira_conta_como_batida_por_tras() -> void:
	# achado do code-review: com 140 km/h de diferença o carro entra ~0,65 m num passo; batendo
	# na quina (de lado o bastante), a conta só pelas frações chamava isso de "de lado" (−3%)
	var sim := _pair(tuning.car_length_m + 0.25, 0.30, 240.0, 100.0)
	sim.step(DT, CarInput.new())
	assert_signal_emitted(sim, "collision")
	assert_lt(_rear(sim).speed_kmh, 120.0, "bateu por trás: fica perto da velocidade do da frente")
	assert_lte(_front(sim).track_z_m - _rear(sim).track_z_m, tuning.car_length_m + 0.01, "não passa por dentro")
	assert_gte(_front(sim).track_z_m - _rear(sim).track_z_m, tuning.car_length_m - 0.01)
