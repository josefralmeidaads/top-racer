extends GutTest
## Smoke da cena de corrida (spec, seam 3): abre headless, tela sempre dividida (ADR-0005).

const RACE_SCENE := preload("res://scenes/race.tscn")


func test_duas_metades_de_256x112_cada_uma_com_a_sua_pista() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(3)
	for nome in ["TopView", "BottomView"]:
		var viewport: SubViewport = race.get_node("%s/SubViewport" % nome)
		assert_eq(viewport.size, Vector2i(256, 112), nome)
		var road: RoadRenderer = viewport.get_node("RoadView/Road")
		assert_gt(road.strip_count(), 20, "%s desenha a pista" % nome)
		var roadside: RoadsideRenderer = viewport.get_node("RoadView/Roadside")
		assert_gt(roadside.item_count(), 10, "%s desenha objetos de beira" % nome)


func test_a_metade_de_baixo_segue_o_rival_e_da_a_volta() -> void:
	# ticket 08: a câmera de baixo fica atrás do carro do rival (a IA dirige)
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(2)
	var view: RoadView = race.get_node("BottomView/SubViewport/RoadView")
	var rival: CarState = race.simulator().get_car_state(RaceSimulator.RIVAL_INDEX)
	var z0 := rival.track_z_m
	await wait_process_frames(60)
	assert_gt(rival.track_z_m, z0, "o rival larga sozinho")
	# a câmera segue a posição desenhada (entre o passo anterior e o atual do simulador)
	var alpha: float = race.simulator().render_alpha()
	assert_almost_eq(view.camera.z_m, rival.z_at(alpha) - view.settings.car_distance_m, 0.001, "câmera atrás do rival")
	var car: PlayerCarView = view.get_node("CarLayer/RivalCar")
	assert_eq(car.sheet.resource_path, "res://resources/cars/%s.tres" % rival.spec.id, "com o carro dele")
	assert_ne(rival.spec.id, race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX).spec.id, "outro carro")
	rival.track_z_m = view.track.length_m() - 1.0
	await wait_process_frames(30)
	var road: RoadRenderer = view.get_node("Road")
	assert_gt(road.strip_count(), 20, "continua desenhando depois da linha de chegada")


func test_o_pelotao_aparece_nas_duas_metades_atras_da_troca_de_paleta() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(3)
	for nome in ["TopView", "BottomView"]:
		var view: RoadView = race.get_node("%s/SubViewport/RoadView" % nome)
		assert_gt(view.cars_drawn(), 10, "%s: o grid à frente" % nome)
		var opponents: Node2D = view.get_node("CarLayer/Opponents")
		assert_true(opponents.use_parent_material, "%s: cores do carro no clima" % nome)
		assert_eq(opponents.get_index(), 0, "%s: antes do carro grande" % nome)
	# só o jogador e o rival perto: de cima se vê o rival (ao lado, um pouco à frente); de
	# baixo, o jogador fica atrás da câmera e o rival é o carro grande
	var sim: RaceSimulator = race.simulator()
	for i in range(2, sim.car_count()):
		sim.get_car_state(i).track_z_m += 500.0
	await wait_process_frames(2)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var bottom: RoadView = race.get_node("BottomView/SubViewport/RoadView")
	assert_eq(top.cars_drawn(), 1, "de cima: o rival")
	assert_eq(bottom.cars_drawn(), 0, "de baixo: ninguém à frente")


func test_sozinho_a_camera_de_baixo_anda_sem_carro() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.field_size = 1
	add_child_autofree(race)
	await wait_process_frames(2)
	var view: RoadView = race.get_node("BottomView/SubViewport/RoadView")
	var z0 := view.camera.z_m
	await wait_process_frames(30)
	assert_gt(view.camera.z_m, z0, "andou")
	assert_eq(view.cars_drawn(), 0)
	assert_false(view.get_node("CarLayer/RivalCar").visible)


