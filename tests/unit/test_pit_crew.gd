extends GutTest
## Coreografia da equipe de boxes (PitCrew): função pura do tempo desde a parada e desde a
## saída do carro. Coordenadas em px relativas ao meio do carro parado na marca (vista de
## cima, frente para a direita).

const PASSO := 1.0 / 30.0
const TUNING_PATH := "res://resources/tuning_padrao.tres"

var crew: PitCrew
## Retângulo do carro parado e a faixa por onde ele passa (chegando e saindo).
var carro: Rect2


func before_each() -> void:
	var sheet: CarSheet = load("res://resources/cars/roxo.tres")
	var half := Vector2(sheet.top_frame_size) / 2.0
	crew = PitCrew.new(half, sheet.top_wheels, true, Vector2(-74, 47))
	carro = Rect2(-half, half * 2.0)


func _na_faixa(p: Vector2) -> bool:
	return absf(p.y) < carro.end.y + 1.0


func test_chegando_ninguem_fica_na_faixa_do_carro() -> void:
	var e := crew.state(-1.0, -1.0)
	for a: Dictionary in e.actors.values():
		assert_false(_na_faixa(a.pos), "%s espera fora da faixa do carro" % a.name)


func test_ninguem_fica_dentro_do_carro_parado() -> void:
	var t := 0.0
	while t < 12.0:
		for a: Dictionary in crew.state(t, -1.0).actors.values():
			assert_false(carro.grow(-2.0).has_point(a.pos), "%s dentro do carro em t=%.2f" % [a.name, t])
		t += PASSO


func test_saindo_ninguem_fica_na_frente_do_carro() -> void:
	var l := 0.0
	while l < 2.0:
		for a: Dictionary in crew.state(6.0, l).actors.values():
			assert_false(_na_faixa(a.pos) and a.pos.x > carro.position.x, "%s no caminho em l=%.2f" % [a.name, l])
		l += PASSO


func test_os_quatro_pneus_sao_trocados_uma_vez_so() -> void:
	for roda: StringName in PitCrew.WHEELS:
		var trocas := 0
		var antes := true
		var t := 0.0
		while t < 11.0:
			var no_carro: bool = crew.state(t, -1.0).car_tires[roda]
			if no_carro and not antes:
				trocas += 1
			antes = no_carro
			t += PASSO
		assert_eq(trocas, 1, "pneu %s: tirado e posto de volta uma vez" % roda)
		assert_true(crew.state(11.0, -1.0).car_tires[roda], "termina montado")


func test_tem_mecanico_dos_dois_lados_do_carro() -> void:
	var e := crew.state(1.0, -1.0)
	assert_lt(e.actors[&"rl"].pos.y, carro.position.y, "lado de cima (esquerdo do carro)")
	assert_gt(e.actors[&"rr"].pos.y, carro.end.y, "lado de baixo (direito do carro)")


func test_item_so_some_dentro_do_carro() -> void:
	var t := 0.0
	while t < 5.0:
		var e := crew.state(t, -1.0)
		for nome: StringName in e.items:
			var item: Dictionary = e.items[nome]
			if not item.visible:
				assert_true(carro.grow(1.0).has_point(item.pos), "%s sumiu fora do carro em t=%.2f" % [nome, t])
		t += PASSO


func test_nada_teleporta() -> void:
	# entre dois passos ninguém anda mais que um passo de corrida; um item na mão pode
	# acompanhar o mecânico virando (as mãos trocam de lado), nunca mais que isso
	var antes := crew.state(0.0, -1.0)
	var t := PASSO
	while t < 8.0:
		var e := crew.state(t, -1.0)
		for nome: StringName in e.items:
			assert_lt(e.items[nome].pos.distance_to(antes.items[nome].pos), 2.0 * PitCrew.REACH + 1.5, "%s pulou em t=%.2f" % [nome, t])
		for nome: StringName in e.actors:
			assert_lt(e.actors[nome].pos.distance_to(antes.actors[nome].pos), 8.0, "%s pulou em t=%.2f" % [nome, t])
		antes = e
		t += PASSO


