extends GutTest
## Seam 1 (ADR-0004): simulador de corrida puro, sem cena.
## Os alvos abaixo são a telemetria de referência (análise §5, ADR-0003), mantidos
## aqui de propósito, separados do TuningData: o teste confere o tuning contra a
## medição, então mudar um alvo de design é mudar o TuningData e esta tabela juntos.

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0

## 0–100 km/h medido com câmbio AUTO, por carro, e tolerância relativa.
const ALVOS_0_100_S := [["vermelho", 2.98], ["branco", 2.03], ["roxo", 2.72], ["azul", 2.17]]
const TOLERANCIA_0_100 := 0.15
## Trocas do AUTO (iguais nos 4 carros) e tolerância absoluta em km/h.
const ALVOS_TROCAS_KMH: Array[float] = [40.0, 77.0, 96.0, 130.0]
const TOLERANCIA_TROCA_KMH := 5.0
const CARROS := ["vermelho", "branco", "roxo", "azul"]

var tuning: TuningData


func before_each() -> void:
	tuning = load(TUNING_PATH)


func test_cada_carro_faz_0_a_100_no_tempo_medido(p = use_parameters(ALVOS_0_100_S)) -> void:
	var sim := _simulador_com(p[0])
	if sim == null:
		return
	var input := _acelerando()
	var tempo := 0.0
	while sim.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh < 100.0 and tempo < 10.0:
		sim.step(DT, input)
		tempo += DT
	assert_almost_eq(tempo, p[1], p[1] * TOLERANCIA_0_100, "0-100 km/h do carro %s" % p[0])


func test_cambio_auto_troca_em_40_77_96_130_km_h(p = use_parameters(CARROS)) -> void:
	var sim := _simulador_com(p)
	if sim == null:
		return
	var input := _acelerando()
	var trocas: Array[float] = []
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var marcha := carro.gear
	var tempo := 0.0
	while trocas.size() < ALVOS_TROCAS_KMH.size() and tempo < 30.0:
		sim.step(DT, input)
		tempo += DT
		if carro.gear != marcha:
			trocas.append(carro.speed_kmh)
			marcha = carro.gear
	assert_eq(trocas.size(), ALVOS_TROCAS_KMH.size(), "o AUTO do %s deve subir 4 vezes (5 marchas)" % p)
	for i in mini(trocas.size(), ALVOS_TROCAS_KMH.size()):
		assert_almost_eq(trocas[i], ALVOS_TROCAS_KMH[i], TOLERANCIA_TROCA_KMH, "%s: troca %d→%d" % [p, i + 1, i + 2])


func test_passo_fixo_de_60_hz_nao_depende_do_dt_da_tela() -> void:
	var em_um_passo := _simulador_de_referencia()
	var em_quadros := _simulador_de_referencia()
	var em_meios := _simulador_de_referencia()
	var input := _acelerando()
	em_um_passo.step(2.0, input)
	for i in 120:
		em_quadros.step(DT, input)
	for i in 240:
		em_meios.step(DT / 2.0, input)
	var esperado := em_quadros.get_car_state(RaceSimulator.PLAYER_INDEX)
	for sim: RaceSimulator in [em_um_passo, em_meios]:
		var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		assert_almost_eq(carro.speed_kmh, esperado.speed_kmh, 0.001)
		assert_eq(carro.gear, esperado.gear)
		assert_almost_eq(carro.track_z_m, esperado.track_z_m, 0.001)


func test_carro_parado_sem_acelerar_nao_anda() -> void:
	var sim := _simulador_de_referencia()
	sim.step(1.0, CarInput.new())
	assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh, 0.0)
	assert_eq(sim.get_car_state(RaceSimulator.PLAYER_INDEX).track_z_m, 0.0)


func test_acelerando_o_carro_avanca_na_pista_reta() -> void:
	var sim := _simulador_de_referencia()
	sim.step(5.0, _acelerando())
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	# 5 s acelerando da imobilidade: andou mais que 0 e menos que a velocidade final por 5 s.
	assert_gt(carro.track_z_m, 0.0)
	assert_lt(carro.track_z_m, carro.speed_kmh * RaceSimulator.KMH_TO_MS * 5.0)


func _acelerando() -> CarInput:
	var input := CarInput.new()
	input.accelerate = true
	return input


func _simulador_de_referencia() -> RaceSimulator:
	return RaceSimulator.new(tuning, tuning.reference_car_index)


func _indice(id: String) -> int:
	for i in tuning.cars.size():
		if tuning.cars[i].id == StringName(id):
			return i
	return -1


## Simulador com o carro `id` como jogador; falha o teste e devolve null se o carro não existir.
func _simulador_com(id: String) -> RaceSimulator:
	for i in tuning.cars.size():
		if tuning.cars[i].id == StringName(id):
			return RaceSimulator.new(tuning, i)
	fail_test("carro %s não existe no TuningData" % id)
	return null


# --- ticket 04: direção, freio, centrífuga, fora da pista, colisão ----------------------

## Teto fora da pista (análise §6): ~66 km/h.
const TETO_FORA_KMH := 66.0