func test_carro_por_cima_do_facho_com_as_cores_do_clima_proprias() -> void:
	# o facho dos faróis acende o chão na troca de paleta; o carro vem depois, com a sua
	# própria troca de cores (desce tons dentro da cor dele), para a luz não pintá-lo
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var view: Node = race.get_node("TopView/SubViewport/RoadView")
	var layer := view.get_node("CarLayer")
	var player: Node2D = layer.get_node_or_null("PlayerCar")
	assert_not_null(player, "o carro está na metade de cima")
	assert_gt(layer.get_index(), view.get_node("Weather").get_index(), "desenhado depois da troca de paleta")
	var mat := layer.material as ShaderMaterial
	assert_eq(mat.shader.resource_path, "res://shaders/palette_swap_sprite.gdshader")
	assert_true(mat.get_shader_parameter("active"), "com as cores do clima")
	assert_true(player.use_parent_material and player.get_node("Body").use_parent_material, "o carro usa a troca da camada")


func test_acelerar_anda_e_a_camera_segue_o_carro() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var x0: float = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX).x
	Input.action_press("accelerate")
	Input.action_press("steer_right")
	await wait_process_frames(40)
	Input.action_release("accelerate")
	Input.action_release("steer_right")
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	var view: RoadView = race.get_node("TopView/SubViewport/RoadView")
	assert_gt(car.speed_kmh, 0.0, "acelerou")
	assert_gt(car.x, x0, "virou à direita")
	var alpha: float = race.simulator().render_alpha()
	assert_almost_eq(view.camera.z_m, car.z_at(alpha) - view.settings.car_distance_m, 0.001, "câmera atrás do carro")
	# o carro desliza na tela para o lado em que anda, e fica sobre a pista no lugar certo
	var player: Node2D = view.get_node("CarLayer/PlayerCar")
	var na_pista := (car.x - view.camera.x) * view.px_per_half_width(view.settings.car_distance_m)
	assert_almost_eq(player.position.x - 128.0, na_pista, 1.0, "o carro na tela = o carro na pista")
	assert_gt(player.position.x, 128.0, "virando à direita, desliza para a direita")


func test_piloto_automatico_dirige_pela_pista() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.autopilot = true
	add_child_autofree(race)
	await wait_process_frames(1)
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	var z0 := car.track_z_m
	await wait_seconds(6.0)
	assert_gt(car.track_z_m - z0, 120.0, "anda no meio do pelotão sem ficar preso")
	assert_false(car.offroad)


func test_farois_saem_da_frente_do_carro_e_viram_com_ele() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race._index_of("noite"):
		race._unhandled_input(ev)
	var view: RoadView = race.get_node("TopView/SubViewport/RoadView")
	assert_true(view.weather().headlights, "noite")
	var player: Node2D = view.get_node("CarLayer/PlayerCar")
	var mat := view.get_node("Weather").material as ShaderMaterial
	await wait_process_frames(2)
	var origem: Vector2 = mat.get_shader_parameter("beam_origin")
	var ponta: Vector2 = mat.get_shader_parameter("beam_far")
	assert_almost_eq(origem.x, player.position.x, 3.0, "nasce no carro")
	assert_lt(origem.y, player.position.y, "na frente do carro, acima do pé")
	assert_lt(ponta.y, origem.y, "vai para a frente")
	var largura: Vector2 = mat.get_shader_parameter("beam_half")
	assert_gt(largura.y, largura.x, "estreito no carro, abre na ponta")
	Input.action_press("accelerate")
	Input.action_press("steer_left")
	await wait_seconds(0.6)
	var virando: Vector2 = mat.get_shader_parameter("beam_far")
	var origem_virando: Vector2 = mat.get_shader_parameter("beam_origin")
	Input.action_release("accelerate")
	Input.action_release("steer_left")
	assert_lt(virando.x - origem_virando.x, ponta.x - origem.x - 5.0, "a ponta do facho vira com o carro")


