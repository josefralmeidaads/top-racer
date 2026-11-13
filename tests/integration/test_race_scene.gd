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