func test_esterçar_move_o_carro_para_o_lado() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(200))
	_dirigir(sim, 4.0, 1.0, 0.0)
	var x0 := sim.get_car_state(RaceSimulator.PLAYER_INDEX).x
	_dirigir(sim, 0.4, 1.0, 1.0)
	assert_gt(sim.get_car_state(RaceSimulator.PLAYER_INDEX).x, x0 + 0.1, "direita = x maior")
	var x1 := sim.get_car_state(RaceSimulator.PLAYER_INDEX).x
	_dirigir(sim, 0.4, 1.0, -1.0)
	assert_lt(sim.get_car_state(RaceSimulator.PLAYER_INDEX).x, x1 - 0.1, "esquerda = x menor")


func test_freio_para_o_carro_mais_rapido_que_soltar_o_acelerador() -> void:
	var freando := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(400))
	var soltando := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(400))
	for sim: RaceSimulator in [freando, soltando]:
		_dirigir(sim, 6.0, 1.0, 0.0)
	var freio := CarInput.new()
	freio.brake = true
	freando.step(1.0, freio)
	soltando.step(1.0, CarInput.new())
	var v_freio := freando.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh
	var v_solto := soltando.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh
	assert_lt(v_solto, 140.0, "sem acelerar, o carro perde velocidade")
	assert_lt(v_freio, v_solto - 40.0, "o freio tira bem mais")
	freando.step(3.0, freio)
	assert_eq(freando.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh, 0.0, "e para (sem dar ré)")


func test_em_curva_sem_esterçar_acima_de_150_o_carro_sai_da_pista() -> void:
	var track := TrackBuilder.new().add_straight(100).add_curve(8, 14, 8, 2.0).add_straight(40).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var input := _acelerando()
	var max_x := 0.0
	var v_na_curva := 0.0
	while carro.track_z_m < 100 * TrackData.SEGMENT_LENGTH_M + 40 * 5.0:
		sim.step(DT, input)
		if v_na_curva == 0.0 and carro.track_z_m >= 100 * TrackData.SEGMENT_LENGTH_M:
			v_na_curva = carro.speed_kmh
		max_x = maxf(max_x, absf(carro.x))
	assert_gt(v_na_curva, 150.0, "entrou na curva acima de 150 km/h")
	assert_gt(max_x, 1.0, "a centrífuga levou o carro para fora (|x| > 1)")
	assert_lt(carro.x, 0.0, "curva à direita empurra para fora, à esquerda")


func test_esterçando_o_carro_segura_a_curva_mais_fechada_de_las_vegas_a_220() -> void:
	var track := TrackBuilder.new().add_straight(160).add_curve(8, 16, 8, 2.5).add_straight(10).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	var pior := 0.0
	while carro.track_z_m < track.length_m() - 20.0:
		sim.step(DT, piloto.drive(carro))
		if carro.track_z_m > 160 * TrackData.SEGMENT_LENGTH_M:
			pior = maxf(pior, absf(carro.x))
	assert_gt(carro.speed_kmh, 200.0)
	assert_lt(pior, 1.0, "esterçando dá para fazer a curva sem sair da pista")


func test_fora_da_pista_a_velocidade_converge_para_66() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(600))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_dirigir(sim, 8.0, 1.0, 0.0)
	assert_gt(carro.speed_kmh, 150.0, "chegou rápido")
	while carro.x > -1.8:
		sim.step(DT, _acelerando_e(-1.0))
	assert_true(carro.offroad, "na areia")
	_dirigir(sim, 4.0, 1.0, 0.0)
	assert_almost_eq(carro.speed_kmh, TETO_FORA_KMH, 5.0, "de cima: cai para ~66")
	var parado := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(600))
	while parado.get_car_state(0).x > -1.8:
		parado.step(DT, _acelerando_e(-1.0))
	_dirigir(parado, 10.0, 1.0, 0.0)
	assert_almost_eq(parado.get_car_state(0).speed_kmh, TETO_FORA_KMH, 5.0, "de baixo: não passa de ~66")


func test_o_pit_lane_nao_conta_como_fora_da_pista() -> void:
	var track := TrackBuilder.new().add_straight(120).mark_pit(0, 119).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	while carro.x < 1.0 + tuning.pit_lane_width * 0.5:
		sim.step(DT, _acelerando_e(1.0))
	assert_false(carro.offroad, "na faixa do pit, à direita do asfalto")


func test_bater_num_cacto_tira_velocidade_e_empurra_de_lado_por_07_s() -> void:
	var track := TrackBuilder.new().add_straight(160).add_object(120, RoadsideObject.CACTUS, -1.4).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var batidas: Array = []
	sim.collision.connect(func(i: int, kind: StringName) -> void: batidas.append([i, kind]))
	var antes := 0.0
	while batidas.is_empty() and carro.track_z_m < 150 * TrackData.SEGMENT_LENGTH_M:
		antes = carro.speed_kmh
		# vai para a linha do cacto e segue reto
		var steer := clampf((-1.4 - carro.x) * 4.0, -1.0, 1.0)
		sim.step(DT, _acelerando_e(steer))
	assert_eq(batidas.size(), 1, "bateu uma vez")
	if batidas.is_empty():
		return
	assert_eq(batidas[0], [RaceSimulator.PLAYER_INDEX, RoadsideObject.CACTUS])
	assert_almost_eq(carro.speed_kmh, antes * tuning.object_hit_speed_factor, 1.0, "perde velocidade na batida")
	# empurrão: o carro anda de lado sozinho até parar, em ~0,7 s
	var x := carro.x
	var tempo := 0.0
	var parado_em := -1.0
	while tempo < 2.0:
		sim.step(DT, _acelerando())
		tempo += DT
		if parado_em < 0.0 and absf(carro.x - x) < 1e-5:
			parado_em = tempo
		x = carro.x
	assert_gt(carro.x, -1.4, "empurrado para longe do cacto (para dentro)")
	assert_almost_eq(parado_em, 0.7, 0.1, "o empurrão some em ~0,7 s")