func test_abastecimento_com_o_bico_no_carro() -> void:
	assert_false(crew.state(0.1, -1.0).nozzle_in, "ainda chegando")
	var e := crew.state(3.0, -1.0)
	assert_true(e.nozzle_in, "bico no bocal")
	assert_gte(e.flow, 0.0, "combustível correndo")
	assert_almost_eq(e.items.nozzle.pos.distance_to(crew.filler()), 0.0, 1.0)
	assert_false(crew.state(6.0, 0.3).nozzle_in, "tirou o bico na saída")


func test_mangueira_e_uma_curva_do_galao_ao_bico() -> void:
	var pts := PitCrew.hose_points(PitCrew.CAN_OUTLET, Vector2(0, 19))
	assert_eq(pts[0], PitCrew.CAN_OUTLET)
	assert_eq(pts[pts.size() - 1], Vector2(0, 19))
	var reta := PitCrew.CAN_OUTLET.lerp(Vector2(0, 19), 0.5)
	assert_gt(pts[pts.size() / 2].distance_to(reta), 3.0, "cede no meio, não é uma reta")


func test_garrafa_cheia_entra_no_carro_antes_da_recarga_do_simulador() -> void:
	var tuning: TuningData = load(TUNING_PATH)
	assert_lte(PitCrew.NITRO_INSTALLED_S, tuning.pit_nitro_swap_s, "o visual não atrasa a recarga")
	assert_false(crew.state(PitCrew.NITRO_INSTALLED_S + 0.01, -1.0).items.bottle_new.visible, "a cheia encaixada")
	assert_true(crew.state(1.0, -1.0).items.bottle_old.visible, "a vazia saiu de baixo do carro")


func test_a_vazia_volta_para_a_mesa_e_sem_troca_a_cheia_volta() -> void:
	var fim := crew.state(6.0, 3.0, true)
	assert_true(fim.items.bottle_old.visible)
	assert_eq(fim.items.bottle_old.pos, crew.slot, "a vazia no lugar da mesa")
	var cedo := crew.state(1.0, 3.0, false)
	assert_eq(cedo.items.bottle_new.pos, crew.slot, "saiu antes da troca: a cheia volta para a mesa")
	assert_true(cedo.items.bottle_new.visible)


func test_sem_recarga_o_mecanico_do_nitro_fica_na_mesa() -> void:
	var sem := PitCrew.new(crew.half, crew.wheels, false)
	var e := sem.state(1.5, -1.0)
	assert_eq(e.actors[&"nitro"].pos, PitCrew.NITRO_WAIT)
	assert_false(e.items.bottle_new.visible)
	assert_false(e.items.bottle_old.visible)


func test_pontos_de_espera_configuraveis_movem_o_frentista_e_o_do_nitro() -> void:
	# pit HD (experimento): bomba e mesa ficam onde o painel as pinta; só os pontos de espera
	# mudam, os tempos da coreografia continuam os mesmos
	var outro := PitCrew.new(crew.half, crew.wheels, true, Vector2(60, 50))
	outro.fueler_wait = Vector2(2, 51)
	outro.nitro_wait = Vector2(58, 51)
	var e := outro.state(-1.0, -1.0)
	assert_eq(e.actors[&"fueler"].pos, Vector2(2, 51))
	assert_eq(e.actors[&"nitro"].pos, Vector2(58, 51))
	var fim := outro.state(10.0, 5.0)
	assert_eq(fim.actors[&"fueler"].pos, Vector2(2, 51), "o frentista volta para o ponto dele")
	assert_eq(fim.actors[&"nitro"].pos, Vector2(58, 51), "o do nitro volta para o ponto dele")
	assert_eq(crew.fueler_wait, PitCrew.FUELER_WAIT, "padrão = o pit atual")
	assert_eq(crew.nitro_wait, PitCrew.NITRO_WAIT)
