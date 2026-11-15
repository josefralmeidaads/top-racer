extends GutTest
## Ticket 09 na cena: tela de local → sobrevoo → 3-2-1 → GO!, avisos de voltas restantes,
## chegada e fim. O ritmo do roteiro é acelerado (intro_speed) para o teste ser curto.

const RACE_SCENE := preload("res://scenes/race.tscn")


func _race(intro: bool) -> Node:
	var race: Node = RACE_SCENE.instantiate()
	race.intro = intro
	race.intro_speed = 20.0
	add_child_autofree(race)
	return race


func _banner(race: Node, half: String = "Top") -> String:
	return (race.hud(0 if half == "Top" else 1) as Hud).banner_text()


func test_tela_de_local_com_os_dados_da_pista() -> void:
	var race := _race(true)
	await wait_process_frames(2)
	var screen: LocationScreen = race.get_node_or_null("LocationScreen")
	assert_not_null(screen, "começa pela tela de local")
	var text := screen.all_text()
	for s in ["LAS VEGAS", "EUA", "1,20 KM", "VOLTAS", "3"]:
		assert_string_contains(text, s)
	assert_gt(screen.map_points().size(), 100, "mapa da pista")
	assert_false(race.simulator().is_racing(), "os carros esperam no grid")


func test_da_tela_de_local_ao_go() -> void:
	var race := _race(true)
	await wait_process_frames(2)
	var sim: RaceSimulator = race.simulator()
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var z := player.track_z_m
	Input.action_press("accelerate")
	await wait_process_frames(2)
	assert_null(race.get_node_or_null("LocationScreen"), "acelerar pula a tela de local")
	# sobrevoo: a câmera vem de trás e o carro grande só aparece no grid
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	assert_lt(top.camera.z_m, z - top.settings.car_distance_m - 1.0, "câmera atrás do grid")
	assert_false(race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar").visible)
	assert_eq(top.own_car(), -1, "no sobrevoo o carro do jogador vem com o pelotão")
	var seen := {}
	var t := 0.0
	while not sim.is_racing() and t < 3.0:
		seen[_banner(race)] = true
		assert_eq(player.track_z_m, z, "ninguém sai antes do GO")
		await wait_process_frames(1)
		t += get_process_delta_time()
	assert_true(sim.is_racing(), "largou")
	for s in ["3", "2", "1"]:
		assert_true(seen.has(s), "contagem %s" % s)
	assert_eq(_banner(race), "GO!")
	assert_eq(_banner(race, "Bottom"), "GO!", "nas duas metades")
	assert_true(race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar").visible)
	assert_eq(top.own_car(), RaceSimulator.PLAYER_INDEX, "no grid ele é o carro grande")
	await wait_seconds(0.5)
	Input.action_release("accelerate")
	assert_gt(player.track_z_m, z, "o jogador largou")


func test_aviso_de_voltas_restantes_e_ultima_volta() -> void:
	var race := _race(false)
	await wait_process_frames(1)
	var sim: RaceSimulator = race.simulator()
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var lap_m: float = race.get_node("TopView/SubViewport/RoadView").track.length_m()
	player.track_z_m = lap_m - 0.5
	player.speed_kmh = 150.0
	await wait_process_frames(3)
	assert_eq(_banner(race), "2 VOLTAS RESTANTES")
	player.track_z_m = 2.0 * lap_m - 0.5
	await wait_process_frames(3)
	assert_eq(_banner(race), "ÚLTIMA VOLTA")


func test_chegada_e_fim_de_corrida() -> void:
	var race := _race(false)
	watch_signals(race)
	await wait_process_frames(1)
	var sim: RaceSimulator = race.simulator()
	var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var lap_m: float = race.get_node("TopView/SubViewport/RoadView").track.length_m()
	player.laps_done = 2
	player.track_z_m = 3.0 * lap_m - 0.5
	player.speed_kmh = 150.0
	await wait_process_frames(3)
	assert_true(player.finished)
	assert_eq(_banner(race), "CHEGADA 1º", "chegou na frente de todos")
	assert_true(sim.is_finished())
	var z := player.track_z_m
	await wait_seconds(0.5)
	assert_signal_emitted(race, "race_over", "depois da chegada, o fim")
	assert_gt(player.track_z_m, z, "o carro segue andando sozinho depois da chegada")
	assert_eq(_banner(race), "FIM DE CORRIDA")