func test_arbusto_nao_e_obstaculo() -> void:
	var track := TrackBuilder.new().add_straight(60).add_object(30, RoadsideObject.BUSH, -1.4).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var batidas := [0]
	sim.collision.connect(func(_i: int, _k: StringName) -> void: batidas[0] += 1)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	while carro.track_z_m < 40 * TrackData.SEGMENT_LENGTH_M:
		sim.step(DT, _acelerando_e(clampf((-1.4 - carro.x) * 4.0, -1.0, 1.0)))
	assert_eq(batidas[0], 0)


# --- câmbio MANUAL ------------------------------------------------------------------------

func test_manual_nao_troca_sozinho_e_limita_a_velocidade_pela_marcha() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	sim.set_gearbox(RaceSimulator.PLAYER_INDEX, CarState.Gearbox.MANUAL)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_dirigir(sim, 6.0, 1.0, 0.0)
	assert_eq(carro.gear, 1, "sem trocar, fica na 1ª")
	assert_almost_eq(carro.speed_kmh, tuning.manual_gear_top(1, carro.spec), 1.0, "no limite da 1ª da ficha")
	assert_almost_eq(carro.rpm, 1.0, 0.02, "rotação no máximo")


func test_manual_sobe_e_desce_marcha_pelos_botoes() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	sim.set_gearbox(RaceSimulator.PLAYER_INDEX, CarState.Gearbox.MANUAL)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var sobe := _acelerando()
	sobe.gear_up = true
	sim.step(0.5, sobe)
	assert_eq(carro.gear, 2, "segurar o botão troca uma vez só")
	sim.step(DT, _acelerando())
	sim.step(DT, sobe)
	assert_eq(carro.gear, 3, "soltou e apertou de novo: troca de novo")
	var desce := _acelerando()
	desce.gear_down = true
	sim.step(DT, _acelerando())
	sim.step(DT, desce)
	assert_eq(carro.gear, 2)


func test_reduzir_em_alta_segura_o_carro_no_limite_da_marcha() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	_dirigir(sim, 8.0, 1.0, 0.0)
	sim.set_gearbox(RaceSimulator.PLAYER_INDEX, CarState.Gearbox.MANUAL)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var desce := _acelerando()
	desce.gear_down = true
	for i in 3:
		sim.step(DT, desce)
		sim.step(DT, _acelerando())
	assert_eq(carro.gear, 2)
	sim.step(3.0, _acelerando())
	assert_almost_eq(carro.speed_kmh, tuning.manual_gear_top(2, carro.spec), 2.0, "o motor segura no limite da 2ª")


# --- condição da pista (clima) ------------------------------------------------------------

func test_no_gelo_a_centrifuga_leva_mais_longe_e_o_freio_rende_menos() -> void:
	var track := TrackBuilder.new().add_straight(100).add_curve(8, 14, 8, 2.0).add_straight(40).build()
	var resultados := {}
	for cond: TuningData.Condition in [TuningData.Condition.DRY, TuningData.Condition.WET, TuningData.Condition.ICE]:
		var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
		sim.set_condition(cond)
		var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		while carro.track_z_m < 100 * TrackData.SEGMENT_LENGTH_M + 14 * 5.0:
			sim.step(DT, _acelerando())
		var x := absf(carro.x)
		var freio := CarInput.new()
		freio.brake = true
		var v0 := carro.speed_kmh
		sim.step(1.0, freio)
		resultados[cond] = [x, v0 - carro.speed_kmh]
	var seco: Array = resultados[TuningData.Condition.DRY]
	var molhado: Array = resultados[TuningData.Condition.WET]
	var gelo: Array = resultados[TuningData.Condition.ICE]
	assert_gt(molhado[0], seco[0], "molhado escorrega mais que seco")
	assert_gt(gelo[0], molhado[0], "gelo escorrega mais que molhado")
	assert_lt(gelo[1], seco[1], "no gelo o freio tira menos velocidade em 1 s")


# --- pneus: fumaça e água (o que a cena desenha sai daqui) ---------------------------------

func test_pneu_canta_na_arrancada_e_para_depois() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(400))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(0.1, _acelerando())
	assert_true(carro.tire_squeal, "arrancada com tudo")
	sim.step(3.0, _acelerando())
	assert_false(carro.tire_squeal, "em velocidade, reto, não canta")


func test_pneu_canta_esterçando_forte_contra_a_centrifuga() -> void:
	var track := TrackBuilder.new().add_straight(120).add_curve(8, 30, 8, 2.5).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	var cantou := false
	while carro.track_z_m < track.length_m() - 30.0:
		sim.step(DT, piloto.drive(carro))
		if carro.track_z_m > 128 * TrackData.SEGMENT_LENGTH_M and carro.tire_squeal:
			cantou = true
	assert_true(cantou, "curva fechada em alta: G forte, pneu canta")


# --- piloto automático (base da IA do ticket 08 e do smoke da cena) ----------------------

