extends GutTest
## Coreografia da equipe de boxes (PitCrew): função pura do tempo desde a parada e desde a
## saída do carro. Coordenadas em px relativas ao meio do carro parado na marca.

const PASSO := 1.0 / 30.0
## Retângulo do carro parado (72×34 centrado) e o lado de baixo da faixa (calçada).
const CARRO := Rect2(-36, -17, 72, 34)
const CALCADA_Y := 38.0


func _atores(e: Dictionary) -> Array:
	return e.actors.values()


func test_chegando_ninguem_fica_na_faixa_do_carro() -> void:
	var e := PitCrew.state(-1.0, -1.0)
	for a: Dictionary in _atores(e):
		assert_gte(a.pos.y, CALCADA_Y, "%s espera na calçada" % a.name)


func test_ninguem_fica_dentro_do_carro_parado() -> void:
	var t := 0.0
	while t < 12.0:
		var e := PitCrew.state(t, -1.0)
		for a: Dictionary in _atores(e):
			assert_false(CARRO.grow(-2.0).has_point(a.pos), "%s dentro do carro em t=%.2f" % [a.name, t])
		t += PASSO


func test_saindo_ninguem_fica_na_frente_do_carro() -> void:
	# o carro sai para a direita pela faixa: ninguém à frente dele nem dentro dela
	var l := 0.0
	while l < 2.0:
		var e := PitCrew.state(6.0, l)
		for a: Dictionary in _atores(e):
			var na_faixa: bool = a.pos.y > CARRO.position.y - 6.0 and a.pos.y < CARRO.end.y + 6.0
			assert_false(na_faixa and a.pos.x > CARRO.position.x, "%s no caminho em l=%.2f" % [a.name, l])
		l += PASSO


func test_cada_pneu_e_trocado_uma_vez_so() -> void:
	for roda in ["rear", "front"]:
		var trocas := 0
		var antes := true
		var t := 0.0
		while t < 11.0:
			var no_carro: bool = PitCrew.state(t, -1.0).car_tires[roda]
			if no_carro and not antes:
				trocas += 1
			antes = no_carro
			t += PASSO
		assert_eq(trocas, 1, "pneu %s: tirado e posto de volta uma vez" % roda)
		assert_true(PitCrew.state(11.0, -1.0).car_tires[roda], "termina montado")


func test_pneu_fora_do_carro_esta_na_mao_ou_no_chao() -> void:
	var t := 0.0
	while t < 5.0:
		var e := PitCrew.state(t, -1.0)
		for nome: String in e.items:
			var item: Dictionary = e.items[nome]
			if item.visible:
				continue
			# invisível só dentro do carro (montado, ou a garrafa encaixada)
			assert_true(CARRO.grow(1.0).has_point(item.pos), "%s sumiu fora do carro em t=%.2f" % [nome, t])
		t += PASSO


func test_itens_nao_teleportam() -> void:
	# entre dois passos, ninguém anda mais que um passo de corrida; um item na mão pode
	# acompanhar o mecânico virando (as mãos trocam de lado), nunca mais que isso
	var antes := PitCrew.state(0.0, -1.0)
	var t := PASSO
	while t < 8.0:
		var e := PitCrew.state(t, -1.0)
		for nome: String in e.items:
			assert_lt(e.items[nome].pos.distance_to(antes.items[nome].pos), 2.0 * PitCrew.REACH + 1.5, "%s pulou em t=%.2f" % [nome, t])
		for nome: String in e.actors:
			assert_lt(e.actors[nome].pos.distance_to(antes.actors[nome].pos), 8.0, "%s pulou em t=%.2f" % [nome, t])
		antes = e
		t += PASSO


func test_abastecimento_com_o_bico_no_carro() -> void:
	assert_false(PitCrew.state(0.1, -1.0).nozzle_in, "ainda chegando")
	var e := PitCrew.state(3.0, -1.0)
	assert_true(e.nozzle_in, "bico no bocal")
	assert_almost_eq(e.items.nozzle.pos.distance_to(PitCrew.FILLER), 0.0, 1.0)
	assert_false(PitCrew.state(6.0, 0.3).nozzle_in, "tirou o bico na saída")


func test_garrafa_de_nitro_trocada_e_a_vazia_volta_para_a_prateleira() -> void:
	var dentro := PitCrew.state(3.0, -1.0)
	assert_false(dentro.items.bottle_new.visible, "a cheia encaixada no carro")
	var fim := PitCrew.state(6.0, 3.0)
	assert_true(fim.items.bottle_old.visible)
	assert_almost_eq(fim.items.bottle_old.pos.distance_to(PitCrew.RACK_SLOT), 0.0, 1.0, "a vazia na prateleira")