func test_escolhe_o_carro_e_a_folha_dele() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.car_id = &"branco"
	add_child_autofree(race)
	await wait_process_frames(2)
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(car.spec.id, &"branco", "a ficha do branco no simulador")
	var player = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	assert_eq(player.sheet.resource_path, "res://resources/cars/branco.tres", "e o desenho dele")
	assert_eq(player.get_node("Body").texture, player.sheet.texture, "desenhado com a folha do branco")


func test_o_calor_nao_deforma_os_objetos_de_beira() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var view: Node = race.get_node("TopView/SubViewport/RoadView")
	var calor := view.get_node("HeatHaze").get_index()
	assert_gt(calor, view.get_node("Road").get_index(), "o calor treme a pista e o fundo")
	assert_lt(calor, view.get_node("Roadside").get_index(), "mas os objetos são desenhados depois, intactos")


func test_troca_de_clima_nas_duas_metades() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(2)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var bottom: RoadView = race.get_node("BottomView/SubViewport/RoadView")
	assert_eq(top.weather().resource_path.get_file(), "arido.tres", "começa no árido")
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race._index_of("chuva"):
		race._unhandled_input(ev)
	assert_eq(top.weather().resource_path.get_file(), "chuva.tres")
	assert_eq(bottom.weather(), top.weather(), "as duas metades com o mesmo clima")
	assert_true(top.get_node("Rain").emitting, "chove")
	assert_false(top.get_node("Dust").emitting, "sem poeira na chuva")
	await wait_process_frames(3)
	assert_gt(top.get_node("Road").strip_count(), 20, "a pista continua sendo desenhada")
	assert_eq(race.simulator().condition(), TuningData.Condition.WET, "chuva molha o asfalto do simulador")


func test_troca_de_paleta_le_a_tela_depois_dos_objetos() -> void:
	# Com o calor (que lê a tela) ligado, a troca de paleta precisa de uma cópia nova da
	# tela, senão recebe a cópia de antes dos objetos e os apaga.
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var view: Node = race.get_node("TopView/SubViewport/RoadView")
	var weather := view.get_node("Weather")
	var copy := view.get_child(weather.get_index() - 1)
	assert_true(copy is BackBufferCopy, "cópia da tela logo antes da troca de paleta")
	assert_eq((copy as BackBufferCopy).copy_mode, BackBufferCopy.COPY_MODE_VIEWPORT)
	assert_gt(weather.get_index(), view.get_node("Roadside").get_index())


func test_cada_metade_tem_a_sua_luz() -> void:
	# a luz dos postes depende do que cada câmera vê: o material da troca de paleta não
	# pode ser compartilhado entre as duas metades
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var top: Material = race.get_node("TopView/SubViewport/RoadView/Weather").material
	var bottom: Material = race.get_node("BottomView/SubViewport/RoadView/Weather").material
	assert_ne(top, bottom, "um material por metade")


## Ticket mundo-vivo/08: dentro do túnel o carro liga farol e lanternas sozinho (em qualquer
## clima) e o nitro ilumina o asfalto; saindo, volta a luz do clima.
func test_tunel_liga_farol_e_lanternas_e_o_nitro_ilumina_o_asfalto() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.tunnel_segments = Vector2i(40, 80)
	add_child_autofree(race)
	await wait_process_frames(2)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var player: PlayerCarView = top.get_node("CarLayer/PlayerCar")
	var mat := top.get_node("Weather").material as ShaderMaterial
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_false(top.weather().headlights, "de dia, fora do túnel, farol apagado")
	assert_false(player.get_node("LampGlowLeft").visible, "e lanterna apagada")
	car.track_z_m = 50 * TrackData.SEGMENT_LENGTH_M
	car.speed_kmh = 150.0
	Input.action_press("accelerate")
	Input.action_press("nitro")
	await wait_process_frames(3)
	Input.action_release("nitro")
	Input.action_release("accelerate")
	assert_true(car.nitro_active, "nitro queimando")
	assert_eq(top.weather().resource_path.get_file(), "tunel.tres", "luz do túnel")
	assert_true(mat.get_shader_parameter("headlights"), "farol aceso no túnel")
	assert_true(player.get_node("LampGlowLeft").visible, "lanternas acesas no túnel")
	assert_true(player.get_node("NitroGlowLeft").visible, "o nitro ilumina o asfalto no túnel")
	assert_eq(race.simulator().condition(), TuningData.Condition.DRY, "o asfalto continua o do clima")
	car.track_z_m = 90 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_eq(top.weather().resource_path.get_file(), "arido.tres", "saiu: volta o clima")
	assert_false(mat.get_shader_parameter("headlights"), "farol apagado de novo")