func test_piloto_automatico_completa_uma_volta_de_las_vegas_sem_sair_da_pista() -> void:
	var track := LasVegasTrack.build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	var tempo := 0.0
	var saiu := false
	while carro.track_z_m < track.length_m() and tempo < 60.0:
		sim.step(DT, piloto.drive(carro))
		tempo += DT
		saiu = saiu or carro.offroad
	assert_gt(carro.track_z_m, track.length_m(), "completou a volta")
	assert_false(saiu, "sem sair da pista")
	assert_lt(tempo, 35.0, "num tempo de corrida (1,2 km)")
	assert_lt(carro.nitros_left, tuning.nitro_count, "usou nitro numa reta")


func test_piloto_automatico_freia_antes_de_curva_fechada_demais() -> void:
	var track := TrackBuilder.new().add_straight(200).add_curve(6, 20, 6, 3.5).add_straight(20).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	var freou := false
	var saiu := false
	while carro.track_z_m < track.length_m() - 30.0:
		var input := piloto.drive(carro)
		freou = freou or input.brake
		sim.step(DT, input)
		saiu = saiu or carro.offroad
	assert_true(freou, "freou antes da curva")
	assert_false(saiu, "e fez a curva sem sair")


func _reta(segmentos: int) -> TrackData:
	return TrackBuilder.new().add_straight(segmentos).build()


func _acelerando_e(steer: float) -> CarInput:
	var input := _acelerando()
	input.steer = steer
	return input


## Dirige `segundos` com o acelerador (`acel` 0 ou 1) e o volante em `steer`.
func _dirigir(sim: RaceSimulator, segundos: float, acel: float, steer: float) -> void:
	var input := CarInput.new()
	input.accelerate = acel > 0.0
	input.steer = steer
	sim.step(segundos, input)


# --- ticket 06: nitro ------------------------------------------------------------------

func test_nitro_de_68_chega_a_200_em_ate_2_5_s() -> void:
	# análise §6: do mesmo ponto (68 km/h), com nitro chega a 215 em ~2,3 s
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	while carro.speed_kmh < 68.0:
		sim.step(DT, _acelerando())
	var nitro := _acelerando()
	nitro.nitro = true
	sim.step(DT, nitro)
	assert_true(carro.nitro_active, "nitro aceso")
	var tempo := DT
	while carro.speed_kmh < 200.0 and tempo < 5.0:
		sim.step(DT, _acelerando())
		tempo += DT
	assert_lte(tempo, 2.5, "68 -> 200 km/h com nitro")
	assert_eq(carro.nitros_left, tuning.nitro_count - 1)


func test_sem_nitro_do_mesmo_ponto_fica_bem_abaixo() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	while carro.speed_kmh < 68.0:
		sim.step(DT, _acelerando())
	sim.step(2.3, _acelerando())
	assert_lt(carro.speed_kmh, 150.0, "sem nitro, ~120 km/h no original")


func test_tres_nitros_por_corrida_e_o_quarto_nao_faz_nada() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(4000))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(carro.nitros_left, 3)
	var nitro := _acelerando()
	nitro.nitro = true
	for i in 3:
		sim.step(DT, nitro)
		sim.step(4.0, _acelerando())
		assert_false(carro.nitro_active, "o nitro acaba sozinho")
	assert_eq(carro.nitros_left, 0)
	var v := carro.speed_kmh
	sim.step(DT, nitro)
	assert_false(carro.nitro_active, "4º acionamento: nada")
	assert_lte(carro.speed_kmh, v + 1.0)


func test_segurar_o_botao_gasta_um_nitro_so() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(4000))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var nitro := _acelerando()
	nitro.nitro = true
	sim.step(6.0, nitro)
	assert_eq(carro.nitros_left, 2)


func test_nitro_canta_pneu_na_saida() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, _reta(800))
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(4.0, _acelerando())
	assert_false(carro.tire_squeal)
	var nitro := _acelerando()
	nitro.nitro = true
	sim.step(DT, nitro)
	sim.step(0.2, _acelerando())
	assert_true(carro.tire_squeal, "a força do nitro faz o pneu cantar")


# --- fichas dos 4 carros (análise §5): cada um com a sua mecânica -----------------------

func test_cada_carro_faz_68_a_200_com_nitro_em_ate_2_5_s(p = use_parameters(CARROS)) -> void:
	var sim := _simulador_com(p)
	if sim == null:
		return
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	while carro.speed_kmh < 68.0:
		sim.step(DT, _acelerando())
	var nitro := _acelerando()
	nitro.nitro = true
	sim.step(DT, nitro)
	var tempo := DT
	while carro.speed_kmh < 200.0 and tempo < 5.0:
		sim.step(DT, _acelerando())
		tempo += DT
	assert_lte(tempo, 2.5, "%s: 68 -> 200 com nitro" % p)


func test_aderencia_alta_segura_mais_a_curva_que_a_baixa() -> void:
	# ficha: branco aderência alta, vermelho baixa; mesma curva, mesma velocidade
	var track := TrackBuilder.new().add_straight(150).add_curve(8, 14, 8, 2.0).add_straight(40).build()
	var desvio := {}
	for id in ["branco", "vermelho"]:
		var sim := RaceSimulator.new(tuning, _indice(id), track)
		var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		var input := _acelerando()
		while carro.track_z_m < 150 * TrackData.SEGMENT_LENGTH_M:
			input.accelerate = carro.speed_kmh < 180.0
			sim.step(DT, input)
		var x0 := carro.x
		while carro.track_z_m < 164 * TrackData.SEGMENT_LENGTH_M:
			input.accelerate = carro.speed_kmh < 180.0
			sim.step(DT, input)
		desvio[id] = absf(carro.x - x0)
	assert_lt(desvio["branco"], desvio["vermelho"] * 0.92, "o branco escorrega menos")


