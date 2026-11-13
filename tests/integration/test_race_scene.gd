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


func test_a_camera_percorre_a_pista_e_da_a_volta() -> void:
	var race: Node = add_child_autofree(RACE_SCENE.instantiate())
	await wait_process_frames(2)
	var view: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var z0 := view.camera.z_m
	await wait_process_frames(30)
	assert_gt(view.camera.z_m, z0, "andou")
	view.camera.z_m = view.track.length_m() - 1.0
	await wait_process_frames(30)
	var road: RoadRenderer = view.get_node("Road")
	assert_gt(road.strip_count(), 20, "continua desenhando depois da linha de chegada")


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
	for i in 3:
		race._unhandled_input(ev)
	assert_eq(top.weather().resource_path.get_file(), "chuva.tres")
	assert_eq(bottom.weather(), top.weather(), "as duas metades com o mesmo clima")
	assert_true(top.get_node("Rain").emitting, "chove")
	assert_false(top.get_node("Dust").emitting, "sem poeira na chuva")
	await wait_process_frames(3)
	assert_gt(top.get_node("Road").strip_count(), 20, "a pista continua sendo desenhada")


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
