extends GutTest
## Seam 1 (ADR-0004): simulador de corrida puro, sem cena.
## Alvos e tolerâncias vêm da telemetria de referência (ADR-0003, análise §5).

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0

var tuning: TuningData


func before_each() -> void:
	tuning = load(TUNING_PATH)


func _acelerando() -> CarInput:
	var input := CarInput.new()
	input.accelerate = true
	return input


func test_carro_de_referencia_faz_0_a_100_em_2_98_s() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index)
	var input := _acelerando()
	var tempo := 0.0
	while sim.get_car_state(0).speed_kmh < 100.0 and tempo < 10.0:
		sim.step(DT, input)
		tempo += DT
	assert_almost_eq(tempo, 2.98, 2.98 * 0.15, "0-100 km/h do carro de referência")


func test_cambio_auto_troca_em_40_77_96_130_km_h() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index)
	var input := _acelerando()
	var trocas: Array[float] = []
	var marcha := sim.get_car_state(0).gear
	var tempo := 0.0
	while trocas.size() < 4 and tempo < 30.0:
		sim.step(DT, input)
		tempo += DT
		var carro := sim.get_car_state(0)
		if carro.gear != marcha:
			trocas.append(carro.speed_kmh)
			marcha = carro.gear
	assert_eq(trocas.size(), 4, "o AUTO deve subir 4 vezes (5 marchas)")
	var alvos := [40.0, 77.0, 96.0, 130.0]
	for i in mini(trocas.size(), alvos.size()):
		assert_almost_eq(trocas[i], alvos[i], 5.0, "troca %d→%d" % [i + 1, i + 2])


func test_passo_fixo_de_60_hz_nao_depende_do_dt_da_tela() -> void:
	var em_um_passo := RaceSimulator.new(tuning, tuning.reference_car_index)
	var em_quadros := RaceSimulator.new(tuning, tuning.reference_car_index)
	var em_meios := RaceSimulator.new(tuning, tuning.reference_car_index)
	var input := _acelerando()
	em_um_passo.step(2.0, input)
	for i in 120:
		em_quadros.step(DT, input)
	for i in 240:
		em_meios.step(DT / 2.0, input)
	var esperado := em_quadros.get_car_state(0)
	for sim in [em_um_passo, em_meios]:
		var carro: CarState = sim.get_car_state(0)
		assert_almost_eq(carro.speed_kmh, esperado.speed_kmh, 0.001)
		assert_eq(carro.gear, esperado.gear)
		assert_almost_eq(carro.track_z_m, esperado.track_z_m, 0.001)


## 0–100 km/h medido no original (análise §5), carro por carro.
var _alvos_0_100 := [["vermelho", 2.98], ["branco", 2.03], ["roxo", 2.72], ["azul", 2.17]]


func test_cada_carro_faz_0_a_100_no_tempo_medido(p = use_parameters(_alvos_0_100)) -> void:
	var indice := -1
	for i in tuning.cars.size():
		if tuning.cars[i].id == StringName(p[0]):
			indice = i
	assert_ne(indice, -1, "carro %s existe no TuningData" % p[0])
	if indice == -1:
		return
	var sim := RaceSimulator.new(tuning, indice)
	var input := _acelerando()
	var tempo := 0.0
	while sim.get_car_state(0).speed_kmh < 100.0 and tempo < 10.0:
		sim.step(DT, input)
		tempo += DT
	assert_almost_eq(tempo, p[1], p[1] * 0.15, "0-100 km/h do carro %s" % p[0])


func test_carro_parado_sem_acelerar_nao_anda() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index)
	sim.step(1.0, CarInput.new())
	assert_eq(sim.get_car_state(0).speed_kmh, 0.0)
	assert_eq(sim.get_car_state(0).track_z_m, 0.0)


func test_acelerando_o_carro_avanca_na_pista_reta() -> void:
	var sim := RaceSimulator.new(tuning, tuning.reference_car_index)
	sim.step(5.0, _acelerando())
	var carro := sim.get_car_state(0)
	# 5 s acelerando da imobilidade: andou mais que 0 e menos que a velocidade final por 5 s.
	assert_gt(carro.track_z_m, 0.0)
	assert_lt(carro.track_z_m, carro.speed_kmh / 3.6 * 5.0)