func test_marchas_do_manual_sao_de_cada_carro() -> void:
	var limites := {}
	for id in CARROS:
		var sim := _simulador_com(id)
		sim.set_gearbox(RaceSimulator.PLAYER_INDEX, CarState.Gearbox.MANUAL)
		sim.step(8.0, _acelerando())
		limites[id] = sim.get_car_state(RaceSimulator.PLAYER_INDEX).speed_kmh
	assert_lt(limites["branco"], limites["vermelho"], "o branco tem marchas curtas (1ª acaba antes)")
	assert_ne(limites["roxo"], limites["azul"])


func test_consumo_da_ficha_segue_a_ordem_medida() -> void:
	# análise §5, acima de 150 km/h: vermelho 210, roxo 187, azul 164, branco 144 un/s
	var consumo := {}
	for c: CarSpec in tuning.cars:
		consumo[String(c.id)] = c.fuel_per_s_fast
	assert_gt(consumo["vermelho"], consumo["roxo"])
	assert_gt(consumo["roxo"], consumo["azul"])
	assert_gt(consumo["azul"], consumo["branco"])


func test_freio_e_de_cada_carro() -> void:
	var parada := {}
	for id in ["branco", "roxo"]:
		var sim := _simulador_com(id)
		var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		while carro.speed_kmh < 150.0:
			sim.step(DT, _acelerando())
		var freio := CarInput.new()
		freio.brake = true
		var t := 0.0
		while carro.speed_kmh > 0.0 and t < 5.0:
			sim.step(DT, freio)
			t += DT
		parada[id] = t
	assert_lt(parada["branco"], parada["roxo"], "o branco freia melhor que o pesado roxo")


# --- ticket 05: combustível e pane seca --------------------------------------------------

## Análise §5–§6: tanque cheio em todos os carros; acima de 150 km/h o carro de referência
## (vermelho) esvazia em ~205 s; sem combustível, da velocidade de cruzeiro a 0 em ~4 s.
const TANQUE_UN := 43007.0
const ALVO_TANQUE_ACIMA_DE_150_S := 205.0
const ALVO_PANE_SECA_S := 4.0


func test_tanque_comeca_cheio() -> void:
	var carro := _simulador_de_referencia().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(tuning.fuel_tank_units, TANQUE_UN)
	assert_eq(carro.fuel, TANQUE_UN)


func test_consumo_cresce_com_a_velocidade_e_parado_e_zero() -> void:
	var ficha: CarSpec = tuning.cars[tuning.reference_car_index]
	assert_eq(tuning.fuel_per_s(ficha, 0.0), 0.0, "parado não gasta")
	assert_gt(tuning.fuel_per_s(ficha, 200.0), tuning.fuel_per_s(ficha, 100.0))
	assert_gt(tuning.fuel_per_s(ficha, 100.0), 0.0)


func test_parado_nao_gasta_nem_acelerando_e_freando() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(5.0, CarInput.new())
	var preso := CarInput.new()
	preso.accelerate = true
	preso.brake = true
	sim.step(5.0, preso)
	assert_eq(carro.fuel, TANQUE_UN)


func test_so_gasta_acelerando() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(8.0, _acelerando())
	var antes := carro.fuel
	assert_lt(antes, TANQUE_UN, "acelerando gasta")
	sim.step(2.0, CarInput.new())
	assert_eq(carro.fuel, antes, "soltando o acelerador não gasta (análise §6)")


func test_carro_de_referencia_acima_de_150_esvazia_em_205_s() -> void:
	# Como foi medido no original: piloto automático em Las Vegas; gasto e tempo só nos
	# trechos acima de 150 km/h, extrapolados para o tanque inteiro.
	var track := LasVegasTrack.build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	var tempo_rapido := 0.0
	var gasto_rapido := 0.0
	for i in 60 * 90:
		var rapido := carro.speed_kmh > 150.0
		var antes := carro.fuel
		sim.step(DT, piloto.drive(carro))
		if rapido:
			tempo_rapido += DT
			gasto_rapido += antes - carro.fuel
	assert_gt(tempo_rapido, 30.0, "andou bastante acima de 150 km/h")
	var esvazia_s := TANQUE_UN / (gasto_rapido / tempo_rapido)
	assert_almost_eq(esvazia_s, ALVO_TANQUE_ACIMA_DE_150_S, ALVO_TANQUE_ACIMA_DE_150_S * 0.1)


func test_tanque_vazio_para_o_carro_em_4_s_e_avisa_uma_vez() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	watch_signals(sim)
	sim.step(30.0, _acelerando())
	var cruzeiro := carro.speed_kmh
	assert_gt(cruzeiro, 200.0, "em velocidade de cruzeiro")
	carro.fuel = 1.0
	var t := 0.0
	var vazio := false
	while carro.speed_kmh > 0.0 and t < 10.0:
		sim.step(DT, _acelerando())
		if carro.fuel <= 0.0:
			vazio = true
			t += DT
	assert_true(vazio, "o tanque zerou")
	assert_almost_eq(t, ALVO_PANE_SECA_S, 0.5, "de %d km/h a 0 com o pé no acelerador" % roundi(cruzeiro))
	assert_signal_emit_count(sim, "fuel_empty", 1)
	assert_signal_emitted_with_parameters(sim, "fuel_empty", [RaceSimulator.PLAYER_INDEX])
	sim.step(5.0, _acelerando())
	assert_eq(carro.speed_kmh, 0.0, "para de vez: acelerar não tira do lugar")
	assert_eq(carro.fuel, 0.0, "o tanque não fica negativo")
	assert_signal_emit_count(sim, "fuel_empty", 1, "avisa só uma vez")


