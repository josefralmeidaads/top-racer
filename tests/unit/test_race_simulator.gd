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


## Simulador com o carro `id` como jogador; falha o teste e devolve null se o carro não existir.
func _simulador_com(id: String) -> RaceSimulator:
	for i in tuning.cars.size():
		if tuning.cars[i].id == StringName(id):
			return RaceSimulator.new(tuning, i)
	fail_test("carro %s não existe no TuningData" % id)
	return null