func test_tunel_liga_farol_e_lanternas_em_todo_clima() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.tunnel_segments = Vector2i(40, 80)
	add_child_autofree(race)
	await wait_process_frames(1)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var player: PlayerCarView = top.get_node("CarLayer/PlayerCar")
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race.weathers.size():
		car.track_z_m = 60 * TrackData.SEGMENT_LENGTH_M
		await wait_process_frames(2)
		var fora: String = race.weathers[i].resource_path.get_file()
		assert_true(top.weather().headlights, "%s lá fora: farol aceso no túnel" % fora)
		assert_true(player.get_node("LampGlowLeft").visible, "%s lá fora: lanternas acesas no túnel" % fora)
		car.track_z_m = 0.0
		await wait_process_frames(2)
		assert_eq(top.weather().resource_path.get_file(), fora, "saiu do túnel: o clima de antes")
		race._unhandled_input(ev)


func test_carro_desconhecido_usa_o_carro_de_referencia() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.car_id = &"nao_existe"
	add_child_autofree(race)
	await wait_process_frames(2)
	var player = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	assert_not_null(player.sheet, "desenha um carro mesmo assim")
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(player.sheet.resource_path.get_file().get_basename(), String(car.spec.id), "a folha e a ficha do mesmo carro")


func test_tunel_na_chuva_liga_o_farol_e_a_saida_volta_a_chuva() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.tunnel_segments = Vector2i(40, 80)
	add_child_autofree(race)
	await wait_process_frames(1)
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race._index_of("chuva"):
		race._unhandled_input(ev)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	car.track_z_m = 60 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_true(top.weather().headlights, "farol no túnel mesmo com chuva lá fora")
	assert_false(top.get_node("Rain").emitting, "não chove dentro do túnel")
	assert_eq(race.simulator().condition(), TuningData.Condition.WET, "o simulador segue o clima")
	# pedido de 2026-11-17: dentro do túnel o chão está seco, sem spray de água nos carros
	var car_view: PlayerCarView = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	assert_eq(car_view.condition(), TuningData.Condition.DRY, "sem spray de água no túnel")
	car.track_z_m = 100 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_eq(top.weather().resource_path.get_file(), "chuva.tres", "saiu: chuva de novo")
	assert_eq(car_view.condition(), TuningData.Condition.WET, "saiu: o spray volta")


func test_spray_do_pelotao_depende_de_cada_carro_estar_no_tunel() -> void:
	# pedido do usuário (2026-11-17): o spray de cada carro some quando ELE entra no túnel e
	# volta quando ELE sai, não quando o carro da câmera entra ou sai
	var race: Node = RACE_SCENE.instantiate()
	race.tunnel_segments = Vector2i(40, 80)
	add_child_autofree(race)
	await wait_process_frames(1)
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race._index_of("chuva"):
		race._unhandled_input(ev)
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var sim: RaceSimulator = race.simulator()
	var me := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
	# eu no túnel, o rival já fora dele (na chuva): o spray dele continua
	me.track_z_m = 60 * TrackData.SEGMENT_LENGTH_M
	rival.track_z_m = 82 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_true(top.car_wet(RaceSimulator.RIVAL_INDEX), "rival fora do túnel: com spray")
	# eu fora (antes do túnel), o rival dentro: o spray dele some
	me.track_z_m = 30 * TrackData.SEGMENT_LENGTH_M
	rival.track_z_m = 45 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_false(top.car_wet(RaceSimulator.RIVAL_INDEX), "rival no túnel: sem spray")
	rival.track_z_m = 36 * TrackData.SEGMENT_LENGTH_M
	await wait_process_frames(2)
	assert_true(top.car_wet(RaceSimulator.RIVAL_INDEX), "os dois fora: com spray")