func test_sem_combustivel_o_nitro_nao_acende() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(10.0, _acelerando())
	carro.fuel = 0.0
	var input := _acelerando()
	input.nitro = true
	sim.step(DT, input)
	assert_false(carro.nitro_active, "motor morto: sem nitro")
	assert_eq(carro.nitros_left, tuning.nitro_count, "o nitro não é gasto")


func test_nitro_apaga_quando_o_tanque_zera() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(10.0, _acelerando())
	var input := _acelerando()
	input.nitro = true
	sim.step(DT, input)
	assert_true(carro.nitro_active)
	carro.fuel = 0.5
	sim.step(0.2, input)
	assert_eq(carro.fuel, 0.0)
	assert_false(carro.nitro_active, "o nitro morre com o motor")


func test_freio_continua_funcionando_na_pane_seca() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.step(30.0, _acelerando())
	carro.fuel = 0.0
	var freio := CarInput.new()
	freio.brake = true
	var t := 0.0
	while carro.speed_kmh > 0.0 and t < 10.0:
		sim.step(DT, freio)
		t += DT
	assert_lt(t, ALVO_PANE_SECA_S - 0.5, "frear para antes de só deixar morrer")


# --- ticket 07: pit lane e pit stop ----------------------------------------------------

## Telemetria do original (t04, t06, t12): com o acelerador segurado, o carro entra, freia
## sozinho de ~185 a 0 em ~1,5 s, reabastece a ~3.810–3.840 un/s até encher (cheio em
## ~11 s), sai sozinho com o tanque cheio e acelera até ~151 km/h antes de voltar à pista.
## Dentro do pit não gasta combustível.
const ALVO_TANQUE_NO_PIT_S := 11.0
const ALVO_PARADA_NO_PIT_S := 1.5
const ALVO_SAIDA_DO_PIT_KMH := 151.0
const PIT_ENTRADA := 20
const PIT_SAIDA := 60
const FAIXA_DO_PIT := 1.3


## Reta de 1 km com pit lane do segmento 20 ao 60; o carro chega pela faixa do pit.
func _no_pit_lane(velocidade_kmh: float, combustivel: float) -> RaceSimulator:
	var track := TrackBuilder.new().add_straight(200).mark_pit(PIT_ENTRADA, PIT_SAIDA).build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	carro.track_z_m = PIT_ENTRADA * TrackData.SEGMENT_LENGTH_M + 1.0
	carro.x = FAIXA_DO_PIT
	carro.speed_kmh = velocidade_kmh
	carro.fuel = combustivel
	return sim


## Anda até o carro estar na fase `fase` do pit (ou o tempo acabar); devolve os segundos.
func _ate_a_fase(sim: RaceSimulator, input: CarInput, fase: CarState.Pit, limite_s: float = 30.0) -> float:
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var t := 0.0
	while carro.pit != fase and t < limite_s:
		sim.step(DT, input)
		t += DT
	return t


func test_entra_pela_faixa_do_pit_e_para_sozinho() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	watch_signals(sim)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.ENTERING, 3.0)
	assert_signal_emit_count(sim, "pit_entered", 1)
	assert_signal_emitted_with_parameters(sim, "pit_entered", [RaceSimulator.PLAYER_INDEX])
	var parada := _ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	assert_almost_eq(parada, ALVO_PARADA_NO_PIT_S, 0.3, "freia sozinho até parar, mesmo acelerando")
	assert_eq(carro.speed_kmh, 0.0)
	assert_almost_eq(carro.x, FAIXA_DO_PIT, 0.15, "parado na faixa do pit")


func test_na_pista_ao_lado_do_pit_lane_nao_entra() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	carro.x = 0.0
	watch_signals(sim)
	sim.step(5.0, _acelerando())
	assert_signal_not_emitted(sim, "pit_entered")
	assert_eq(carro.pit, CarState.Pit.NONE)


