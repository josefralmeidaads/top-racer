extends GutTest
## Ticket 09: o roteiro da corrida (puro, sem cena). Ordem e ritmo vistos no original
## (emulador, 2026-11-14; só o comportamento): tela de local → sobrevoo da câmera até o
## grid → grid parado → 3, 2, 1 → GO! → corrida → chegada (a câmera segue alguns segundos)
## → fim.

var flow: RaceFlow
var started := 0
var over := 0


func before_each() -> void:
	flow = RaceFlow.new(true)
	started = 0
	over = 0
	flow.started.connect(func() -> void: started += 1)
	flow.over.connect(func() -> void: over += 1)


func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 1e-6:
		flow.advance(0.05)
		t += 0.05


func test_comeca_na_tela_de_local_e_vai_ao_sobrevoo() -> void:
	assert_eq(flow.phase, RaceFlow.Phase.LOCATION)
	_run(flow.location_s)
	assert_eq(flow.phase, RaceFlow.Phase.FLYOVER)


func test_acelerar_pula_a_tela_de_local() -> void:
	flow.advance(0.5)
	flow.skip()
	assert_eq(flow.phase, RaceFlow.Phase.FLYOVER)
	flow.skip()
	assert_eq(flow.phase, RaceFlow.Phase.FLYOVER, "o sobrevoo não se pula")


func test_sobrevoo_anda_de_0_a_1_e_para_no_grid() -> void:
	flow.skip()
	assert_almost_eq(flow.flyover_progress(), 0.0, 0.001)
	var last := 0.0
	var t := 0.0
	while flow.phase == RaceFlow.Phase.FLYOVER:
		flow.advance(0.05)
		t += 0.05
		var p := flow.flyover_progress()
		assert_gte(p, last, "só avança")
		last = p
	assert_almost_eq(t, flow.flyover_s, 0.06)
	assert_eq(flow.flyover_progress(), 1.0)
	assert_eq(flow.phase, RaceFlow.Phase.GRID)


func test_contagem_3_2_1_e_go() -> void:
	flow.skip()
	_run(flow.flyover_s + flow.grid_s)
	assert_eq(flow.phase, RaceFlow.Phase.COUNTDOWN)
	var seen: Array[String] = []
	while flow.phase == RaceFlow.Phase.COUNTDOWN:
		if seen.is_empty() or seen[-1] != flow.banner():
			seen.append(flow.banner())
		flow.advance(0.05)
	assert_eq(seen, ["3", "2", "1"] as Array[String])
	assert_eq(flow.phase, RaceFlow.Phase.RACING)
	assert_eq(started, 1, "largada uma vez")
	assert_eq(flow.banner(), "GO!")
	_run(flow.go_banner_s)
	assert_eq(flow.banner(), "", "o GO! some")


func test_chegada_segura_a_camera_e_depois_acaba() -> void:
	flow = RaceFlow.new(false)
	flow.over.connect(func() -> void: over += 1)
	assert_eq(flow.phase, RaceFlow.Phase.RACING, "sem introdução: já correndo")
	flow.finish()
	assert_eq(flow.phase, RaceFlow.Phase.FINISHED)
	_run(flow.finish_hold_s - 0.1)
	assert_eq(over, 0)
	_run(0.2)
	assert_eq(over, 1, "fim depois de alguns segundos")
	_run(1.0)
	assert_eq(over, 1, "uma vez só")


func test_ritmo_pode_ser_acelerado_para_testes_e_previas() -> void:
	flow = RaceFlow.new(true, 10.0)
	flow.skip()
	var t := 0.0
	while flow.phase != RaceFlow.Phase.RACING and t < 10.0:
		flow.advance(0.01)
		t += 0.01
	assert_lt(t, 1.0, "10× mais rápido")


func test_cronometro_no_formato_do_jogo() -> void:
	assert_eq(RaceFlow.clock(0.0), "0'00\"00")
	assert_eq(RaceFlow.clock(63.456), "1'03\"45")
	assert_eq(RaceFlow.clock(9.999), "0'09\"99")