func test_pane_seca_para_o_carro_na_cena() -> void:
	# ticket 05: a cena pode começar com pouco combustível (prévias); o carro morre e para
	var race: Node = RACE_SCENE.instantiate()
	race.start_fuel = 30.0
	add_child_autofree(race)
	await wait_process_frames(1)
	var car: CarState = race.simulator().get_car_state(RaceSimulator.PLAYER_INDEX)
	assert_eq(car.fuel, 30.0, "começa com o combustível pedido")
	watch_signals(race.simulator())
	Input.action_press("accelerate")
	await wait_seconds(1.5)
	var snap: Dictionary = (race.hud(0) as Hud).snapshot()
	assert_eq(snap.fuel_fraction, 0.0, "o HUD mostra o tanque vazio")
	assert_eq(snap.fuel_color, TopRacerPalette.RED)
	Input.action_release("accelerate")
	assert_signal_emitted(race.simulator(), "fuel_empty")
	assert_eq(car.fuel, 0.0)


func test_pit_troca_a_metade_de_cima_pela_vista_de_cima_e_volta() -> void:
	# ticket 07: só a metade do jogador muda; a de baixo continua com a pista
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(1)
	var sim: RaceSimulator = race.simulator()
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var track: TrackData = race.get_node("TopView/SubViewport/RoadView").track
	car.track_z_m = (track.pit_entry_segment + 1) * TrackData.SEGMENT_LENGTH_M
	car.x = 1.3
	car.speed_kmh = 120.0
	car.fuel = race.tuning.fuel_tank_units - 1000.0
	Input.action_press("accelerate")
	await wait_process_frames(3)
	var top: SubViewport = race.get_node("TopView/SubViewport")
	var pit := top.get_node_or_null("PitScene")
	assert_not_null(pit, "a cena de pit entra na metade de cima")
	assert_false(race.get_node("TopView/SubViewport/RoadView").visible, "a pista de cima some")
	assert_true(race.get_node("BottomView/SubViewport/RoadView").visible, "a de baixo continua")
	await wait_until(func() -> bool: return car.pit == CarState.Pit.NONE, 8.0)
	await wait_process_frames(2)
	Input.action_release("accelerate")
	assert_null(top.get_node_or_null("PitScene"), "a cena de pit sai junto com o carro")
	assert_true(race.get_node("TopView/SubViewport/RoadView").visible, "a pista volta")


func test_dificuldade_facil_pela_linha_de_comando_nao_muda_o_tuning_compartilhado() -> void:
	var race: Node = RACE_SCENE.instantiate()
	var shared: TuningData = race.tuning
	add_child_autofree(race)
	await wait_process_frames(1)
	assert_eq(shared.difficulty, TuningData.Difficulty.NORMAL, "o .tres carregado continua no normal")
	var rival: CarState = race.simulator().get_car_state(RaceSimulator.RIVAL_INDEX)
	assert_eq(rival.gearbox, CarState.Gearbox.MANUAL, "normal: o rival no MANUAL, como o original")