func test_tanque_vazio_enche_em_11_s() -> void:
	var sim := _no_pit_lane(185.0, 0.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	var t := 0.0
	while carro.fuel < tuning.fuel_tank_units and t < 20.0:
		sim.step(DT, _acelerando())
		t += DT
	assert_almost_eq(t, ALVO_TANQUE_NO_PIT_S, 1.0, "de vazio a cheio")
	assert_eq(carro.fuel, tuning.fuel_tank_units, "não passa do tanque")


func test_segurando_o_acelerador_fica_ate_encher_e_sai_sozinho() -> void:
	var sim := _no_pit_lane(185.0, 30000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	watch_signals(sim)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.LEAVING)
	assert_eq(carro.fuel, tuning.fuel_tank_units, "só sai com o tanque cheio")
	var velocidades: Array[float] = []
	while carro.pit != CarState.Pit.NONE and velocidades.size() < 600:
		sim.step(DT, _acelerando())
		velocidades.append(carro.speed_kmh)
	assert_signal_emit_count(sim, "pit_exited", 1)
	assert_almost_eq(carro.speed_kmh, ALVO_SAIDA_DO_PIT_KMH, 5.0, "volta à pista a ~151 km/h")
	assert_almost_eq(velocidades.size() * DT, 2.5, 0.6, "acelera sozinho até a saída")
	assert_eq(carro.fuel, tuning.fuel_tank_units, "a saída do pit não gasta")


func test_soltar_e_apertar_o_acelerador_sai_antes_com_o_tanque_parcial() -> void:
	var sim := _no_pit_lane(185.0, 10000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	sim.step(2.0, _acelerando())
	sim.step(DT, CarInput.new())
	assert_eq(carro.pit, CarState.Pit.REFUELING, "soltar não sai: continua abastecendo")
	sim.step(DT, _acelerando())
	assert_eq(carro.pit, CarState.Pit.LEAVING, "apertar de novo sai")
	var parcial := carro.fuel
	assert_almost_eq(parcial, 10000.0 + 2.0 * 3840.0, 600.0)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.NONE, 10.0)
	assert_eq(carro.fuel, parcial, "sai com o tanque parcial")


func test_no_pit_o_volante_e_o_nitro_nao_agem() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.ENTERING, 3.0)
	var input := _acelerando_e(1.0)
	input.nitro = true
	sim.step(1.0, input)
	assert_almost_eq(carro.x, FAIXA_DO_PIT, 0.15, "o volante não tira o carro da faixa")
	assert_false(carro.nitro_active)
	assert_eq(carro.nitros_left, tuning.nitro_count)
	assert_false(carro.offroad)


func test_volta_para_a_pista_no_fim_do_pit_lane_e_segue_correndo() -> void:
	var sim := _no_pit_lane(185.0, 40000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.LEAVING)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.NONE, 10.0)
	var fim_do_pit_m := (PIT_SAIDA + 1) * TrackData.SEGMENT_LENGTH_M
	assert_almost_eq(carro.track_z_m, fim_do_pit_m, TrackData.SEGMENT_LENGTH_M, "no fim do pit lane")
	assert_lt(carro.x, 1.0, "de volta ao asfalto")
	assert_false(carro.offroad)
	var x0 := carro.x
	var antes := carro.fuel
	var v0 := carro.speed_kmh
	sim.step(1.0, _acelerando_e(-0.5))
	assert_gt(carro.speed_kmh, v0, "acelera de novo")
	assert_lt(carro.fuel, antes, "e volta a gastar")
	assert_lt(carro.x, x0, "e o volante volta a agir")


func test_no_manual_da_para_trocar_de_marcha_parado_no_pit() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	sim.set_gearbox(RaceSimulator.PLAYER_INDEX, CarState.Gearbox.MANUAL)
	carro.gear = 5
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	for i in 3:
		var reduz := _acelerando()
		reduz.gear_down = true
		sim.step(DT, reduz)
		sim.step(DT, _acelerando())
	assert_eq(carro.gear, 2, "reduziu para sair do pit")


## Tempo de Las Vegas do segmento 225 até o 60 da volta seguinte, com ou sem pit.
func _trecho_dos_boxes(com_pit: bool, combustivel: float) -> float:
	var track := LasVegasTrack.build()
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index, track)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var piloto := Autopilot.new(track, tuning)
	carro.track_z_m = 225 * TrackData.SEGMENT_LENGTH_M
	carro.speed_kmh = 200.0
	carro.fuel = combustivel
	var t := 0.0
	while carro.track_z_m < track.length_m() + 60 * TrackData.SEGMENT_LENGTH_M and t < 60.0:
		var seg := track.segment_index_at(carro.track_z_m)
		var mirar := com_pit and carro.track_z_m > track.length_m() and seg >= 2 and seg < track.pit_exit_segment
		piloto.target_x = FAIXA_DO_PIT if mirar and carro.pit == CarState.Pit.NONE else 0.0
		sim.step(DT, piloto.drive(carro))
		t += DT
	return t


func test_pit_com_o_tanque_na_reserva_custa_10_a_16_s_na_volta() -> void:
	# análise §6: uma volta com pit custou +10 a +16 s ao rival
	var custo := _trecho_dos_boxes(true, 2000.0) - _trecho_dos_boxes(false, 40000.0)
	assert_between(custo, 10.0, 16.0)


# --- pit: recarga de nitro (decisão do usuário em 2026-11-14) -----------------------------
# A equipe troca a garrafa de nitro no pit: recarrega os nitros, até o limite de garrafas da
# corrida (TuningData.nitro_refills). Só troca se faltar nitro e se o carro ficar parado até
# a troca terminar (TuningData.pit_nitro_swap_s); sair antes não recarrega.

func _usar_nitros(sim: RaceSimulator, n: int) -> void:
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	carro.nitros_left -= n


func test_pit_recarrega_o_nitro_e_gasta_uma_garrafa() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills, "garrafas da corrida na mesa")
	_usar_nitros(sim, 2)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	sim.step(tuning.pit_nitro_swap_s + 0.1, _acelerando())
	assert_eq(carro.nitros_left, tuning.nitro_count, "nitros cheios de novo")
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills - 1, "uma garrafa a menos")
	assert_true(carro.pit_nitro_swapped)


func test_sem_garrafas_nao_recarrega() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	carro.nitro_refills_left = 0
	_usar_nitros(sim, 3)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	sim.step(tuning.pit_nitro_swap_s + 0.5, _acelerando())
	assert_eq(carro.nitros_left, 0)
	assert_false(carro.pit_nitro_swapped)


func test_com_nitro_cheio_nao_gasta_garrafa() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	sim.step(tuning.pit_nitro_swap_s + 0.5, _acelerando())
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills, "não troca a garrafa à toa")
	assert_false(carro.pit_nitro_swapped)


func test_saindo_antes_da_troca_nao_recarrega() -> void:
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_usar_nitros(sim, 1)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	sim.step(0.5, _acelerando())
	sim.step(DT, CarInput.new())
	sim.step(DT, _acelerando())
	assert_eq(carro.pit, CarState.Pit.LEAVING, "saiu antes")
	_ate_a_fase(sim, _acelerando(), CarState.Pit.NONE, 10.0)
	assert_eq(carro.nitros_left, tuning.nitro_count - 1, "sem recarga")
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills)


func test_tanque_quase_cheio_espera_a_troca_da_garrafa() -> void:
	# pedido do usuário (2026-11-17): "o pit não está recarregando o nitro". Com o tanque
	# quase cheio, a bomba terminava antes da equipe trocar a garrafa (2,1 s) e o carro saía
	# sem nitro: agora ele só sai quando as duas coisas terminam (ou se o piloto sair antes)
	var sim := _no_pit_lane(185.0, tuning.fuel_tank_units * 0.95)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_usar_nitros(sim, 3)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.REFUELING, 5.0)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.NONE, 20.0)
	assert_eq(carro.pit, CarState.Pit.NONE, "voltou à pista")
	assert_eq(carro.nitros_left, tuning.nitro_count, "saiu com os nitros cheios")
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills - 1)


func test_tres_garrafas_e_tres_recargas_na_corrida() -> void:
	# pedido do usuário (2026-11-17): 3 garrafas e no máximo 3 recargas
	assert_eq(tuning.nitro_count, 3)
	assert_eq(tuning.nitro_refills, 3)
	var sim := _no_pit_lane(185.0, 20000.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(carro.nitro_refills_left, 3)


func test_cada_parada_troca_no_maximo_uma_garrafa() -> void:
	var sim := _no_pit_lane(185.0, 0.0)
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	_usar_nitros(sim, 3)
	_ate_a_fase(sim, _acelerando(), CarState.Pit.LEAVING, 20.0)
	assert_eq(carro.nitro_refills_left, tuning.nitro_refills - 1, "uma por parada, mesmo parado 11 s")


# --- câmbio AUTO reduz depois de perder velocidade (achado no ticket 08) -----------------
# Com as batidas entre carros (157 → 66 km/h), o AUTO ficava na 5ª e o carro demorava
# muito para voltar a embalar: ele tem que reduzir como sobe, com uma folga para não ficar
# trocando de marcha à toa.

func test_cambio_auto_reduz_depois_de_uma_batida() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var input := _acelerando()
	while carro.gear < 5:
		sim.step(DT, input)
	carro.speed_kmh = 66.0
	sim.step(DT, input)
	assert_eq(carro.gear, 2, "a 66 km/h o AUTO está na 2ª (40–77)")


func test_cambio_auto_nao_fica_trocando_na_volta_de_um_limite() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var input := _acelerando()
	while carro.gear < 3:
		sim.step(DT, input)
	# um pouco abaixo da troca 2→3 (77): continua na 3ª
	carro.speed_kmh = 74.0
	sim.step(DT, CarInput.new())
	assert_eq(carro.gear, 3, "folga: só reduz bem abaixo do ponto de troca")


func test_depois_da_batida_volta_a_embalar_rapido() -> void:
	var sim := _simulador_de_referencia()
	var carro := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var input := _acelerando()
	while carro.gear < 5:
		sim.step(DT, input)
	carro.speed_kmh = 66.0
	var t := 0.0
	while carro.speed_kmh < 150.0 and t < 20.0:
		sim.step(DT, input)
		t += DT
	# referência: o mesmo trecho (66 → 150) numa arrancada normal, marcha a marcha
	var ref := _simulador_de_referencia()
	var c2 := ref.get_car_state(RaceSimulator.PLAYER_INDEX)
	var t_ref := 0.0
	while c2.speed_kmh < 150.0:
		ref.step(DT, input)
		if c2.speed_kmh >= 66.0:
			t_ref += DT
	assert_almost_eq(t, t_ref, 0.3, "volta a embalar como numa arrancada (na 5ª levava 8,9 s)")


func test_sinal_quando_o_nitro_acende() -> void:
	# game feel: a cena reage ao começo do nitro (tremida leve) sem ler o estado todo quadro
	var tuning: TuningData = load("res://resources/tuning_padrao.tres")
	var sim := RaceSimulator.new(tuning, 0, LasVegasTrack.build(), 1)
	watch_signals(sim)
	var input := CarInput.new()
	input.accelerate = true
	for i in 60:
		sim.step(1.0 / 60.0, input)
	assert_signal_not_emitted(sim, "nitro_started")
	input.nitro = true
	sim.step(1.0 / 60.0, input)
	sim.step(1.0 / 60.0, input)
	assert_signal_emit_count(sim, "nitro_started", 1, "uma vez por garrafa, segurar não repete")
	assert_signal_emitted_with_parameters(sim, "nitro_started", [0])