func test_um_hud_por_metade_com_o_carro_dela() -> void:
	# ticket 10: HUD dentro de cada SubViewport, ligado ao carro que a metade segue
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(3)
	var top: Hud = race.hud(0)
	var bottom: Hud = race.hud(1)
	assert_eq(top.get_viewport(), race.get_node("TopView/SubViewport"))
	assert_eq(bottom.get_viewport(), race.get_node("BottomView/SubViewport"))
	assert_eq(top.snapshot().position, "20º", "o jogador larga em 20º")
	assert_eq(bottom.snapshot().position, "19º", "o rival larga em 19º")
	assert_null(race.get_node_or_null("CarLabel"), "sem o rótulo provisório")
	assert_null(race.get_node_or_null("RivalLabel"), "sem o rótulo provisório")


func test_sozinho_sem_hud_embaixo() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.field_size = 1
	add_child_autofree(race)
	await wait_process_frames(2)
	assert_true((race.hud(0) as Hud).visible)
	assert_false((race.hud(1) as Hud).visible, "sem rival, a metade de baixo só mostra a pista")


func test_batida_sacode_so_a_metade_do_carro() -> void:
	# game feel: a câmera (Camera2D da SubViewport) treme na batida; o HUD não
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(2)
	race.simulator().collision.emit(RaceSimulator.RIVAL_INDEX, &"cactus")
	var offsets := {}
	for i in 8:
		await wait_process_frames(1)
		offsets[(race.get_node("BottomView/SubViewport/Shake") as Camera2D).offset] = true
	assert_gt(offsets.size(), 1, "a metade do rival tremeu")
	assert_eq((race.get_node("TopView/SubViewport/Shake") as Camera2D).offset, Vector2.ZERO, "a do jogador não")
	assert_gt(race.shake_of(1).trauma, 0.0)
	assert_eq(race.shake_of(0).trauma, 0.0)


func test_nitro_da_um_tranco_leve() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(2)
	race.simulator().nitro_started.emit(RaceSimulator.PLAYER_INDEX)
	assert_between(race.shake_of(0).trauma, 0.1, 0.3, "nitro: tier pequeno")


func test_monta_a_pista_pela_ficha() -> void:
	var race: Node = RACE_SCENE.instantiate()
	race.track_id = &"atlantida"
	add_child_autofree(race)
	await wait_process_frames(1)
	var def: TrackDef = race.track_def()
	assert_eq(def.id, &"las_vegas", "pista desconhecida: a primeira do catálogo")
	assert_eq(race.weathers.size(), def.weathers.size(), "o F2 só passa pelos climas da pista")
	for i in def.weathers.size():
		assert_eq(race.weathers[i], def.weathers[i])
	var top: RoadView = race.get_node("TopView/SubViewport/RoadView")
	assert_eq(top.road_theme, def.theme, "o tema vem da ficha")
	assert_true(InputMap.has_action("track_next"), "F3 troca de pista (prévia)")


func test_sombra_da_tarde_nao_pisa_na_pista() -> void:
	var race: Node = RACE_SCENE.instantiate()
	add_child_autofree(race)
	await wait_process_frames(1)
	var ev := InputEventAction.new()
	ev.action = "weather_next"
	ev.pressed = true
	for i in race._index_of("tarde"):
		race._unhandled_input(ev)
	var view: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var roadside: RoadsideRenderer = view.get_node("Roadside")
	var road: RoadRenderer = view.get_node("Road")
	var long_rows := 0
	for k in 40:
		await wait_process_frames(3)
		for i in roadside.item_count():
			var item: RoadsideRenderer.Item = roadside._items[i]
			var r := item.shadow_rows
			for j in range(0, r.size(), 4):
				var edge := road.edge_span(r[j])
				if edge.x <= edge.y:
					assert_true(r[j + 2] <= floori(edge.x) or r[j + 1] >= ceili(edge.y), "sombra fora do asfalto e da zebra (linha %d)" % r[j])
				if r[j] >= item.dest.end.y:
					long_rows += 1
	assert_gt(long_rows, 0, "a tarde tem sombra comprida vindo para a câmera")
